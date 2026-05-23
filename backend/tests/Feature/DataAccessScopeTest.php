<?php

namespace Tests\Feature;

use App\Models\Appointment;
use App\Models\Branch;
use App\Models\Doctor;
use App\Models\InventoryItem;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DataAccessScopeTest extends TestCase
{
    use RefreshDatabase;

    public function test_branch_restricted_user_sees_only_assigned_branch_records(): void
    {
        $this->seed();
        $north = Branch::query()->create(['name' => 'North', 'code' => 'NORTH', 'status' => 'active']);
        $south = Branch::query()->create(['name' => 'South', 'code' => 'SOUTH', 'status' => 'active']);
        $user = $this->userWithPermissions('North Reception', [
            PermissionKey::PATIENTS_VIEW,
            PermissionKey::APPOINTMENTS_VIEW,
            PermissionKey::VISITS_VIEW,
            PermissionKey::FINANCE_VIEW,
            PermissionKey::INVENTORY_VIEW,
        ]);
        $user->branches()->sync([$north->id]);

        $northPatient = $this->patient('North Patient', $north->id);
        $southPatient = $this->patient('South Patient', $south->id);
        $northAppointment = Appointment::query()->create($this->appointmentPayload($northPatient->id, $north->id, 11));
        $southAppointment = Appointment::query()->create($this->appointmentPayload($southPatient->id, $south->id, 22));
        $northVisit = $this->visit($northPatient->id, $north->id, 11);
        $southVisit = $this->visit($southPatient->id, $south->id, 22);
        $northInvoice = $this->invoice($northPatient->id, $north->id, 11);
        $southInvoice = $this->invoice($southPatient->id, $south->id, 22);
        Payment::query()->create($this->paymentPayload($northPatient->id, $northInvoice->id, $north->id));
        Payment::query()->create($this->paymentPayload($southPatient->id, $southInvoice->id, $south->id));
        InventoryItem::query()->create($this->inventoryPayload('North Gauze', $north->id));
        InventoryItem::query()->create($this->inventoryPayload('South Gauze', $south->id));

        Sanctum::actingAs($user);

        $this->getJson('/api/patients')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.full_name', 'North Patient');
        $this->getJson('/api/appointments')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.uuid', $northAppointment->uuid);
        $this->getJson('/api/visits')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.uuid', $northVisit->uuid);
        $this->getJson('/api/invoices')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.uuid', $northInvoice->uuid);
        $this->getJson('/api/payments')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/inventory-items')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'North Gauze');

        $this->getJson('/api/patients/'.$southPatient->uuid)->assertNotFound();
        $this->getJson('/api/appointments/'.$southAppointment->uuid)->assertNotFound();
        $this->getJson('/api/visits/'.$southVisit->uuid)->assertNotFound();
        $this->getJson('/api/invoices/'.$southInvoice->uuid)->assertNotFound();
    }

    public function test_doctor_restricted_user_sees_only_allowed_doctor_records(): void
    {
        $this->seed();
        $doctorA = Doctor::query()->create(['name' => 'Doctor A', 'status' => 'active']);
        $doctorB = Doctor::query()->create(['name' => 'Doctor B', 'status' => 'active']);
        $user = $this->userWithPermissions('Doctor A User', [
            PermissionKey::DOCTORS_VIEW,
            PermissionKey::PATIENTS_VIEW,
            PermissionKey::APPOINTMENTS_VIEW,
            PermissionKey::VISITS_VIEW,
            PermissionKey::FINANCE_VIEW,
        ]);
        $user->doctorAccess()->sync([$doctorA->id]);

        $patientA = $this->patient('Doctor A Patient');
        $patientB = $this->patient('Doctor B Patient');
        $appointmentA = Appointment::query()->create($this->appointmentPayload($patientA->id, null, $doctorA->id));
        $appointmentB = Appointment::query()->create($this->appointmentPayload($patientB->id, null, $doctorB->id));
        $visitA = $this->visit($patientA->id, null, $doctorA->id);
        $visitB = $this->visit($patientB->id, null, $doctorB->id);
        $invoiceA = $this->invoice($patientA->id, null, $doctorA->id);
        $invoiceB = $this->invoice($patientB->id, null, $doctorB->id);

        Sanctum::actingAs($user);

        $this->getJson('/api/doctors')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'Doctor A');
        $this->getJson('/api/patients')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.full_name', 'Doctor A Patient');
        $this->getJson('/api/appointments')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.uuid', $appointmentA->uuid);
        $this->getJson('/api/visits')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.uuid', $visitA->uuid);
        $this->getJson('/api/invoices')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.uuid', $invoiceA->uuid);

        $this->getJson('/api/doctors/'.$doctorB->uuid)->assertNotFound();
        $this->getJson('/api/appointments/'.$appointmentB->uuid)->assertNotFound();
        $this->getJson('/api/visits/'.$visitB->uuid)->assertNotFound();
        $this->getJson('/api/invoices/'.$invoiceB->uuid)->assertNotFound();
    }

    public function test_branch_scoped_user_without_assigned_branches_sees_no_branch_records_and_cannot_create(): void
    {
        $this->seed();
        $branch = Branch::query()->create(['name' => 'Locked Branch', 'code' => 'LOCKED', 'status' => 'active']);
        $this->patient('Hidden Branch Patient', $branch->id);
        InventoryItem::query()->create($this->inventoryPayload('Hidden Branch Item', $branch->id));
        $user = $this->userWithPermissions('Unassigned Branch Reception', [
            PermissionKey::PATIENTS_VIEW,
            PermissionKey::PATIENTS_CREATE,
            PermissionKey::INVENTORY_VIEW,
        ], branchScopeMode: Role::SCOPE_SCOPED);

        Sanctum::actingAs($user);

        $this->getJson('/api/patients')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/inventory-items')->assertOk()->assertJsonCount(0, 'data');

        $this->postJson('/api/patients', [
            'full_name' => 'No Branch Patient',
            'phone' => '0551112233',
        ])->assertNotFound();

        $this->postJson('/api/patients', [
            'branch_id' => $branch->id,
            'full_name' => 'Other Branch Patient',
            'phone' => '0551112244',
        ])->assertNotFound();
    }

    public function test_branch_scoped_user_with_assignment_cannot_create_records_without_branch(): void
    {
        $this->seed();
        $branch = Branch::query()->create(['name' => 'Assigned Branch', 'code' => 'ASSIGNED', 'status' => 'active']);
        $user = $this->userWithPermissions('Assigned Branch Reception', [
            PermissionKey::PATIENTS_CREATE,
        ], branchScopeMode: Role::SCOPE_SCOPED);
        $user->branches()->sync([$branch->id]);

        Sanctum::actingAs($user);

        $this->postJson('/api/patients', [
            'full_name' => 'Missing Branch Patient',
            'phone' => '0552112233',
        ])->assertNotFound();

        $this->postJson('/api/patients', [
            'branch_id' => $branch->id,
            'full_name' => 'Assigned Branch Patient',
            'phone' => '0552112244',
        ])->assertCreated();
    }

    public function test_doctor_scoped_user_without_allowed_doctors_sees_no_doctor_records_and_cannot_create(): void
    {
        $this->seed();
        $doctor = Doctor::query()->create(['name' => 'Hidden Doctor', 'status' => 'active']);
        $patient = $this->patient('Hidden Doctor Patient');
        Appointment::query()->create($this->appointmentPayload($patient->id, null, $doctor->id));
        $user = $this->userWithPermissions('Unassigned Doctor User', [
            PermissionKey::DOCTORS_VIEW,
            PermissionKey::APPOINTMENTS_VIEW,
            PermissionKey::APPOINTMENTS_CREATE,
        ], doctorScopeMode: Role::SCOPE_SCOPED);

        Sanctum::actingAs($user);

        $this->getJson('/api/doctors')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/appointments')->assertOk()->assertJsonCount(0, 'data');

        $this->postJson('/api/appointments', [
            'doctor_id' => $doctor->id,
            'title' => 'Blocked Doctor Appointment',
            'start_at' => now()->addDays(2)->toISOString(),
            'end_at' => now()->addDays(2)->addMinutes(30)->toISOString(),
        ])->assertNotFound();
    }

    public function test_doctor_scoped_user_with_assignment_cannot_create_dental_chart_items_without_doctor(): void
    {
        $this->seed();
        $doctor = Doctor::query()->create(['name' => 'Allowed Doctor', 'status' => 'active']);
        $patient = $this->patient('Allowed Doctor Patient');
        Appointment::query()->create($this->appointmentPayload($patient->id, null, $doctor->id));
        $user = $this->userWithPermissions('Assigned Doctor User', [
            PermissionKey::PATIENTS_VIEW,
            PermissionKey::DENTAL_CHART_VIEW,
            PermissionKey::DENTAL_CHART_CREATE,
        ], doctorScopeMode: Role::SCOPE_SCOPED);
        $user->doctorAccess()->sync([$doctor->id]);

        Sanctum::actingAs($user);

        $payload = [
            'tooth_number' => '11',
            'dentition_type' => 'permanent',
            'condition_code' => 'healthy',
        ];

        $this->postJson('/api/patients/'.$patient->uuid.'/dental-chart/items', $payload)
            ->assertNotFound();

        $this->postJson('/api/patients/'.$patient->uuid.'/dental-chart/items', [
            ...$payload,
            'doctor_id' => $doctor->id,
        ])->assertCreated();
    }

    public function test_admin_keeps_unrestricted_access_without_scope_assignments(): void
    {
        $this->seed();
        $north = Branch::query()->create(['name' => 'Admin North', 'code' => 'ANORTH', 'status' => 'active']);
        $south = Branch::query()->create(['name' => 'Admin South', 'code' => 'ASOUTH', 'status' => 'active']);
        $this->patient('Admin North Patient', $north->id);
        $this->patient('Admin South Patient', $south->id);

        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $this->getJson('/api/patients')
            ->assertOk()
            ->assertJsonCount(2, 'data');
    }

    private function userWithPermissions(
        string $roleName,
        array $permissionKeys,
        string $branchScopeMode = Role::SCOPE_UNRESTRICTED,
        string $doctorScopeMode = Role::SCOPE_UNRESTRICTED,
    ): User
    {
        $role = Role::query()->create([
            'name' => $roleName,
            'branch_scope_mode' => $branchScopeMode,
            'doctor_scope_mode' => $doctorScopeMode,
        ]);
        $role->permissions()->sync(Permission::query()->whereIn('key', $permissionKeys)->pluck('id')->all());

        return User::factory()->create(['role_id' => $role->id]);
    }

    private function patient(string $name, ?int $branchId = null): Patient
    {
        return Patient::query()->create([
            'branch_id' => $branchId,
            'file_number' => 'P'.Str::random(8),
            'full_name' => $name,
            'phone' => '05'.random_int(10000000, 99999999),
            'status' => 'active',
        ]);
    }

    private function appointmentPayload(int $patientId, ?int $branchId, int $doctorId): array
    {
        return [
            'branch_id' => $branchId,
            'patient_id' => $patientId,
            'doctor_id' => $doctorId,
            'title' => 'Scoped Appointment',
            'appointment_type' => 'consultation',
            'start_at' => now()->addDay(),
            'end_at' => now()->addDay()->addMinutes(30),
            'status' => 'new',
            'confirmation_status' => 'pending',
            'is_waiting_list' => false,
            'is_emergency' => false,
        ];
    }

    private function visit(int $patientId, ?int $branchId, int $doctorId): \App\Models\Visit
    {
        return \App\Models\Visit::query()->create([
            'patient_id' => $patientId,
            'branch_id' => $branchId,
            'doctor_id' => $doctorId,
            'visit_date' => now(),
            'status' => 'draft',
        ]);
    }

    private function invoice(int $patientId, ?int $branchId, int $doctorId): Invoice
    {
        return Invoice::query()->create([
            'patient_id' => $patientId,
            'branch_id' => $branchId,
            'doctor_id' => $doctorId,
            'invoice_number' => 'INV-'.Str::random(8),
            'invoice_date' => now(),
            'subtotal' => 100,
            'discount_value' => 0,
            'tax_value' => 0,
            'total' => 100,
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
        ]);
    }

    private function paymentPayload(int $patientId, int $invoiceId, ?int $branchId): array
    {
        return [
            'patient_id' => $patientId,
            'invoice_id' => $invoiceId,
            'branch_id' => $branchId,
            'amount' => 25,
            'payment_method' => 'cash',
            'payment_date' => now(),
        ];
    }

    private function inventoryPayload(string $name, int $branchId): array
    {
        return [
            'name' => $name,
            'unit' => 'box',
            'quantity_on_hand' => 10,
            'minimum_quantity' => 2,
            'purchase_price' => 5,
            'selling_price' => 7,
            'branch_id' => $branchId,
            'status' => 'active',
        ];
    }
}
