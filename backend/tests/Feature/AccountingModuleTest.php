<?php

namespace Tests\Feature;

use App\Models\BankAccount;
use App\Models\AuditLog;
use App\Models\Cashbox;
use App\Models\EnterpriseSetting;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\Permission;
use App\Models\Role;
use App\Models\ServiceCatalogItem;
use App\Models\User;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AccountingModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_create_cashbox(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $this->postJson('/api/cashboxes', [
            'branch_id' => 1,
            'name' => 'Reception Cashbox',
            'opening_balance' => 150,
        ])
            ->assertCreated()
            ->assertJsonPath('data.name', 'Reception Cashbox')
            ->assertJsonPath('data.opening_balance', 150)
            ->assertJsonPath('data.current_balance', 150)
            ->assertJsonPath('data.status', 'active');

        $this->assertDatabaseHas('cashboxes', [
            'name' => 'Reception Cashbox',
            'opening_balance' => 150,
            'current_balance' => 150,
            'status' => 'active',
        ]);
    }

    public function test_admin_can_manage_invoices_payments_expenses_and_reports(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-001',
            'full_name' => 'Financial Patient',
            'phone' => '+966500003001',
            'branch_id' => 1,
        ]);
        $cashbox = Cashbox::query()->where('name', 'Main Cashbox')->firstOrFail();
        $bankAccount = BankAccount::query()->where('account_name', 'Main Bank Account')->firstOrFail();

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 7,
            'branch_id' => 1,
            'invoice_date' => now()->toISOString(),
            'discount_type' => 'fixed',
            'discount_value' => 10,
            'tax_value' => 15,
            'notes' => 'Visit invoice',
            'items' => [
                [
                    'tooth_number' => '16',
                    'description' => 'Root canal',
                    'quantity' => 1,
                    'unit_price' => 400,
                ],
                [
                    'tooth_number' => '24',
                    'description' => 'Composite filling',
                    'quantity' => 2,
                    'unit_price' => 100,
                    'discount_value' => 20,
                    'tax_value' => 5,
                ],
            ],
        ])
            ->assertCreated()
            ->assertJsonPath('data.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.subtotal', 600)
            ->assertJsonPath('data.total', 590)
            ->assertJsonPath('data.remaining_amount', 590)
            ->assertJsonPath('data.status', 'unpaid')
            ->assertJsonPath('data.items.1.total', 185)
            ->json('data');

        $this->assertDatabaseHas('journal_entries', ['type' => 'invoice']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'invoices.created']);

        $this->getJson("/api/invoices/{$invoice['uuid']}/pdf")
            ->assertOk()
            ->assertJsonPath('data.mime_type', 'application/pdf')
            ->assertJsonPath('data.filename', $invoice['invoice_number'].'.pdf')
            ->assertJsonPath('data.content_base64', fn (string $content): bool => str_starts_with($content, 'JVBER'));

        $firstPayment = $this->postJson("/api/invoices/{$invoice['uuid']}/payments", [
            'amount' => 200,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'payment_date' => now()->toISOString(),
        ])
            ->assertCreated()
            ->assertJsonPath('data.invoice_uuid', $invoice['uuid'])
            ->assertJsonPath('data.amount', 200)
            ->json('data');

        $this->assertStringStartsWith('RCT-', $firstPayment['reference_number']);
        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'paid_amount' => 200,
            'remaining_amount' => 390,
            'status' => 'partially_paid',
        ]);
        $this->assertDatabaseHas('cashboxes', [
            'uuid' => $cashbox->uuid,
            'current_balance' => 200,
        ]);

        $this->postJson('/api/payments', [
            'invoice_uuid' => $invoice['uuid'],
            'amount' => 390,
            'payment_method' => 'bank_transfer',
            'bank_account_uuid' => $bankAccount->uuid,
            'reference_number' => 'BANK-001',
            'payment_date' => now()->toISOString(),
        ])
            ->assertCreated()
            ->assertJsonPath('data.reference_number', 'BANK-001');

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'paid_amount' => 590,
            'remaining_amount' => 0,
            'status' => 'paid',
        ]);
        $this->assertDatabaseHas('bank_accounts', [
            'uuid' => $bankAccount->uuid,
            'current_balance' => 390,
        ]);

        $refund = $this->postJson("/api/payments/{$firstPayment['uuid']}/refund", [
            'amount' => 50,
            'payment_date' => now()->toISOString(),
            'notes' => 'Patient refund',
        ])
            ->assertCreated()
            ->assertJsonPath('data.is_refund', true)
            ->assertJsonPath('data.amount', -50)
            ->assertJsonPath('data.refunded_payment_uuid', $firstPayment['uuid'])
            ->json('data');

        $this->assertStringStartsWith('RFND-', $refund['reference_number']);
        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'paid_amount' => 540,
            'remaining_amount' => 50,
            'status' => 'partially_paid',
        ]);
        $this->assertDatabaseHas('cashboxes', [
            'uuid' => $cashbox->uuid,
            'current_balance' => 150,
        ]);
        $this->assertDatabaseHas('journal_entries', ['type' => 'refund']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'payments.refunded']);

        $this->postJson("/api/payments/{$firstPayment['uuid']}/refund", [
            'amount' => 500,
        ])->assertUnprocessable();

        $this->postJson('/api/expenses', [
            'expense_category_code' => 'supplies',
            'amount' => 80,
            'expense_date' => now()->toISOString(),
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'description' => 'Dental supplies',
        ])
            ->assertCreated()
            ->assertJsonPath('data.amount', 80)
            ->assertJsonPath('data.expense_category_code', 'supplies');

        $this->assertDatabaseHas('cashboxes', [
            'uuid' => $cashbox->uuid,
            'current_balance' => 70,
        ]);
        $this->assertDatabaseHas('audit_logs', ['event' => 'expenses.created']);

        $debtInvoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'invoice_date' => now()->toISOString(),
            'items' => [
                [
                    'description' => 'Follow-up review',
                    'quantity' => 1,
                    'unit_price' => 100,
                ],
            ],
        ])->assertCreated()->json('data');

        $this->getJson('/api/reports/financial-summary')
            ->assertOk()
            ->assertJsonPath('data.today_income', 540)
            ->assertJsonPath('data.today_expenses', 80)
            ->assertJsonPath('data.cashbox_balance', 70)
            ->assertJsonPath('data.bank_balance', 390)
            ->assertJsonPath('data.pending_debts', 150);

        $this->getJson('/api/reports/profit-loss')
            ->assertOk()
            ->assertJsonPath('data.revenue', 540)
            ->assertJsonPath('data.expenses', 80)
            ->assertJsonPath('data.net_profit', 460);

        $this->getJson('/api/reports/patient-balances')
            ->assertOk()
            ->assertJsonFragment(['patient_uuid' => $patient->uuid])
            ->assertJsonFragment(['balance' => 150]);

        $this->getJson('/api/reports/doctor-commissions')
            ->assertOk()
            ->assertJsonFragment(['doctor_id' => 7])
            ->assertJsonFragment(['commission_due' => 162]);

        $this->getJson("/api/patients/{$patient->uuid}")
            ->assertOk()
            ->assertJsonPath('data.balance', 150)
            ->assertJsonPath('data.has_debt', true);

        $this->putJson("/api/invoices/{$debtInvoice['uuid']}", [
            'notes' => 'Stale update',
            'sync_version' => 1,
        ])->assertOk();

        $this->putJson("/api/invoices/{$debtInvoice['uuid']}", [
            'notes' => 'Conflict',
            'sync_version' => 1,
        ])
            ->assertConflict()
            ->assertJsonPath('errors.type', 'sync_conflict');

        $this->deleteJson("/api/invoices/{$debtInvoice['uuid']}")
            ->assertOk()
            ->assertJsonPath('message', 'Invoice cancelled.');

        $this->assertDatabaseHas('invoices', [
            'uuid' => $debtInvoice['uuid'],
            'status' => 'cancelled',
            'remaining_amount' => 0,
            'deleted_at' => null,
        ]);
        $this->assertDatabaseHas('journal_entries', ['type' => 'invoice_cancellation']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'invoices.cancelled']);
    }

    public function test_finance_permissions_control_create_routes(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Finance Viewer']);
        $permission = Permission::query()->where('key', PermissionKey::FINANCE_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);
        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-002',
            'full_name' => 'Viewer Only',
            'phone' => '+966500003002',
        ]);
        $payment = Payment::query()->create([
            'patient_id' => $patient->id,
            'amount' => 50,
            'payment_method' => 'cash',
            'payment_date' => now(),
            'reference_number' => 'VIEWER-RCT-001',
        ]);

        Sanctum::actingAs($user);

        $this->getJson('/api/invoices')->assertOk();
        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [
                [
                    'description' => 'Exam',
                    'quantity' => 1,
                    'unit_price' => 50,
                ],
            ],
        ])->assertForbidden();
        $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'amount' => 50,
            'payment_method' => 'cash',
        ])->assertForbidden();
        $this->postJson("/api/payments/{$payment->uuid}/refund", [
            'amount' => 10,
        ])->assertForbidden();
        $this->postJson('/api/expenses', [
            'expense_category_code' => 'supplies',
            'amount' => 10,
            'payment_method' => 'cash',
            'description' => 'Supplies',
        ])->assertForbidden();
    }

    public function test_service_catalog_crud_and_invoice_service_validation(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        $service = $this->postJson('/api/services', [
            'code' => 'RCT',
            'name' => 'Root canal therapy',
            'category' => 'endodontics',
            'default_unit_price' => 450,
            'currency' => 'usd',
            'default_duration_minutes' => 60,
            'tooth_type' => 'molar',
            'surface_count' => 3,
            'severity' => 'high',
            'price_editable' => false,
            'taxable' => true,
        ])
            ->assertCreated()
            ->assertJsonPath('data.code', 'RCT')
            ->assertJsonPath('data.default_unit_price', 450)
            ->assertJsonPath('data.currency', 'USD')
            ->assertJsonPath('data.tooth_type', 'molar')
            ->assertJsonPath('data.surface_count', 3)
            ->assertJsonPath('data.severity', 'high')
            ->assertJsonPath('data.price_editable', false)
            ->json('data');

        $this->getJson('/api/services?search=root')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $service['uuid']]);

        $this->getJson('/api/services?active=true')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $service['uuid']]);

        $this->putJson("/api/services/{$service['uuid']}", [
            'default_unit_price' => 500,
            'sync_version' => $service['sync_version'],
        ])
            ->assertOk()
            ->assertJsonPath('data.default_unit_price', 500)
            ->assertJsonPath('data.sync_version', $service['sync_version'] + 1);

        $this->postJson('/api/services', [
            'code' => 'RCT-ALT',
            'name' => 'root canal therapy',
            'category' => 'endodontics',
            'default_unit_price' => 475,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['name']);

        $patient = Patient::query()->create([
            'file_number' => 'P-SVC-001',
            'full_name' => 'Service Patient',
            'phone' => '+966500003201',
        ]);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'service_id' => $service['id'],
                'description' => 'Root canal therapy',
                'quantity' => 1,
                'unit_price' => 500,
                'tooth_number' => '36',
                'surface' => 'occlusal',
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.items.0.service_id', $service['id'])
            ->assertJsonPath('data.items.0.tooth_number', '36')
            ->assertJsonPath('data.items.0.surface', 'occlusal')
            ->assertJsonPath('data.total', 500);

        $role = Role::query()->create(['name' => 'Locked Service Invoice Creator']);
        $role->permissions()->sync(Permission::query()
            ->whereIn('key', [
                PermissionKey::FINANCE_VIEW,
                PermissionKey::FINANCE_INVOICES_CREATE,
            ])
            ->pluck('id')
            ->all());
        Sanctum::actingAs(User::factory()->create(['role_id' => $role->id]));

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'service_id' => $service['id'],
                'description' => 'Root canal therapy override',
                'quantity' => 1,
                'unit_price' => 510,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['items.*.unit_price']);

        Sanctum::actingAs($admin);

        $zeroPriceService = $this->postJson('/api/services', [
            'code' => 'NO-PRICE',
            'name' => 'No price service',
            'category' => 'clinical',
            'default_unit_price' => 0,
        ])
            ->assertCreated()
            ->json('data');

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'service_id' => $zeroPriceService['id'],
                'description' => 'No price service',
                'quantity' => 1,
                'unit_price' => 0,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['items.*.unit_price']);

        $inactive = $this->postJson('/api/services', [
            'code' => 'OLD',
            'name' => 'Inactive service',
            'category' => 'legacy',
            'default_unit_price' => 100,
            'is_active' => false,
        ])
            ->assertCreated()
            ->json('data');

        $this->getJson('/api/services?active=true')
            ->assertOk()
            ->assertJsonMissing(['uuid' => $inactive['uuid']]);

        $this->getJson('/api/services?active=false')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $inactive['uuid']]);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'service_id' => $inactive['id'],
                'description' => 'Inactive service',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.items.0.service_id', $inactive['id']);

        $this->deleteJson("/api/services/{$inactive['uuid']}")
            ->assertOk()
            ->assertJsonPath('message', 'Service archived.');
        $this->assertSoftDeleted('services', ['uuid' => $inactive['uuid']]);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'service_id' => $inactive['id'],
                'description' => 'Archived service',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['items.0.service_id']);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'service_id' => 999999,
                'description' => 'Unknown service',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])->assertUnprocessable();

        $role = Role::query()->create(['name' => 'Finance View Service Catalog']);
        $permission = Permission::query()->where('key', PermissionKey::FINANCE_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);
        $viewer = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($viewer);

        $this->getJson('/api/services')->assertOk();
        $this->postJson('/api/services', [
            'code' => 'FILL',
            'name' => 'Filling',
        ])->assertForbidden();
    }

    public function test_invoice_and_payments_can_be_linked_to_visit(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-VISIT-001',
            'full_name' => 'Visit Finance',
            'phone' => '+966500003101',
            'branch_id' => 1,
        ]);
        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => now(),
            'status' => 'completed',
        ]);
        $otherPatient = Patient::query()->create([
            'file_number' => 'P-FIN-VISIT-002',
            'full_name' => 'Wrong Patient',
            'phone' => '+966500003102',
        ]);

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'visit_uuid' => $visit->uuid,
            'invoice_date' => now()->toISOString(),
            'items' => [
                [
                    'visit_uuid' => $visit->uuid,
                    'tooth_number' => '16',
                    'description' => 'Visit-linked treatment',
                    'quantity' => 1,
                    'unit_price' => 250,
                ],
            ],
        ])
            ->assertCreated()
            ->assertJsonPath('data.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.visit_uuid', $visit->uuid)
            ->assertJsonPath('data.doctor_id', 12)
            ->assertJsonPath('data.branch_id', 1)
            ->assertJsonPath('data.items.0.visit_uuid', $visit->uuid)
            ->json('data');

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'visit_id' => $visit->id,
            'patient_id' => $patient->id,
        ]);
        $this->assertDatabaseHas('invoice_items', [
            'invoice_id' => $invoice['id'],
            'visit_id' => $visit->id,
            'tooth_number' => '16',
        ]);

        $this->getJson("/api/invoices?visit_uuid={$visit->uuid}")
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $invoice['uuid'])
            ->assertJsonPath('data.0.items.0.visit_uuid', $visit->uuid);

        $payment = $this->postJson("/api/invoices/{$invoice['uuid']}/payments", [
            'amount' => 100,
            'payment_method' => 'cash',
            'payment_date' => now()->toISOString(),
        ])
            ->assertCreated()
            ->assertJsonPath('data.invoice_uuid', $invoice['uuid'])
            ->json('data');

        $this->getJson("/api/payments?visit_uuid={$visit->uuid}")
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $payment['uuid'])
            ->assertJsonPath('data.0.invoice_uuid', $invoice['uuid']);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $otherPatient->uuid,
            'visit_uuid' => $visit->uuid,
            'items' => [
                [
                    'description' => 'Wrong patient link',
                    'quantity' => 1,
                    'unit_price' => 10,
                ],
            ],
        ])->assertUnprocessable();
    }

    public function test_payment_update_and_delete_recalculate_balances_and_preserve_audit_trail(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-PAY-001',
            'full_name' => 'Payment Adjustments',
            'phone' => '+966500003201',
            'branch_id' => 1,
        ]);
        $cashbox = Cashbox::query()->where('name', 'Main Cashbox')->firstOrFail();

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'invoice_date' => now()->toISOString(),
            'items' => [
                [
                    'description' => 'Scaling',
                    'quantity' => 1,
                    'unit_price' => 300,
                ],
            ],
        ])->assertCreated()->json('data');

        $payment = $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'invoice_uuid' => $invoice['uuid'],
            'amount' => 100,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'payment_date' => now()->toISOString(),
        ])->assertCreated()->json('data');

        $updated = $this->putJson("/api/payments/{$payment['uuid']}", [
            'patient_uuid' => $patient->uuid,
            'invoice_uuid' => $invoice['uuid'],
            'amount' => 180,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'payment_date' => now()->toISOString(),
            'sync_version' => $payment['sync_version'],
        ])
            ->assertOk()
            ->assertJsonPath('data.amount', 180)
            ->json('data');

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'paid_amount' => 180,
            'remaining_amount' => 120,
            'status' => 'partially_paid',
        ]);
        $this->assertDatabaseHas('cashboxes', [
            'uuid' => $cashbox->uuid,
            'current_balance' => 180,
        ]);
        $this->assertDatabaseHas('journal_entries', ['type' => 'payment_update']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'payments.updated']);

        $this->putJson("/api/payments/{$payment['uuid']}", [
            'amount' => 190,
            'sync_version' => $payment['sync_version'],
        ])
            ->assertConflict()
            ->assertJsonPath('errors.type', 'sync_conflict');

        $this->deleteJson("/api/payments/{$updated['uuid']}")
            ->assertOk()
            ->assertJsonPath('message', 'Payment voided.');

        $this->assertSoftDeleted('payments', ['uuid' => $updated['uuid']]);
        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'paid_amount' => 0,
            'remaining_amount' => 300,
            'status' => 'unpaid',
        ]);
        $this->assertDatabaseHas('cashboxes', [
            'uuid' => $cashbox->uuid,
            'current_balance' => 0,
        ]);
        $this->assertDatabaseHas('journal_entries', ['type' => 'payment_delete']);
        $this->assertDatabaseHas('audit_logs', ['event' => 'payments.deleted']);
    }

    public function test_discount_permission_is_required_for_discounted_invoice(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Invoice Creator Without Discounts']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::FINANCE_VIEW,
                PermissionKey::FINANCE_INVOICES_CREATE,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);
        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-003',
            'full_name' => 'No Discount',
            'phone' => '+966500003003',
        ]);

        Sanctum::actingAs($user);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'discount_type' => 'fixed',
            'discount_value' => 5,
            'items' => [
                [
                    'description' => 'Exam',
                    'quantity' => 1,
                    'unit_price' => 50,
                ],
            ],
        ])->assertForbidden();
    }

    public function test_discount_permission_is_required_for_discounted_invoice_line(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Line Discount Blocked']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::FINANCE_VIEW,
                PermissionKey::FINANCE_INVOICES_CREATE,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);
        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-004',
            'full_name' => 'No Line Discount',
            'phone' => '+966500003004',
        ]);

        Sanctum::actingAs($user);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Exam',
                'quantity' => 1,
                'unit_price' => 50,
                'discount_value' => 5,
            ]],
        ])->assertForbidden();
    }

    public function test_price_override_permission_is_required_for_service_price_override(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Invoice Creator Without Price Override']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::FINANCE_VIEW,
                PermissionKey::FINANCE_INVOICES_CREATE,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);
        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-PRICE-001',
            'full_name' => 'No Price Override',
            'phone' => '+966500003005',
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'EXAM-OVERRIDE',
            'name' => 'Override Exam',
            'default_unit_price' => 100,
            'price_editable' => true,
            'is_active' => true,
        ]);

        Sanctum::actingAs($user);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'service_id' => $service->id,
                'description' => 'Override Exam',
                'quantity' => 1,
                'unit_price' => 125,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['items.*.unit_price']);
    }

    public function test_billing_settings_control_currency_discounts_rounding_and_price_editing(): void
    {
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        $this->billingSetting('default_currency', 'USD', 'string');

        $service = $this->postJson('/api/services', [
            'code' => 'BILL-SET',
            'name' => 'Billing settings service',
            'category' => 'restorative',
            'default_unit_price' => 100,
        ])
            ->assertCreated()
            ->assertJsonPath('data.currency', 'USD')
            ->json('data');

        $patient = Patient::query()->create([
            'file_number' => 'P-BILL-SET-001',
            'full_name' => 'Billing Settings Patient',
            'phone' => '+966500003901',
        ]);

        $this->billingSetting('allow_invoice_price_editing', false, 'boolean');

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'service_id' => $service['id'],
                'description' => 'Edited service price',
                'quantity' => 1,
                'unit_price' => 101,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['items.*.unit_price']);

        $this->billingSetting('allow_invoice_price_editing', true, 'boolean');
        $this->billingSetting('max_discount_percent_without_manager', 10, 'number');

        $role = Role::query()->create(['name' => 'Limited Discount Biller']);
        $role->permissions()->sync(Permission::query()
            ->whereIn('key', [
                PermissionKey::FINANCE_VIEW,
                PermissionKey::FINANCE_INVOICES_CREATE,
            ])
            ->pluck('id')
            ->all());
        Sanctum::actingAs(User::factory()->create(['role_id' => $role->id]));

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'discount_type' => 'percentage',
            'discount_value' => 10,
            'items' => [[
                'description' => 'Allowed discount',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.total', 90);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'discount_type' => 'percentage',
            'discount_value' => 15,
            'items' => [[
                'description' => 'Blocked discount',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])->assertForbidden();

        Sanctum::actingAs($admin);

        $this->billingSetting('price_rounding_method', 'up', 'string');
        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Round up',
                'quantity' => 1,
                'unit_price' => 10.001,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.total', 10.01);

        $this->billingSetting('price_rounding_method', 'down', 'string');
        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Round down',
                'quantity' => 1,
                'unit_price' => 10.009,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.total', 10);
    }

    public function test_price_override_permission_allows_override_and_records_audit(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Invoice Creator With Price Override']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::FINANCE_VIEW,
                PermissionKey::FINANCE_INVOICES_CREATE,
                PermissionKey::FINANCE_PRICES_OVERRIDE,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);
        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-PRICE-002',
            'full_name' => 'Price Override Allowed',
            'phone' => '+966500003006',
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'EXAM-ALLOWED',
            'name' => 'Allowed Override Exam',
            'default_unit_price' => 100,
            'price_editable' => true,
            'is_active' => true,
        ]);

        Sanctum::actingAs($user);

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'service_id' => $service->id,
                'description' => 'Allowed Override Exam',
                'quantity' => 1,
                'unit_price' => 125,
                'price_override_reason' => 'Manager approved special case.',
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.items.0.catalog_unit_price', 100)
            ->assertJsonPath('data.items.0.unit_price', 125)
            ->assertJsonPath('data.items.0.price_override_reason', 'Manager approved special case.')
            ->json('data');

        $this->assertDatabaseHas('invoice_items', [
            'invoice_id' => $invoice['id'],
            'service_id' => $service->id,
            'catalog_unit_price' => 100,
            'unit_price' => 125,
            'price_override_reason' => 'Manager approved special case.',
        ]);

        $audit = AuditLog::query()
            ->where('event', 'invoice_items.price_overridden')
            ->firstOrFail();

        $this->assertSame(125.0, (float) $audit->properties['unit_price']);
        $this->assertSame(100.0, (float) $audit->properties['catalog_unit_price']);
    }

    public function test_payment_cannot_exceed_invoice_remaining_balance(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-OVERPAY-001',
            'full_name' => 'Overpayment Guard',
            'phone' => '+966500003401',
        ]);

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Exam',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])->assertCreated()->json('data');

        $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'invoice_uuid' => $invoice['uuid'],
            'amount' => 100.01,
            'payment_method' => 'cash',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['amount']);

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
        ]);
    }

    public function test_invoice_discounts_cannot_exceed_available_subtotals(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-DISC-001',
            'full_name' => 'Discount Guard',
            'phone' => '+966500003402',
        ]);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'discount_type' => 'fixed',
            'discount_value' => 150,
            'items' => [[
                'description' => 'Exam',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['discount_value']);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Exam',
                'quantity' => 1,
                'unit_price' => 100,
                'discount_value' => 100.01,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['items.*.discount_value']);
    }

    public function test_negative_financial_values_are_rejected(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-NEG-001',
            'full_name' => 'Negative Guard',
            'phone' => '+966500003403',
        ]);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'tax_value' => -1,
            'items' => [[
                'description' => 'Exam',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])->assertUnprocessable();

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Exam',
                'quantity' => 1,
                'unit_price' => -1,
            ]],
        ])->assertUnprocessable();

        $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'amount' => -1,
            'payment_method' => 'cash',
        ])->assertUnprocessable();
    }

    public function test_payment_cannot_target_cashbox_and_bank_account_together(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-SETTLE-001',
            'full_name' => 'Settlement Guard',
            'phone' => '+966500003404',
        ]);
        $cashbox = Cashbox::query()->where('name', 'Main Cashbox')->firstOrFail();
        $bankAccount = BankAccount::query()->where('account_name', 'Main Bank Account')->firstOrFail();

        $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'amount' => 50,
            'payment_method' => 'cash',
            'cashbox_uuid' => $cashbox->uuid,
            'bank_account_uuid' => $bankAccount->uuid,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['cashbox_id', 'bank_account_id']);
    }

    public function test_invoice_payment_status_cannot_be_forced_from_request(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-STATUS-001',
            'full_name' => 'Status Guard',
            'phone' => '+966500003405',
        ]);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'status' => 'paid',
            'items' => [[
                'description' => 'Exam',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['status']);

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Exam',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])->assertCreated()->json('data');

        $this->putJson("/api/invoices/{$invoice['uuid']}", [
            'status' => 'partially_paid',
            'sync_version' => $invoice['sync_version'],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['status']);
    }

    public function test_financial_invoice_update_without_payments_records_reversal_and_new_journal(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-UPD-001',
            'full_name' => 'Invoice Update Guard',
            'phone' => '+966500003406',
        ]);

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Initial treatment',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])->assertCreated()->json('data');

        $this->putJson("/api/invoices/{$invoice['uuid']}", [
            'sync_version' => $invoice['sync_version'],
            'items' => [[
                'description' => 'Updated treatment',
                'quantity' => 1,
                'unit_price' => 150,
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.total', 150)
            ->assertJsonPath('data.remaining_amount', 150)
            ->assertJsonPath('data.status', 'unpaid');

        $this->assertDatabaseHas('journal_entries', ['source_id' => $invoice['id'], 'type' => 'invoice']);
        $this->assertDatabaseHas('journal_entries', ['source_id' => $invoice['id'], 'type' => 'invoice_update_reversal']);
        $this->assertDatabaseHas('journal_entries', ['source_id' => $invoice['id'], 'type' => 'invoice_update']);
        $this->assertSame(150.0, $this->journalNet($invoice['id'], '1100'));
        $this->assertSame(-150.0, $this->journalNet($invoice['id'], '4100'));
    }

    public function test_financial_invoice_update_with_payments_is_rejected(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-UPD-002',
            'full_name' => 'Paid Invoice Guard',
            'phone' => '+966500003407',
        ]);

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Treatment',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])->assertCreated()->json('data');

        $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'invoice_uuid' => $invoice['uuid'],
            'amount' => 40,
            'payment_method' => 'cash',
        ])->assertCreated();

        $this->putJson("/api/invoices/{$invoice['uuid']}", [
            'sync_version' => $invoice['sync_version'] + 1,
            'items' => [[
                'description' => 'Changed treatment',
                'quantity' => 1,
                'unit_price' => 120,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['invoice']);

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'total' => 100,
            'paid_amount' => 40,
            'remaining_amount' => 60,
            'status' => 'partially_paid',
        ]);
    }

    public function test_unpaid_invoice_delete_cancels_invoice_and_reverses_journal(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-CANCEL-001',
            'full_name' => 'Cancellation Guard',
            'phone' => '+966500003408',
        ]);

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Treatment',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])->assertCreated()->json('data');

        $this->deleteJson("/api/invoices/{$invoice['uuid']}", [
            'reason' => 'Duplicate invoice',
        ])
            ->assertOk()
            ->assertJsonPath('message', 'Invoice cancelled.');

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'status' => 'cancelled',
            'paid_amount' => 0,
            'remaining_amount' => 0,
            'deleted_at' => null,
        ]);
        $this->assertDatabaseHas('journal_entries', ['source_id' => $invoice['id'], 'type' => 'invoice_cancellation']);
        $this->assertSame(0.0, $this->journalNet($invoice['id'], '1100'));
        $this->assertSame(0.0, $this->journalNet($invoice['id'], '4100'));
        $this->assertDatabaseHas('audit_logs', ['event' => 'invoices.cancelled']);
    }

    public function test_paid_invoice_delete_is_rejected(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-CANCEL-002',
            'full_name' => 'Paid Cancellation Guard',
            'phone' => '+966500003409',
        ]);

        $invoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Treatment',
                'quantity' => 1,
                'unit_price' => 100,
            ]],
        ])->assertCreated()->json('data');

        $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'invoice_uuid' => $invoice['uuid'],
            'amount' => 100,
            'payment_method' => 'cash',
        ])->assertCreated();

        $this->deleteJson("/api/invoices/{$invoice['uuid']}")
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['invoice']);

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice['uuid'],
            'status' => 'paid',
            'paid_amount' => 100,
            'remaining_amount' => 0,
            'deleted_at' => null,
        ]);
        $this->assertDatabaseMissing('journal_entries', ['source_id' => $invoice['id'], 'type' => 'invoice_cancellation']);
    }

    public function test_invoice_receipt_and_journal_numbers_are_sequence_backed_and_unique(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-SEQ-001',
            'full_name' => 'Sequence Guard',
            'phone' => '+966500003410',
        ]);
        $period = now()->format('Ymd');

        $firstInvoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'First sequence invoice',
                'quantity' => 1,
                'unit_price' => 50,
            ]],
        ])->assertCreated()->json('data');

        $secondInvoice = $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [[
                'description' => 'Second sequence invoice',
                'quantity' => 1,
                'unit_price' => 60,
            ]],
        ])->assertCreated()->json('data');

        $this->assertSame("INV-{$period}-00001", $firstInvoice['invoice_number']);
        $this->assertSame("INV-{$period}-00002", $secondInvoice['invoice_number']);

        $firstPayment = $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'invoice_uuid' => $firstInvoice['uuid'],
            'amount' => 10,
            'payment_method' => 'cash',
        ])->assertCreated()->json('data');

        $secondPayment = $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'invoice_uuid' => $secondInvoice['uuid'],
            'amount' => 20,
            'payment_method' => 'cash',
        ])->assertCreated()->json('data');

        $this->assertSame("RCT-{$period}-00001", $firstPayment['reference_number']);
        $this->assertSame("RCT-{$period}-00002", $secondPayment['reference_number']);
        $this->assertSame(2, DB::table('invoices')->distinct()->count('invoice_number'));
        $this->assertSame(2, DB::table('payments')->distinct()->count('reference_number'));
        $this->assertSame(4, DB::table('journal_entries')->distinct()->count('entry_number'));
        $this->assertDatabaseHas('document_sequences', [
            'sequence_key' => "inv:{$period}",
            'current_value' => 2,
        ]);
        $this->assertDatabaseHas('document_sequences', [
            'sequence_key' => "rct:{$period}",
            'current_value' => 2,
        ]);
        $this->assertDatabaseHas('document_sequences', [
            'sequence_key' => "je:{$period}",
            'current_value' => 4,
        ]);
    }

    public function test_manual_payment_reference_numbers_must_be_unique(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-FIN-REF-001',
            'full_name' => 'Reference Guard',
            'phone' => '+966500003411',
        ]);

        $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'amount' => 10,
            'payment_method' => 'cash',
            'reference_number' => 'MANUAL-RCT-001',
        ])->assertCreated();

        $this->postJson('/api/payments', [
            'patient_uuid' => $patient->uuid,
            'amount' => 10,
            'payment_method' => 'cash',
            'reference_number' => 'MANUAL-RCT-001',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['reference_number']);
    }

    private function journalNet(int $invoiceId, string $accountCode): float
    {
        $net = DB::table('journal_entries')
            ->join('journal_entry_lines', 'journal_entries.id', '=', 'journal_entry_lines.journal_entry_id')
            ->where('journal_entries.source_type', \App\Models\Invoice::class)
            ->where('journal_entries.source_id', $invoiceId)
            ->where('journal_entry_lines.account_code', $accountCode)
            ->selectRaw('COALESCE(SUM(journal_entry_lines.debit - journal_entry_lines.credit), 0) as net')
            ->value('net');

        return round((float) $net, 2);
    }

    private function billingSetting(string $key, mixed $value, string $valueType): void
    {
        EnterpriseSetting::query()->updateOrCreate(
            [
                'category' => 'billing',
                'key' => $key,
                'scope_key' => 'clinic:default',
            ],
            [
                'scope_type' => 'clinic',
                'value' => $value,
                'value_type' => $valueType,
                'label' => $key,
                'description' => $key,
                'is_sensitive' => false,
                'is_overridable' => true,
                'sync_status' => 'synced',
                'sync_version' => 1,
            ],
        );
    }
}
