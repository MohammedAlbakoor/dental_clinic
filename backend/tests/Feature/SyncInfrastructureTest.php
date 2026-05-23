<?php

namespace Tests\Feature;

use App\Models\Appointment;
use App\Models\Cashbox;
use App\Models\ClinicNotification;
use App\Models\ConsentTemplate;
use App\Models\InventoryItem;
use App\Models\Invoice;
use App\Models\InvoiceItem;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\Permission;
use App\Models\Purchase;
use App\Models\Role;
use App\Models\Supplier;
use App\Models\User;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SyncInfrastructureTest extends TestCase
{
    use RefreshDatabase;

    public function test_sync_routes_require_sync_manage_permission(): void
    {
        $this->seed();
        $role = Role::query()->create(['name' => 'Authenticated Without Sync Manage']);
        $role->permissions()->sync([
            Permission::query()->where('key', PermissionKey::PATIENTS_VIEW)->firstOrFail()->id,
        ]);
        $user = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($user);

        $this->postJson('/api/sync/push')->assertForbidden();
        $this->getJson('/api/sync/pull')->assertForbidden();
        $this->postJson('/api/sync/acknowledgements')->assertForbidden();
        $this->getJson('/api/sync/checkpoint')->assertForbidden();
        $this->postJson('/api/sync/resolve-conflict')->assertForbidden();
        $this->getJson('/api/sync/status')->assertForbidden();
    }

    public function test_sync_push_processes_operations_and_returns_acknowledgements(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $entityUuid = '00000000-0000-4000-8000-000000000010';

        $response = $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000011',
                'entity_table' => 'patients',
                'entity_uuid' => $entityUuid,
                'operation' => 'create',
                'version' => 1,
                'payload' => [
                    'file_number' => 'SYNC-001',
                    'full_name' => 'Offline Patient',
                    'phone' => '+966500000010',
                    'status' => 'active',
                ],
            ]],
        ]);

        $response
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.0.entity_uuid', $entityUuid);

        $this->assertDatabaseHas('patients', [
            'uuid' => $entityUuid,
            'file_number' => 'SYNC-001',
        ]);
        $this->assertDatabaseHas('sync_operation_logs', [
            'operation_uuid' => '00000000-0000-4000-8000-000000000011',
            'status' => 'acknowledged',
        ]);
    }

    public function test_sync_push_detects_version_conflicts(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000020',
            'file_number' => 'SYNC-002',
            'full_name' => 'Server Patient',
            'phone' => '+966500000020',
            'status' => 'active',
            'sync_version' => 3,
        ]);

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000021',
                'entity_table' => 'patients',
                'entity_uuid' => $patient->uuid,
                'operation' => 'update',
                'version' => 1,
                'payload' => [
                    'file_number' => 'SYNC-002',
                    'full_name' => 'Stale Patient',
                    'phone' => '+966500000021',
                    'status' => 'active',
                ],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'conflict')
            ->assertJsonPath('data.acknowledgements.0.server_version', 3);

        $this->assertDatabaseHas('sync_operation_logs', [
            'operation_uuid' => '00000000-0000-4000-8000-000000000021',
            'status' => 'conflict',
        ]);
    }

    public function test_sync_pull_returns_changes_and_stores_checkpoint(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000030',
            'file_number' => 'SYNC-003',
            'full_name' => 'Pulled Patient',
            'phone' => '+966500000030',
            'status' => 'active',
            'sync_version' => 1,
        ]);

        $response = $this->getJson('/api/sync/pull?device_id=test-device&checkpoint=2000-01-01T00:00:00Z&entity_tables=patients');

        $response
            ->assertOk()
            ->assertJsonPath('data.changes.0.entity_table', 'patients')
            ->assertJsonPath('data.changes.0.operation', 'upsert');

        $this->assertDatabaseHas('sync_client_checkpoints', [
            'device_id' => 'test-device',
            'scope' => 'default',
        ]);
    }

    public function test_sync_pull_returns_visit_linked_finance_changes(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000050',
            'file_number' => 'SYNC-FIN-001',
            'full_name' => 'Finance Patient',
            'phone' => '+966500000050',
            'status' => 'active',
        ]);
        $visit = Visit::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000051',
            'patient_id' => $patient->id,
            'doctor_id' => 1,
            'visit_date' => now(),
            'status' => 'open',
        ]);
        $invoice = Invoice::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000052',
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'doctor_id' => 1,
            'invoice_number' => 'SYNC-FIN-001',
            'invoice_date' => now(),
            'subtotal' => 250,
            'total' => 250,
            'paid_amount' => 100,
            'remaining_amount' => 150,
            'status' => 'partially_paid',
            'sync_version' => 4,
        ]);
        $item = InvoiceItem::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000053',
            'invoice_id' => $invoice->id,
            'visit_id' => $visit->id,
            'description' => 'Crown',
            'quantity' => 1,
            'unit_price' => 250,
            'total' => 250,
            'sync_version' => 2,
        ]);
        $payment = Payment::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000054',
            'patient_id' => $patient->id,
            'invoice_id' => $invoice->id,
            'amount' => 100,
            'payment_method' => 'cash',
            'payment_date' => now(),
            'reference_number' => 'RCT-SYNC-FIN-001',
            'sync_version' => 3,
        ]);

        $response = $this->getJson('/api/sync/pull?device_id=test-device&checkpoint=2000-01-01T00:00:00Z&entity_tables=invoices,invoice_items,payments');

        $response->assertOk();
        $changes = collect($response->json('data.changes'));

        $invoiceChange = $changes->firstWhere('entity_uuid', $invoice->uuid);
        $itemChange = $changes->firstWhere('entity_uuid', $item->uuid);
        $paymentChange = $changes->firstWhere('entity_uuid', $payment->uuid);

        $this->assertSame('invoices', $invoiceChange['entity_table']);
        $this->assertSame($visit->uuid, $invoiceChange['payload']['visit_uuid']);
        $this->assertSame('invoice_items', $itemChange['entity_table']);
        $this->assertSame($invoice->uuid, $itemChange['payload']['invoice_uuid']);
        $this->assertSame($visit->uuid, $itemChange['payload']['visit_uuid']);
        $this->assertSame('payments', $paymentChange['entity_table']);
        $this->assertSame($invoice->uuid, $paymentChange['payload']['invoice_uuid']);
    }

    public function test_sync_push_creates_visit_linked_invoice_and_payment(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000070',
            'file_number' => 'SYNC-FIN-PUSH-001',
            'full_name' => 'Finance Push Patient',
            'phone' => '+966500000070',
            'branch_id' => 1,
        ]);
        $visit = Visit::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000071',
            'patient_id' => $patient->id,
            'doctor_id' => 44,
            'branch_id' => 1,
            'visit_date' => now(),
            'status' => 'completed',
        ]);

        $invoiceUuid = '00000000-0000-4000-8000-000000000072';
        $paymentUuid = '00000000-0000-4000-8000-000000000073';

        $response = $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [
                [
                    'operation_uuid' => '00000000-0000-4000-8000-000000000074',
                    'entity_table' => 'invoices',
                    'entity_uuid' => $invoiceUuid,
                    'operation' => 'create',
                    'version' => 1,
                    'payload' => [
                        'patient_uuid' => $patient->uuid,
                        'visit_uuid' => $visit->uuid,
                        'invoice_number' => 'LOCAL-SYNC-FIN-001',
                        'invoice_date' => now()->toISOString(),
                        'items' => [
                            [
                                'uuid' => '00000000-0000-4000-8000-000000000075',
                                'visit_uuid' => $visit->uuid,
                                'description' => 'Offline crown',
                                'quantity' => 1,
                                'unit_price' => 300,
                            ],
                        ],
                        'sync_version' => 1,
                    ],
                ],
                [
                    'operation_uuid' => '00000000-0000-4000-8000-000000000076',
                    'entity_table' => 'payments',
                    'entity_uuid' => $paymentUuid,
                    'operation' => 'create',
                    'version' => 1,
                    'payload' => [
                        'patient_uuid' => $patient->uuid,
                        'invoice_uuid' => $invoiceUuid,
                        'amount' => 120,
                        'payment_method' => 'cash',
                        'payment_date' => now()->toISOString(),
                        'reference_number' => 'LOCAL-RCT-SYNC-001',
                        'sync_version' => 1,
                    ],
                ],
            ],
        ]);

        $response
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.0.payload.uuid', $invoiceUuid)
            ->assertJsonPath('data.acknowledgements.0.payload.visit_uuid', $visit->uuid)
            ->assertJsonPath('data.acknowledgements.1.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.1.payload.uuid', $paymentUuid)
            ->assertJsonPath('data.acknowledgements.1.payload.invoice_uuid', $invoiceUuid);

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoiceUuid,
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'doctor_id' => 44,
            'branch_id' => 1,
            'total' => 300,
            'paid_amount' => 120,
            'remaining_amount' => 180,
            'status' => 'partially_paid',
        ]);
        $this->assertDatabaseHas('invoice_items', [
            'uuid' => '00000000-0000-4000-8000-000000000075',
            'description' => 'Offline crown',
            'visit_id' => $visit->id,
        ]);
        $this->assertDatabaseHas('payments', [
            'uuid' => $paymentUuid,
            'invoice_id' => Invoice::query()->where('uuid', $invoiceUuid)->value('id'),
            'amount' => 120,
        ]);
        $this->assertDatabaseHas('journal_entries', ['type' => 'invoice']);
        $this->assertDatabaseHas('journal_entries', ['type' => 'payment']);
    }

    public function test_sync_push_returns_finance_conflicts_and_validation_failures(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000080',
            'file_number' => 'SYNC-FIN-PUSH-002',
            'full_name' => 'Finance Conflict Patient',
            'phone' => '+966500000080',
        ]);
        $invoice = Invoice::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000081',
            'patient_id' => $patient->id,
            'invoice_number' => 'SYNC-FIN-CONFLICT-001',
            'invoice_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'remaining_amount' => 100,
            'status' => 'unpaid',
            'sync_version' => 5,
        ]);

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [
                [
                    'operation_uuid' => '00000000-0000-4000-8000-000000000082',
                    'entity_table' => 'invoices',
                    'entity_uuid' => $invoice->uuid,
                    'operation' => 'update',
                    'version' => 1,
                    'payload' => [
                        'patient_uuid' => $patient->uuid,
                        'notes' => 'Stale local notes',
                        'sync_version' => 1,
                    ],
                ],
                [
                    'operation_uuid' => '00000000-0000-4000-8000-000000000083',
                    'entity_table' => 'payments',
                    'entity_uuid' => '00000000-0000-4000-8000-000000000084',
                    'operation' => 'create',
                    'version' => 1,
                    'payload' => [
                        'patient_uuid' => '00000000-0000-4000-8000-000000000085',
                        'invoice_uuid' => $invoice->uuid,
                        'amount' => 20,
                        'payment_method' => 'cash',
                    ],
                ],
            ],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'conflict')
            ->assertJsonPath('data.acknowledgements.0.server_version', 5)
            ->assertJsonPath('data.acknowledgements.1.status', 'failed')
            ->assertJsonPath('data.acknowledgements.1.retryable', false);
    }

    public function test_sync_push_rejects_clinical_attachment_metadata_without_file_upload(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000190',
            'file_number' => 'SYNC-ATT-001',
            'full_name' => 'Attachment Sync Patient',
            'phone' => '+966500000190',
        ]);

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000191',
                'entity_table' => 'clinical_attachments',
                'entity_uuid' => '00000000-0000-4000-8000-000000000192',
                'operation' => 'create',
                'version' => 1,
                'payload' => [
                    'patient_uuid' => $patient->uuid,
                    'type' => 'xray',
                    'title' => 'Metadata only',
                    'original_filename' => 'offline.jpg',
                    'storage_path' => 'client/local/offline.jpg',
                    'sync_version' => 1,
                ],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'failed')
            ->assertJsonPath('data.acknowledgements.0.retryable', false);

        $this->assertDatabaseMissing('clinical_attachments', [
            'uuid' => '00000000-0000-4000-8000-000000000192',
        ]);
    }

    public function test_sync_push_creates_offline_appointment_without_duplicates(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000201',
            'file_number' => 'SYNC-APT-001',
            'full_name' => 'Appointment Sync Patient',
            'phone' => '+966500000201',
            'branch_id' => 1,
        ]);
        $appointmentUuid = '00000000-0000-4000-8000-000000000202';

        $operation = [
            'operation_uuid' => '00000000-0000-4000-8000-000000000203',
            'entity_table' => 'appointments',
            'entity_uuid' => $appointmentUuid,
            'operation' => 'create',
            'version' => 1,
            'payload' => [
                'patient_uuid' => $patient->uuid,
                'doctor_id' => 31,
                'branch_id' => 1,
                'title' => 'Offline consultation',
                'appointment_type' => 'consultation',
                'start_at' => '2026-05-18T09:00:00+03:00',
                'end_at' => '2026-05-18T09:30:00+03:00',
                'status' => 'new',
                'confirmation_status' => 'pending',
                'sync_version' => 1,
            ],
        ];

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [$operation],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.0.payload.uuid', $appointmentUuid)
            ->assertJsonPath('data.acknowledgements.0.payload.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.acknowledgements.0.payload.sync_version', 2);

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                ...$operation,
                'operation_uuid' => '00000000-0000-4000-8000-000000000204',
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.0.payload.uuid', $appointmentUuid);

        $this->assertSame(1, Appointment::query()->where('uuid', $appointmentUuid)->count());
        $this->assertDatabaseHas('appointments', [
            'uuid' => $appointmentUuid,
            'patient_id' => $patient->id,
            'doctor_id' => 31,
            'branch_id' => 1,
            'title' => 'Offline consultation',
            'sync_version' => 2,
        ]);
        $this->assertDatabaseHas('appointment_status_logs', [
            'appointment_id' => Appointment::query()->where('uuid', $appointmentUuid)->value('id'),
            'new_status' => 'new',
        ]);
    }

    public function test_sync_push_updates_offline_appointment_with_conflict_rules(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000210',
            'file_number' => 'SYNC-APT-002',
            'full_name' => 'Appointment Update Patient',
            'phone' => '+966500000210',
        ]);
        $appointment = Appointment::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000211',
            'patient_id' => $patient->id,
            'doctor_id' => 32,
            'branch_id' => 1,
            'title' => 'Server appointment',
            'appointment_type' => 'consultation',
            'start_at' => '2026-05-18T10:00:00+03:00',
            'end_at' => '2026-05-18T10:30:00+03:00',
            'status' => 'new',
            'confirmation_status' => 'pending',
            'sync_version' => 1,
        ]);

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000212',
                'entity_table' => 'appointments',
                'entity_uuid' => $appointment->uuid,
                'operation' => 'update',
                'version' => 1,
                'payload' => [
                    'title' => 'Updated offline title',
                    'status' => 'confirmed',
                    'confirmation_status' => 'confirmed',
                    'notes' => 'Confirmed while offline',
                    'sync_version' => 1,
                ],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.0.payload.title', 'Updated offline title')
            ->assertJsonPath('data.acknowledgements.0.payload.sync_version', 2);

        $this->assertDatabaseHas('appointments', [
            'uuid' => $appointment->uuid,
            'title' => 'Updated offline title',
            'status' => 'confirmed',
            'confirmation_status' => 'confirmed',
            'sync_version' => 2,
        ]);
        $this->assertDatabaseHas('appointment_status_logs', [
            'appointment_id' => $appointment->id,
            'old_status' => 'new',
            'new_status' => 'confirmed',
        ]);
    }

    public function test_sync_push_deletes_offline_appointment_tombstone(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $appointment = Appointment::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000220',
            'doctor_id' => 33,
            'branch_id' => 1,
            'title' => 'Delete from offline',
            'appointment_type' => 'consultation',
            'start_at' => '2026-05-18T11:00:00+03:00',
            'end_at' => '2026-05-18T11:30:00+03:00',
            'status' => 'new',
            'confirmation_status' => 'pending',
            'sync_version' => 1,
        ]);

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000221',
                'entity_table' => 'appointments',
                'entity_uuid' => $appointment->uuid,
                'operation' => 'delete',
                'version' => 1,
                'payload' => [
                    'uuid' => $appointment->uuid,
                    'sync_version' => 1,
                ],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.0.server_version', 2);

        $this->assertSoftDeleted('appointments', ['uuid' => $appointment->uuid]);
        $this->assertDatabaseHas('appointments', [
            'uuid' => $appointment->uuid,
            'sync_version' => 2,
        ]);
        $this->assertDatabaseHas('audit_logs', ['event' => 'appointments.deleted']);
    }

    public function test_sync_push_returns_appointment_conflicts_for_stale_versions(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $appointment = Appointment::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000230',
            'doctor_id' => 34,
            'branch_id' => 1,
            'title' => 'Newer server appointment',
            'appointment_type' => 'consultation',
            'start_at' => '2026-05-18T12:00:00+03:00',
            'end_at' => '2026-05-18T12:30:00+03:00',
            'status' => 'new',
            'confirmation_status' => 'pending',
            'sync_version' => 5,
        ]);

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000231',
                'entity_table' => 'appointments',
                'entity_uuid' => $appointment->uuid,
                'operation' => 'update',
                'version' => 1,
                'payload' => [
                    'title' => 'Stale local appointment',
                    'sync_version' => 1,
                ],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'conflict')
            ->assertJsonPath('data.acknowledgements.0.server_version', 5)
            ->assertJsonPath('data.acknowledgements.0.payload.title', 'Newer server appointment');

        $this->assertDatabaseHas('appointments', [
            'uuid' => $appointment->uuid,
            'title' => 'Newer server appointment',
            'sync_version' => 5,
        ]);
    }

    public function test_sync_push_rejects_appointment_permission_and_validation_failures(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Sync Appointment Viewer']);
        $role->permissions()->sync(Permission::query()
            ->whereIn('key', [PermissionKey::SYNC_MANAGE, PermissionKey::APPOINTMENTS_VIEW])
            ->pluck('id')
            ->all());
        $limitedUser = User::factory()->create([
            'role_id' => $role->id,
            'status' => 'active',
        ]);
        Sanctum::actingAs($limitedUser);

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000240',
                'entity_table' => 'appointments',
                'entity_uuid' => '00000000-0000-4000-8000-000000000241',
                'operation' => 'create',
                'version' => 1,
                'payload' => [
                    'doctor_id' => 35,
                    'title' => 'Missing create permission',
                    'start_at' => '2026-05-18T13:00:00+03:00',
                    'end_at' => '2026-05-18T13:30:00+03:00',
                ],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'failed')
            ->assertJsonPath('data.acknowledgements.0.retryable', false);

        $this->assertDatabaseMissing('appointments', [
            'uuid' => '00000000-0000-4000-8000-000000000241',
        ]);

        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000242',
                'entity_table' => 'appointments',
                'entity_uuid' => '00000000-0000-4000-8000-000000000243',
                'operation' => 'create',
                'version' => 1,
                'payload' => [
                    'doctor_id' => 36,
                    'title' => 'Invalid status',
                    'start_at' => '2026-05-18T14:00:00+03:00',
                    'end_at' => '2026-05-18T14:30:00+03:00',
                    'status' => 'not_a_real_status',
                ],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'failed')
            ->assertJsonPath('data.acknowledgements.0.retryable', false);

        $this->assertDatabaseMissing('appointments', [
            'uuid' => '00000000-0000-4000-8000-000000000243',
        ]);
    }

    public function test_sync_push_updates_and_deletes_payments_with_financial_side_effects(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000090',
            'file_number' => 'SYNC-FIN-PUSH-003',
            'full_name' => 'Payment Sync Patient',
            'phone' => '+966500000090',
            'branch_id' => 1,
        ]);
        $cashbox = Cashbox::query()->where('name', 'Main Cashbox')->firstOrFail();
        $invoice = Invoice::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000091',
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'invoice_number' => 'SYNC-FIN-PAY-001',
            'invoice_date' => now(),
            'subtotal' => 300,
            'total' => 300,
            'paid_amount' => 100,
            'remaining_amount' => 200,
            'status' => 'partially_paid',
            'sync_version' => 1,
        ]);
        $payment = Payment::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000092',
            'patient_id' => $patient->id,
            'invoice_id' => $invoice->id,
            'branch_id' => 1,
            'cashbox_id' => $cashbox->id,
            'amount' => 100,
            'payment_method' => 'cash',
            'payment_date' => now(),
            'reference_number' => 'RCT-SYNC-PAY-001',
            'sync_version' => 1,
        ]);
        $cashbox->forceFill(['current_balance' => 100])->save();

        $update = $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000093',
                'entity_table' => 'payments',
                'entity_uuid' => $payment->uuid,
                'operation' => 'update',
                'version' => 1,
                'payload' => [
                    'patient_uuid' => $patient->uuid,
                    'invoice_uuid' => $invoice->uuid,
                    'cashbox_uuid' => $cashbox->uuid,
                    'amount' => 180,
                    'payment_method' => 'cash',
                    'payment_date' => now()->toISOString(),
                    'sync_version' => 1,
                ],
            ]],
        ]);

        $update
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.0.payload.amount', 180);

        $this->assertDatabaseHas('payments', [
            'uuid' => $payment->uuid,
            'amount' => 180,
            'sync_version' => 2,
        ]);
        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice->uuid,
            'paid_amount' => 180,
            'remaining_amount' => 120,
        ]);
        $this->assertDatabaseHas('cashboxes', [
            'uuid' => $cashbox->uuid,
            'current_balance' => 180,
        ]);

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000094',
                'entity_table' => 'payments',
                'entity_uuid' => $payment->uuid,
                'operation' => 'delete',
                'version' => 2,
                'payload' => ['uuid' => $payment->uuid, 'sync_version' => 2],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged');

        $this->assertSoftDeleted('payments', ['uuid' => $payment->uuid]);
        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice->uuid,
            'paid_amount' => 0,
            'remaining_amount' => 300,
            'status' => 'unpaid',
        ]);
        $this->assertDatabaseHas('cashboxes', [
            'uuid' => $cashbox->uuid,
            'current_balance' => 0,
        ]);
    }

    public function test_sync_push_creates_purchase_through_inventory_service_side_effects(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $supplier = Supplier::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000300',
            'name' => 'Offline Sync Supplier',
            'opening_balance' => 0,
            'current_balance' => 0,
            'status' => 'active',
        ]);
        $item = InventoryItem::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000301',
            'name' => 'Composite Kit',
            'unit' => 'box',
            'quantity_on_hand' => 5,
            'minimum_quantity' => 1,
            'purchase_price' => 10,
            'status' => 'active',
            'sync_version' => 1,
        ]);

        $purchaseUuid = '00000000-0000-4000-8000-000000000302';
        $response = $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000303',
                'entity_table' => 'purchases',
                'entity_uuid' => $purchaseUuid,
                'operation' => 'create',
                'version' => 1,
                'payload' => [
                    'supplier_uuid' => $supplier->uuid,
                    'supplier_invoice_number' => 'SUP-OFF-001',
                    'purchase_date' => now()->toISOString(),
                    'items' => [[
                        'inventory_item_uuid' => $item->uuid,
                        'inventory_item_sync_version' => 1,
                        'description' => 'Composite Kit',
                        'quantity' => 3,
                        'unit_price' => 12,
                    ]],
                    'sync_version' => 1,
                ],
            ]],
        ]);

        $response
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.0.payload.uuid', $purchaseUuid);

        $purchase = Purchase::query()->where('uuid', $purchaseUuid)->firstOrFail();
        $this->assertSame('36.00', (string) $purchase->total);
        $this->assertSame('36.00', (string) $purchase->remaining_amount);
        $this->assertDatabaseHas('inventory_items', [
            'uuid' => $item->uuid,
            'quantity_on_hand' => 8,
            'purchase_price' => 12,
        ]);
        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier->uuid,
            'current_balance' => 36,
        ]);
        $this->assertDatabaseHas('inventory_movements', [
            'inventory_item_id' => $item->id,
            'type' => 'purchase',
            'quantity' => 3,
            'reference_id' => $purchase->id,
        ]);
        $this->assertDatabaseHas('journal_entries', [
            'type' => 'purchase',
            'source_id' => $purchase->id,
        ]);
    }

    public function test_sync_push_creates_supplier_payment_through_inventory_service(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $supplier = Supplier::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000310',
            'name' => 'Supplier Payment Sync',
            'opening_balance' => 0,
            'current_balance' => 100,
            'status' => 'active',
        ]);
        $purchase = Purchase::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000311',
            'supplier_id' => $supplier->id,
            'purchase_number' => 'PUR-SYNC-001',
            'supplier_invoice_number' => 'SUP-PAY-001',
            'purchase_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
            'sync_version' => 1,
        ]);

        $paymentUuid = '00000000-0000-4000-8000-000000000312';
        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000313',
                'entity_table' => 'supplier_payments',
                'entity_uuid' => $paymentUuid,
                'operation' => 'create',
                'version' => 1,
                'payload' => [
                    'supplier_uuid' => $supplier->uuid,
                    'purchase_uuid' => $purchase->uuid,
                    'payment_date' => now()->toISOString(),
                    'payment_method' => 'cash',
                    'reference_number' => 'SPAY-OFF-001',
                    'amount' => 40,
                    'sync_version' => 1,
                ],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.0.payload.uuid', $paymentUuid);

        $this->assertDatabaseHas('supplier_payments', [
            'uuid' => $paymentUuid,
            'purchase_id' => $purchase->id,
            'amount' => 40,
        ]);
        $this->assertDatabaseHas('purchases', [
            'uuid' => $purchase->uuid,
            'paid_amount' => 40,
            'remaining_amount' => 60,
            'status' => 'partially_paid',
        ]);
        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier->uuid,
            'current_balance' => 60,
        ]);
        $this->assertDatabaseHas('journal_entries', [
            'type' => 'supplier_payment',
        ]);
    }

    public function test_sync_push_failed_purchase_rolls_back_without_partial_financial_records(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $supplier = Supplier::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000320',
            'name' => 'Duplicate Supplier Invoice',
            'opening_balance' => 0,
            'current_balance' => 20,
            'status' => 'active',
        ]);
        $item = InventoryItem::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000321',
            'name' => 'Bonding Agent',
            'unit' => 'bottle',
            'quantity_on_hand' => 4,
            'minimum_quantity' => 1,
            'purchase_price' => 5,
            'status' => 'active',
        ]);
        Purchase::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000322',
            'supplier_id' => $supplier->id,
            'purchase_number' => 'PUR-SYNC-DUP-001',
            'supplier_invoice_number' => 'DUP-INV',
            'purchase_date' => now(),
            'subtotal' => 20,
            'total' => 20,
            'remaining_amount' => 20,
            'status' => 'unpaid',
        ]);

        $failedUuid = '00000000-0000-4000-8000-000000000323';
        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-000000000324',
                'entity_table' => 'purchases',
                'entity_uuid' => $failedUuid,
                'operation' => 'create',
                'version' => 1,
                'payload' => [
                    'supplier_uuid' => $supplier->uuid,
                    'supplier_invoice_number' => 'DUP-INV',
                    'purchase_date' => now()->toISOString(),
                    'items' => [[
                        'inventory_item_uuid' => $item->uuid,
                        'description' => 'Bonding Agent',
                        'quantity' => 2,
                        'unit_price' => 9,
                    ]],
                    'sync_version' => 1,
                ],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'failed')
            ->assertJsonPath('data.acknowledgements.0.retryable', false);

        $this->assertDatabaseMissing('purchases', ['uuid' => $failedUuid]);
        $this->assertDatabaseHas('inventory_items', [
            'uuid' => $item->uuid,
            'quantity_on_hand' => 4,
        ]);
        $this->assertDatabaseHas('suppliers', [
            'uuid' => $supplier->uuid,
            'current_balance' => 20,
        ]);
        $this->assertDatabaseMissing('inventory_movements', [
            'inventory_item_id' => $item->id,
            'quantity' => 2,
            'type' => 'purchase',
        ]);
    }

    public function test_sync_pull_returns_user_scoped_notification_changes_with_sync_metadata(): void
    {
        $this->seed();
        $user = User::query()->where('email', 'admin@example.com')->firstOrFail();
        $otherUser = User::factory()->create();
        Sanctum::actingAs($user);

        $notification = ClinicNotification::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000060',
            'user_id' => $user->id,
            'type' => 'system.notice',
            'category' => 'system',
            'priority' => 'normal',
            'status' => 'delivered',
            'channel' => 'in_app',
            'title' => 'Sync notification',
            'body' => 'Pulled by sync.',
            'delivered_at' => now(),
            'sync_version' => 7,
        ]);
        ClinicNotification::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000061',
            'user_id' => $otherUser->id,
            'type' => 'system.notice',
            'category' => 'system',
            'priority' => 'normal',
            'status' => 'delivered',
            'channel' => 'in_app',
            'title' => 'Other user notification',
            'sync_version' => 3,
        ]);

        $response = $this->getJson('/api/sync/pull?device_id=test-device&checkpoint=2000-01-01T00:00:00Z&entity_tables=notifications');

        $response->assertOk();
        $changes = collect($response->json('data.changes'));

        $this->assertCount(1, $changes);
        $change = $changes->first();
        $this->assertSame('notifications', $change['entity_table']);
        $this->assertSame($notification->uuid, $change['entity_uuid']);
        $this->assertSame('upsert', $change['operation']);
        $this->assertSame(7, $change['version']);
        $this->assertSame($notification->uuid, $change['payload']['uuid']);
        $this->assertSame(7, $change['payload']['sync_version']);
        $this->assertSame('Sync notification', $change['payload']['title']);
        $this->assertSame('Pulled by sync.', $change['payload']['body']);
        $this->assertSame('system', $change['payload']['category']);
        $this->assertSame('delivered', $change['payload']['status']);
    }

    public function test_sync_push_and_pull_support_consent_forms_with_signatures(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-0000000000a0',
            'file_number' => 'SYNC-CONSENT-001',
            'full_name' => 'Consent Sync Patient',
            'phone' => '+966500000100',
            'status' => 'active',
        ]);
        $template = ConsentTemplate::query()->create([
            'uuid' => '00000000-0000-4000-8000-0000000000a1',
            'code' => 'SYNC-CONSENT',
            'title' => 'Sync consent template',
            'body' => 'Consent body for sync.',
            'version' => '1.0',
            'is_active' => true,
            'sync_version' => 1,
        ]);
        $consentUuid = '00000000-0000-4000-8000-0000000000a2';

        $this->postJson('/api/sync/push', [
            'device_id' => 'test-device',
            'operations' => [[
                'operation_uuid' => '00000000-0000-4000-8000-0000000000a3',
                'entity_table' => 'patient_consents',
                'entity_uuid' => $consentUuid,
                'operation' => 'create',
                'version' => 1,
                'payload' => [
                    'patient_uuid' => $patient->uuid,
                    'consent_template_uuid' => $template->uuid,
                    'template_code' => $template->code,
                    'template_version' => $template->version,
                    'title' => $template->title,
                    'body' => $template->body,
                    'status' => 'signed',
                    'signed_at' => now()->toISOString(),
                    'signature_method' => 'drawn',
                    'signer_name' => 'Consent Signer',
                    'signature_payload' => [
                        'strokes' => [[
                            ['x' => 0.1, 'y' => 0.5],
                            ['x' => 0.8, 'y' => 0.4],
                        ]],
                    ],
                    'sync_version' => 1,
                ],
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.0.payload.signer_name', 'Consent Signer')
            ->assertJsonPath('data.acknowledgements.0.payload.signature_method', 'drawn');

        $this->assertDatabaseHas('patient_consents', [
            'uuid' => $consentUuid,
            'patient_id' => $patient->id,
            'consent_template_id' => $template->id,
            'status' => 'signed',
            'signer_name' => 'Consent Signer',
        ]);

        $response = $this->getJson('/api/sync/pull?device_id=test-device&checkpoint=2000-01-01T00:00:00Z&entity_tables=consent_templates,patient_consents');

        $response->assertOk();
        $changes = collect($response->json('data.changes'));
        $templateChange = $changes->firstWhere('entity_uuid', $template->uuid);
        $consentChange = $changes->firstWhere('entity_uuid', $consentUuid);

        $this->assertSame('consent_templates', $templateChange['entity_table']);
        $this->assertSame('patient_consents', $consentChange['entity_table']);
        $this->assertSame($patient->uuid, $consentChange['payload']['patient_uuid']);
        $this->assertSame($template->uuid, $consentChange['payload']['consent_template_uuid']);
        $this->assertSame('Consent Signer', $consentChange['payload']['signer_name']);
        $this->assertSame('drawn', $consentChange['payload']['signature_method']);
    }

    public function test_sync_conflict_resolution_retries_resolved_payload(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'uuid' => '00000000-0000-4000-8000-000000000040',
            'file_number' => 'SYNC-004',
            'full_name' => 'Server Patient',
            'phone' => '+966500000040',
            'status' => 'active',
            'sync_version' => 3,
        ]);

        $response = $this->postJson('/api/sync/resolve-conflict', [
            'device_id' => 'test-device',
            'operation_uuid' => '00000000-0000-4000-8000-000000000041',
            'entity_table' => 'patients',
            'entity_uuid' => $patient->uuid,
            'operation' => 'update',
            'strategy' => 'manual_merge',
            'version' => 3,
            'resolved_payload' => [
                'file_number' => 'SYNC-004',
                'full_name' => 'Merged Patient',
                'phone' => '+966500000041',
                'status' => 'active',
                'sync_version' => 3,
            ],
        ]);

        $response
            ->assertOk()
            ->assertJsonPath('data.acknowledgement.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgement.server_version', 4);

        $this->assertDatabaseHas('patients', [
            'uuid' => $patient->uuid,
            'full_name' => 'Merged Patient',
            'phone' => '+966500000041',
            'sync_version' => 4,
        ]);
        $this->assertDatabaseHas('sync_operation_logs', [
            'operation_uuid' => '00000000-0000-4000-8000-000000000041',
            'operation' => 'resolve_conflict:manual_merge',
            'status' => 'acknowledged',
        ]);
    }
}
