<?php

namespace Tests\Feature;

use App\Models\Appointment;
use App\Models\DentalChartItem;
use App\Models\Doctor;
use App\Models\InventoryItem;
use App\Models\Patient;
use App\Models\Permission;
use App\Models\Role;
use App\Models\ServiceCatalogItem;
use App\Models\TreatmentPlan;
use App\Models\TreatmentPlanItem;
use App\Models\TreatmentPlanStage;
use App\Models\User;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class VisitsModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_manage_complete_and_timeline_visits(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-VISIT-001',
            'full_name' => 'Clinical Review',
            'phone' => '+966500002001',
        ]);

        $appointment = Appointment::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 12,
            'chair_id' => 4,
            'title' => 'Review appointment',
            'appointment_type' => 'treatment',
            'start_at' => '2026-05-16T10:00:00+03:00',
            'end_at' => '2026-05-16T10:45:00+03:00',
            'status' => 'confirmed',
            'confirmation_status' => 'confirmed',
        ]);

        $service = ServiceCatalogItem::query()->create([
            'code' => 'TEMP-FILL',
            'name' => 'Temporary filling',
            'category' => 'restorative',
            'default_unit_price' => 150,
            'currency' => 'SAR',
            'price_editable' => true,
        ]);

        $created = $this->postJson('/api/visits', [
            'patient_uuid' => $patient->uuid,
            'appointment_uuid' => $appointment->uuid,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => '2026-05-16T10:05:00+03:00',
            'chief_complaint' => 'Pain on biting',
            'diagnosis' => 'Deep caries on upper molar',
            'treatment_done' => 'Temporary filling and root canal plan',
            'clinical_notes' => 'Patient tolerated procedure.',
            'next_visit_recommendation' => 'Root canal completion',
            'teeth' => [
                [
                    'tooth_number' => '16',
                    'surface' => 'occlusal',
                    'condition_before' => 'deep_caries',
                    'condition_after' => 'temporary_filling',
                    'treatment_code' => 'temporary_filling',
                    'service_id' => $service->id,
                    'proposed_unit_price' => 150,
                    'is_emergency_override' => true,
                    'emergency_override_reason' => 'Urgent pain relief before approved plan.',
                    'notes' => 'Temporary restoration placed.',
                ],
            ],
        ])
            ->assertCreated()
            ->assertJsonPath('data.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.status', 'draft')
            ->assertJsonPath('data.teeth.0.tooth_number', '16')
            ->assertJsonPath('data.teeth.0.service_id', $service->id)
            ->assertJsonPath('data.teeth.0.service_name', 'Temporary filling')
            ->assertJsonPath('data.teeth.0.proposed_unit_price', 150)
            ->assertJsonPath('data.teeth.0.is_emergency_override', true)
            ->json('data');

        $this->assertDatabaseHas('appointments', [
            'uuid' => $appointment->uuid,
            'visit_id' => $created['id'],
            'status' => 'in_treatment',
        ]);
        $this->assertDatabaseHas('tooth_events', [
            'visit_id' => $created['id'],
            'tooth_number' => '16',
            'event_type' => 'note',
        ]);

        $this->getJson("/api/visits?patient_uuid={$patient->uuid}&doctor_id=12&from=2026-05-16&to=2026-05-17")
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $created['uuid'])
            ->assertJsonPath('meta.statuses.0', 'draft');

        $updated = $this->putJson("/api/visits/{$created['uuid']}", [
            'diagnosis' => 'Confirmed deep caries',
            'sync_version' => $created['sync_version'],
            'teeth' => [
                [
                    'tooth_number' => '16',
                    'surface' => 'occlusal',
                    'condition_before' => 'deep_caries',
                    'condition_after' => 'root_canal',
                    'treatment_code' => 'root_canal',
                    'is_emergency_override' => true,
                    'emergency_override_reason' => 'Urgent root canal started before plan approval.',
                    'notes' => 'Canals prepared.',
                ],
            ],
        ])
            ->assertOk()
            ->assertJsonPath('data.diagnosis', 'Confirmed deep caries')
            ->json('data');

        $completed = $this->postJson("/api/visits/{$created['uuid']}/complete", [
            'sync_version' => $updated['sync_version'],
            'clinical_notes' => 'Completed root canal visit.',
        ])
            ->assertOk()
            ->assertJsonPath('data.status', 'completed')
            ->json('data');

        $this->assertDatabaseHas('appointments', [
            'uuid' => $appointment->uuid,
            'status' => 'completed',
        ]);
        $this->assertDatabaseHas('tooth_events', [
            'visit_id' => $completed['id'],
            'tooth_number' => '16',
            'event_type' => 'treatment',
        ]);
        $this->assertDatabaseHas('dental_chart_items', [
            'patient_id' => $patient->id,
            'visit_id' => $completed['id'],
            'tooth_number' => '16',
            'condition_code' => 'root_canal',
            'status' => 'completed',
        ]);

        $this->putJson("/api/visits/{$created['uuid']}", [
            'diagnosis' => 'Stale',
            'sync_version' => $created['sync_version'],
        ])
            ->assertConflict()
            ->assertJsonPath('errors.type', 'sync_conflict');

        $this->getJson("/api/patients/{$patient->uuid}/timeline")
            ->assertOk()
            ->assertJsonFragment(['event' => 'visits.completed'])
            ->assertJsonFragment(['event' => 'dental_chart.treatment']);

        $this->getJson("/api/patients/{$patient->uuid}/teeth/16/timeline")
            ->assertOk()
            ->assertJsonFragment(['visit_id' => $completed['id']]);

        $this->deleteJson("/api/visits/{$created['uuid']}")
            ->assertOk()
            ->assertJsonPath('message', 'Visit deleted.');

        $this->assertSoftDeleted('visits', ['uuid' => $created['uuid']]);
        $this->assertDatabaseHas('audit_logs', ['event' => 'visits.deleted']);
    }

    public function test_visit_create_requires_create_permission(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Visit Viewer']);
        $permission = Permission::query()->where('key', PermissionKey::VISITS_VIEW)->firstOrFail();
        $role->permissions()->sync([$permission->id]);

        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-VISIT-002',
            'full_name' => 'No Create',
            'phone' => '+966500002002',
        ]);

        Sanctum::actingAs($user);

        $this->postJson('/api/visits', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 12,
            'visit_date' => '2026-05-16T10:05:00+03:00',
        ])
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_blocked_patient_visit_requires_manager_override_and_vip_does_not_block(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Visit Creator Without Patient Override']);
        $role->permissions()->sync(Permission::query()
            ->whereIn('key', [
                PermissionKey::VISITS_VIEW,
                PermissionKey::VISITS_CREATE,
            ])
            ->pluck('id')
            ->all());
        $user = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($user);

        $blocked = Patient::query()->create([
            'file_number' => 'P-BLOCKED-VISIT',
            'full_name' => 'Blocked Visit Patient',
            'phone' => '+966500004001',
            'status' => 'blocked',
        ]);

        $payload = [
            'patient_uuid' => $blocked->uuid,
            'doctor_id' => 52,
            'branch_id' => 1,
            'visit_date' => '2026-05-21T10:00:00+03:00',
            'chief_complaint' => 'Emergency review request',
        ];

        $this->postJson('/api/visits', $payload)
            ->assertForbidden();

        $role->permissions()->sync(Permission::query()
            ->whereIn('key', [
                PermissionKey::VISITS_VIEW,
                PermissionKey::VISITS_CREATE,
                PermissionKey::PATIENTS_STATUS_OVERRIDE,
            ])
            ->pluck('id')
            ->all());
        $user->refresh()->load('role.permissions');

        $this->postJson('/api/visits', [
            ...$payload,
            'patient_status_override' => true,
            'patient_status_override_reason' => 'Manager approved urgent blocked patient visit.',
        ])
            ->assertCreated()
            ->assertJsonPath('data.patient_status', 'blocked');

        $this->assertDatabaseHas('audit_logs', [
            'event' => 'patients.status_override',
            'auditable_type' => Visit::class,
        ]);

        $vip = Patient::query()->create([
            'file_number' => 'P-VIP-VISIT',
            'full_name' => 'VIP Visit Patient',
            'phone' => '+966500004002',
            'status' => 'vip',
        ]);

        $this->postJson('/api/visits', [
            ...$payload,
            'patient_uuid' => $vip->uuid,
            'doctor_id' => 53,
            'chief_complaint' => 'VIP review',
        ])
            ->assertCreated()
            ->assertJsonPath('data.patient_status', 'vip');
    }

    public function test_complete_permission_controls_complete_route(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Visit Editor']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::VISITS_VIEW,
                PermissionKey::VISITS_CREATE,
                PermissionKey::VISITS_UPDATE,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);

        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-VISIT-003',
            'full_name' => 'No Complete',
            'phone' => '+966500002003',
        ]);

        Sanctum::actingAs($user);

        $created = $this->postJson('/api/visits', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 12,
            'visit_date' => '2026-05-16T10:05:00+03:00',
        ])
            ->assertCreated()
            ->json('data');

        $this->postJson("/api/visits/{$created['uuid']}/complete")
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_visit_executes_treatment_plan_item_and_invoice_links_to_service_not_diagnosis(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-VISIT-PLAN-001',
            'full_name' => 'Plan Visit Patient',
            'phone' => '+966500002031',
        ]);
        $diagnosis = DentalChartItem::query()->create([
            'patient_id' => $patient->id,
            'tooth_number' => '26',
            'dentition_type' => 'permanent',
            'surface' => 'occlusal',
            'condition_code' => 'deep_caries',
            'status' => 'planned',
            'severity' => 'urgent',
            'color' => '#dc2626',
            'sync_version' => 1,
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'RCT-26',
            'name' => 'Root canal planned service',
            'category' => 'endodontics',
            'default_unit_price' => 800,
            'currency' => 'SAR',
            'price_editable' => true,
        ]);
        $plan = TreatmentPlan::query()->create([
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'plan_number' => 'TP-VISIT-001',
            'title' => 'Root canal plan',
            'diagnosis' => 'Deep caries',
            'status' => 'approved',
            'approval_status' => 'approved',
            'sync_version' => 1,
        ]);
        $stage = TreatmentPlanStage::query()->create([
            'treatment_plan_id' => $plan->id,
            'name' => 'Treatment',
            'sequence' => 1,
            'status' => 'planned',
            'sync_version' => 1,
        ]);
        $planItem = TreatmentPlanItem::query()->create([
            'treatment_plan_id' => $plan->id,
            'stage_id' => $stage->id,
            'patient_id' => $patient->id,
            'dental_chart_item_id' => $diagnosis->id,
            'service_id' => $service->id,
            'tooth_number' => '26',
            'surface' => 'occlusal',
            'treatment_code' => $service->code,
            'description' => 'Root canal treatment',
            'priority' => 'urgent',
            'status' => 'planned',
            'quantity' => 1,
            'unit_price' => 800,
            'estimated_total' => 800,
            'sync_version' => 1,
        ]);

        $visit = $this->postJson('/api/visits', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => '2026-05-16T11:00:00+03:00',
            'diagnosis' => 'Deep caries',
            'treatment_done' => 'Root canal treatment',
            'teeth' => [[
                'tooth_number' => '26',
                'treatment_plan_item_id' => $planItem->id,
                'dental_chart_item_id' => $diagnosis->id,
                'surface' => 'occlusal',
                'condition_before' => 'deep_caries',
                'condition_after' => 'root_canal',
                'service_id' => $service->id,
                'treatment_code' => $service->code,
                'proposed_unit_price' => 800,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.teeth.0.treatment_plan_item_id', $planItem->id)
            ->assertJsonPath('data.teeth.0.dental_chart_item_id', $diagnosis->id)
            ->json('data');

        $this->assertDatabaseHas('treatment_plan_items', [
            'id' => $planItem->id,
            'visit_id' => $visit['id'],
            'status' => 'in_progress',
        ]);
        $this->assertDatabaseHas('dental_chart_items', [
            'id' => $diagnosis->id,
            'visit_id' => $visit['id'],
            'status' => 'in_progress',
        ]);

        $completed = $this->postJson("/api/visits/{$visit['uuid']}/complete", [
            'sync_version' => $visit['sync_version'],
        ])
            ->assertOk()
            ->json('data');

        $this->assertDatabaseHas('treatment_plan_items', [
            'id' => $planItem->id,
            'visit_id' => $visit['id'],
            'status' => 'completed',
        ]);
        $this->assertDatabaseHas('dental_chart_items', [
            'id' => $diagnosis->id,
            'visit_id' => $visit['id'],
            'status' => 'completed',
        ]);

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'visit_uuid' => $completed['uuid'],
            'doctor_id' => 12,
            'branch_id' => 1,
            'items' => [[
                'treatment_plan_item_id' => $planItem->id,
                'visit_uuid' => $completed['uuid'],
                'service_id' => $service->id,
                'tooth_number' => '26',
                'surface' => 'occlusal',
                'description' => $service->name,
                'quantity' => 1,
                'unit_price' => 800,
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.items.0.treatment_plan_item_id', $planItem->id)
            ->assertJsonPath('data.items.0.service_id', $service->id)
            ->assertJsonPath('data.items.0.description', 'Root canal planned service');
    }

    public function test_visit_requires_emergency_override_permission_for_treatment_without_plan(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Visit Creator Without Emergency Override']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::VISITS_VIEW,
                PermissionKey::VISITS_CREATE,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);

        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-VISIT-EMERGENCY-001',
            'full_name' => 'Emergency Override Patient',
            'phone' => '+966500002041',
            'branch_id' => 1,
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'EMERG-FILL',
            'name' => 'Emergency filling',
            'category' => 'restorative',
            'default_unit_price' => 200,
            'currency' => 'SAR',
            'price_editable' => true,
        ]);

        Sanctum::actingAs($user);

        $this->postJson('/api/visits', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => '2026-05-16T11:30:00+03:00',
            'teeth' => [[
                'tooth_number' => '16',
                'surface' => 'occlusal',
                'service_id' => $service->id,
                'is_emergency_override' => true,
                'emergency_override_reason' => 'Emergency treatment required immediately.',
            ]],
        ])
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_admin_can_record_emergency_treatment_without_plan_with_audit_log(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-VISIT-EMERGENCY-002',
            'full_name' => 'Emergency Audit Patient',
            'phone' => '+966500002042',
            'branch_id' => 1,
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => 'EMERG-RCT',
            'name' => 'Emergency root canal',
            'category' => 'endodontics',
            'default_unit_price' => 600,
            'currency' => 'SAR',
            'price_editable' => true,
        ]);

        $visit = $this->postJson('/api/visits', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => '2026-05-16T11:45:00+03:00',
            'teeth' => [[
                'tooth_number' => '26',
                'surface' => 'occlusal',
                'service_id' => $service->id,
                'is_emergency_override' => true,
                'emergency_override_reason' => 'Emergency root canal was clinically required.',
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.teeth.0.is_emergency_override', true)
            ->assertJsonPath('data.teeth.0.emergency_override_reason', 'Emergency root canal was clinically required.')
            ->json('data');

        $this->assertDatabaseHas('audit_logs', [
            'event' => 'visits.emergency_override',
            'auditable_type' => Visit::class,
            'auditable_id' => $visit['id'],
        ]);
    }

    public function test_visit_rejects_non_approved_or_service_less_treatment_plan_items(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $draftFixture = $this->makeVisitTreatmentPlanFixture('DRAFT-EXEC');
        $draftFixture['plan']->forceFill([
            'status' => 'draft',
            'approval_status' => 'draft',
        ])->save();

        $this->postJson('/api/visits', [
            'patient_uuid' => $draftFixture['patient']->uuid,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => '2026-05-16T12:00:00+03:00',
            'teeth' => [[
                'tooth_number' => '26',
                'treatment_plan_item_id' => $draftFixture['item']->id,
                'surface' => 'occlusal',
                'service_id' => $draftFixture['service']->id,
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['teeth.*.treatment_plan_item_id']);

        $serviceLessFixture = $this->makeVisitTreatmentPlanFixture('NO-SERVICE-EXEC');
        $serviceLessFixture['item']->forceFill([
            'service_id' => null,
            'treatment_code' => null,
        ])->save();

        $this->postJson('/api/visits', [
            'patient_uuid' => $serviceLessFixture['patient']->uuid,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => '2026-05-16T12:15:00+03:00',
            'teeth' => [[
                'tooth_number' => '26',
                'treatment_plan_item_id' => $serviceLessFixture['item']->id,
                'surface' => 'occlusal',
            ]],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['teeth.*.treatment_plan_item_id']);
    }

    public function test_removing_treatment_plan_tooth_from_visit_restores_item_and_diagnosis_status(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $fixture = $this->makeVisitTreatmentPlanFixture('REMOVE', itemStatus: 'accepted', approvalStatus: 'patient_approved');

        $visit = $this->postJson('/api/visits', [
            'patient_uuid' => $fixture['patient']->uuid,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => '2026-05-16T12:00:00+03:00',
            'teeth' => [[
                'tooth_number' => '26',
                'treatment_plan_item_id' => $fixture['item']->id,
                'dental_chart_item_id' => $fixture['diagnosis']->id,
                'surface' => 'occlusal',
                'service_id' => $fixture['service']->id,
            ]],
        ])
            ->assertCreated()
            ->json('data');

        $this->assertDatabaseHas('visit_teeth', [
            'visit_id' => $visit['id'],
            'treatment_plan_item_id' => $fixture['item']->id,
            'previous_treatment_plan_item_status' => 'accepted',
        ]);

        $this->putJson("/api/visits/{$visit['uuid']}", [
            'sync_version' => $visit['sync_version'],
            'teeth' => [],
        ])
            ->assertOk()
            ->assertJsonPath('data.teeth', []);

        $this->assertDatabaseHas('treatment_plan_items', [
            'id' => $fixture['item']->id,
            'visit_id' => null,
            'status' => 'accepted',
            'completed_at' => null,
        ]);
        $this->assertDatabaseHas('dental_chart_items', [
            'id' => $fixture['diagnosis']->id,
            'visit_id' => null,
            'status' => 'planned',
        ]);
        $this->assertDatabaseMissing('visit_teeth', [
            'visit_id' => $visit['id'],
            'treatment_plan_item_id' => $fixture['item']->id,
        ]);
    }

    public function test_cancelling_visit_restores_linked_treatment_plan_items(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $fixture = $this->makeVisitTreatmentPlanFixture('CANCEL');

        $visit = $this->postJson('/api/visits', [
            'patient_uuid' => $fixture['patient']->uuid,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => '2026-05-16T12:30:00+03:00',
            'teeth' => [[
                'tooth_number' => '26',
                'treatment_plan_item_id' => $fixture['item']->id,
                'dental_chart_item_id' => $fixture['diagnosis']->id,
                'surface' => 'occlusal',
                'service_id' => $fixture['service']->id,
            ]],
        ])
            ->assertCreated()
            ->json('data');

        $this->putJson("/api/visits/{$visit['uuid']}", [
            'sync_version' => $visit['sync_version'],
            'status' => 'cancelled',
        ])
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled');

        $this->assertDatabaseHas('treatment_plan_items', [
            'id' => $fixture['item']->id,
            'visit_id' => null,
            'status' => 'planned',
            'completed_at' => null,
        ]);
        $this->assertDatabaseHas('dental_chart_items', [
            'id' => $fixture['diagnosis']->id,
            'visit_id' => null,
            'status' => 'planned',
        ]);
    }

    public function test_completing_visit_only_completes_currently_linked_treatment_plan_items(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $fixture = $this->makeVisitTreatmentPlanFixture('COMPLETE');
        $secondDiagnosis = DentalChartItem::query()->create([
            'patient_id' => $fixture['patient']->id,
            'tooth_number' => '27',
            'dentition_type' => 'permanent',
            'surface' => 'occlusal',
            'condition_code' => 'deep_caries',
            'status' => 'planned',
            'severity' => 'urgent',
            'color' => '#dc2626',
            'sync_version' => 1,
        ]);
        $secondService = ServiceCatalogItem::query()->create([
            'code' => 'RCT-COMPLETE-B',
            'name' => 'Second root canal planned service',
            'category' => 'endodontics',
            'default_unit_price' => 700,
            'currency' => 'SAR',
            'price_editable' => true,
        ]);
        $secondItem = TreatmentPlanItem::query()->create([
            'treatment_plan_id' => $fixture['plan']->id,
            'stage_id' => $fixture['stage']->id,
            'patient_id' => $fixture['patient']->id,
            'dental_chart_item_id' => $secondDiagnosis->id,
            'service_id' => $secondService->id,
            'tooth_number' => '27',
            'surface' => 'occlusal',
            'treatment_code' => $secondService->code,
            'description' => 'Second root canal treatment',
            'priority' => 'normal',
            'status' => 'planned',
            'quantity' => 1,
            'unit_price' => 700,
            'estimated_total' => 700,
            'sync_version' => 1,
        ]);

        $visit = $this->postJson('/api/visits', [
            'patient_uuid' => $fixture['patient']->uuid,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => '2026-05-16T13:00:00+03:00',
            'teeth' => [[
                'tooth_number' => '26',
                'treatment_plan_item_id' => $fixture['item']->id,
                'dental_chart_item_id' => $fixture['diagnosis']->id,
                'surface' => 'occlusal',
                'service_id' => $fixture['service']->id,
            ], [
                'tooth_number' => '27',
                'treatment_plan_item_id' => $secondItem->id,
                'dental_chart_item_id' => $secondDiagnosis->id,
                'surface' => 'occlusal',
                'service_id' => $secondService->id,
            ]],
        ])
            ->assertCreated()
            ->json('data');

        $updated = $this->putJson("/api/visits/{$visit['uuid']}", [
            'sync_version' => $visit['sync_version'],
            'teeth' => [[
                'tooth_number' => '26',
                'treatment_plan_item_id' => $fixture['item']->id,
                'dental_chart_item_id' => $fixture['diagnosis']->id,
                'surface' => 'occlusal',
                'service_id' => $fixture['service']->id,
            ]],
        ])
            ->assertOk()
            ->json('data');

        $this->postJson("/api/visits/{$visit['uuid']}/complete", [
            'sync_version' => $updated['sync_version'],
        ])->assertOk();

        $this->assertDatabaseHas('treatment_plan_items', [
            'id' => $fixture['item']->id,
            'visit_id' => $visit['id'],
            'status' => 'completed',
        ]);
        $this->assertDatabaseHas('treatment_plan_items', [
            'id' => $secondItem->id,
            'visit_id' => null,
            'status' => 'planned',
            'completed_at' => null,
        ]);
        $this->assertDatabaseHas('dental_chart_items', [
            'id' => $secondDiagnosis->id,
            'visit_id' => null,
            'status' => 'planned',
        ]);
    }

    public function test_visit_stock_usage_deducts_inventory_and_creates_usage_movement(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-VISIT-STOCK-001',
            'full_name' => 'Stock Usage',
            'phone' => '+966500002101',
            'branch_id' => 1,
        ]);
        $visit = \App\Models\Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => now(),
            'status' => 'draft',
        ]);
        $item = InventoryItem::query()->create([
            'name' => 'Composite Syringe',
            'unit' => 'piece',
            'quantity_on_hand' => 5,
            'minimum_quantity' => 1,
            'purchase_price' => 12.5,
            'branch_id' => 1,
            'status' => 'active',
        ]);

        $usage = $this->postJson("/api/visits/{$visit->uuid}/stock-usages", [
            'inventory_item_uuid' => $item->uuid,
            'quantity' => 2,
            'notes' => 'Used during filling',
        ])
            ->assertCreated()
            ->assertJsonPath('data.visit_uuid', $visit->uuid)
            ->assertJsonPath('data.inventory_item_uuid', $item->uuid)
            ->assertJsonPath('data.quantity', 2)
            ->assertJsonPath('data.unit_cost', 12.5)
            ->assertJsonPath('data.total_cost', 25)
            ->json('data');

        $this->assertDatabaseHas('inventory_items', [
            'id' => $item->id,
            'quantity_on_hand' => 3,
        ]);
        $this->assertDatabaseHas('inventory_movements', [
            'inventory_item_id' => $item->id,
            'type' => 'usage',
            'quantity' => -2,
            'balance_after' => 3,
            'reference_type' => \App\Models\TreatmentStockUsage::class,
            'reference_id' => $usage['id'],
        ]);
        $this->assertDatabaseHas('audit_logs', ['event' => 'treatment_stock_usages.created']);

        $this->getJson("/api/visits/{$visit->uuid}/stock-usages")
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $usage['uuid'])
            ->assertJsonPath('data.0.inventory_item_name', 'Composite Syringe');
    }

    public function test_visit_stock_usage_rolls_back_when_quantity_exceeds_stock(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-VISIT-STOCK-002',
            'full_name' => 'Stock Rollback',
            'phone' => '+966500002102',
            'branch_id' => 1,
        ]);
        $visit = \App\Models\Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 12,
            'branch_id' => 1,
            'visit_date' => now(),
            'status' => 'draft',
        ]);
        $item = InventoryItem::query()->create([
            'name' => 'Limited Bond',
            'unit' => 'bottle',
            'quantity_on_hand' => 1,
            'minimum_quantity' => 1,
            'purchase_price' => 20,
            'branch_id' => 1,
            'status' => 'active',
        ]);

        $this->postJson("/api/visits/{$visit->uuid}/stock-usages", [
            'inventory_item_uuid' => $item->uuid,
            'quantity' => 2,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['quantity']);

        $this->assertDatabaseHas('inventory_items', [
            'id' => $item->id,
            'quantity_on_hand' => 1,
        ]);
        $this->assertDatabaseMissing('treatment_stock_usages', [
            'inventory_item_id' => $item->id,
            'visit_id' => $visit->id,
        ]);
        $this->assertDatabaseMissing('inventory_movements', [
            'inventory_item_id' => $item->id,
            'type' => 'usage',
        ]);
    }

    public function test_visit_stock_usage_requires_inventory_update_permission(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Visit Inventory Viewer']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::VISITS_VIEW,
                PermissionKey::VISITS_UPDATE,
                PermissionKey::INVENTORY_VIEW,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);

        $user = User::factory()->create(['role_id' => $role->id]);
        $patient = Patient::query()->create([
            'file_number' => 'P-VISIT-STOCK-003',
            'full_name' => 'No Stock Permission',
            'phone' => '+966500002103',
        ]);
        $visit = \App\Models\Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 12,
            'visit_date' => now(),
            'status' => 'draft',
        ]);
        $item = InventoryItem::query()->create([
            'name' => 'No Permission Gauze',
            'unit' => 'pack',
            'quantity_on_hand' => 5,
            'minimum_quantity' => 1,
            'purchase_price' => 5,
            'status' => 'active',
        ]);

        Sanctum::actingAs($user);

        $this->postJson("/api/visits/{$visit->uuid}/stock-usages", [
            'inventory_item_uuid' => $item->uuid,
            'quantity' => 1,
        ])
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_visit_uses_most_specific_service_pricing_rule(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-VISIT-PRICE-001',
            'full_name' => 'Pricing Rule Patient',
            'phone' => '+966500002901',
            'branch_id' => 1,
        ]);
        $doctor = Doctor::query()->create([
            'name' => 'Pricing Doctor',
            'status' => 'active',
        ]);

        $service = $this->postJson('/api/services', [
            'code' => 'ADV-CROWN',
            'name' => 'Advanced crown',
            'category' => 'prosthodontics',
            'default_unit_price' => 500,
            'currency' => 'SAR',
            'pricing_rules' => [
                [
                    'tooth_type' => 'molar',
                    'unit_price' => 750,
                    'priority' => 1,
                ],
                [
                    'tooth_type' => 'molar',
                    'surface_count' => 3,
                    'severity' => 'high',
                    'doctor_id' => $doctor->id,
                    'branch_id' => 1,
                    'material_type' => 'zirconia',
                    'unit_price' => 900,
                    'priority' => 5,
                ],
            ],
        ])
            ->assertCreated()
            ->assertJsonPath('data.pricing_rules.0.unit_price', 750)
            ->json('data');

        $created = $this->postJson('/api/visits', [
            'patient_uuid' => $patient->uuid,
            'doctor_id' => $doctor->id,
            'branch_id' => 1,
            'visit_date' => '2026-05-22T10:00:00+03:00',
            'teeth' => [[
                'tooth_number' => '36',
                'surface' => 'occlusal',
                'surface_count' => 3,
                'severity' => 'high',
                'material_type' => 'zirconia',
                'service_id' => $service['id'],
                'is_emergency_override' => true,
                'emergency_override_reason' => 'Emergency crown preparation before approved plan.',
            ]],
        ])
            ->assertCreated()
            ->assertJsonPath('data.teeth.0.proposed_unit_price', 900)
            ->assertJsonPath('data.teeth.0.surface_count', 3)
            ->assertJsonPath('data.teeth.0.severity', 'high')
            ->assertJsonPath('data.teeth.0.material_type', 'zirconia')
            ->json('data');

        $this->putJson("/api/visits/{$created['uuid']}", [
            'sync_version' => $created['sync_version'],
            'teeth' => [[
                'tooth_number' => '11',
                'surface' => 'buccal',
                'service_id' => $service['id'],
                'is_emergency_override' => true,
                'emergency_override_reason' => 'Emergency treatment was clinically required.',
            ]],
        ])
            ->assertOk()
            ->assertJsonPath('data.teeth.0.proposed_unit_price', 500);
    }

    private function makeVisitTreatmentPlanFixture(
        string $suffix,
        string $itemStatus = 'planned',
        string $approvalStatus = 'approved',
    ): array {
        $patient = Patient::query()->create([
            'file_number' => "P-VISIT-PLAN-{$suffix}",
            'full_name' => "Plan Visit {$suffix}",
            'phone' => '+96650020'.substr(str_pad((string) abs(crc32($suffix)), 7, '0', STR_PAD_LEFT), 0, 7),
            'branch_id' => 1,
        ]);
        $diagnosis = DentalChartItem::query()->create([
            'patient_id' => $patient->id,
            'tooth_number' => '26',
            'dentition_type' => 'permanent',
            'surface' => 'occlusal',
            'condition_code' => 'deep_caries',
            'status' => 'planned',
            'severity' => 'urgent',
            'color' => '#dc2626',
            'sync_version' => 1,
        ]);
        $service = ServiceCatalogItem::query()->create([
            'code' => "RCT-{$suffix}",
            'name' => "Root canal {$suffix}",
            'category' => 'endodontics',
            'default_unit_price' => 800,
            'currency' => 'SAR',
            'price_editable' => true,
        ]);
        $plan = TreatmentPlan::query()->create([
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'plan_number' => "TP-VISIT-{$suffix}",
            'title' => "Root canal plan {$suffix}",
            'diagnosis' => 'Deep caries',
            'status' => 'approved',
            'approval_status' => $approvalStatus,
            'sync_version' => 1,
        ]);
        $stage = TreatmentPlanStage::query()->create([
            'treatment_plan_id' => $plan->id,
            'name' => 'Treatment',
            'sequence' => 1,
            'status' => 'planned',
            'sync_version' => 1,
        ]);
        $item = TreatmentPlanItem::query()->create([
            'treatment_plan_id' => $plan->id,
            'stage_id' => $stage->id,
            'patient_id' => $patient->id,
            'dental_chart_item_id' => $diagnosis->id,
            'service_id' => $service->id,
            'tooth_number' => '26',
            'surface' => 'occlusal',
            'treatment_code' => $service->code,
            'description' => "Root canal treatment {$suffix}",
            'priority' => 'urgent',
            'status' => $itemStatus,
            'quantity' => 1,
            'unit_price' => 800,
            'estimated_total' => 800,
            'sync_version' => 1,
        ]);

        return [
            'patient' => $patient,
            'diagnosis' => $diagnosis,
            'service' => $service,
            'plan' => $plan,
            'stage' => $stage,
            'item' => $item,
        ];
    }
}
