<?php

namespace Tests\Feature;

use App\Models\Appointment;
use App\Models\Branch;
use App\Models\Doctor;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Permission;
use App\Models\Role;
use App\Models\TreatmentPlan;
use App\Models\User;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class GlobalSearchTest extends TestCase
{
    use RefreshDatabase;

    public function test_global_search_returns_backend_results_for_enabled_modules(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = $this->patient('Needle Search Patient');
        $appointment = Appointment::query()->create($this->appointmentPayload($patient->id, 'Needle appointment'));
        $visit = $this->visit($patient->id, diagnosis: 'Needle diagnosis');
        $invoice = $this->invoice($patient->id, invoiceNumber: 'INV-NEEDLE-001');
        $plan = TreatmentPlan::query()->create($this->treatmentPlanPayload($patient->id, title: 'Needle treatment plan'));

        $this->getJson('/api/global-search?q=Needle&limit=2')
            ->assertOk()
            ->assertJsonFragment(['module' => 'patients', 'uuid' => $patient->uuid, 'route' => '/patients/'.$patient->uuid])
            ->assertJsonFragment(['module' => 'appointments', 'uuid' => $appointment->uuid, 'route' => '/appointments'])
            ->assertJsonFragment(['module' => 'visits', 'uuid' => $visit->uuid, 'route' => '/visits/'.$visit->uuid])
            ->assertJsonFragment(['module' => 'invoices', 'uuid' => $invoice->uuid, 'route' => '/invoices/'.$invoice->uuid])
            ->assertJsonFragment(['module' => 'treatment_plans', 'uuid' => $plan->uuid, 'route' => '/treatment-plans'])
            ->assertJsonPath('meta.limit', 2)
            ->assertJsonPath('meta.sections.patients.enabled', true);
    }

    public function test_global_search_respects_module_permissions(): void
    {
        $this->seed();
        $user = $this->userWithPermissions('Patient Search Only', [PermissionKey::PATIENTS_VIEW]);
        $patient = $this->patient('Permission Needle Patient');
        $invoice = $this->invoice($patient->id, invoiceNumber: 'INV-PERMISSION-NEEDLE');

        Sanctum::actingAs($user);

        $this->getJson('/api/global-search?q=Permission%20Needle')
            ->assertOk()
            ->assertJsonFragment(['module' => 'patients', 'uuid' => $patient->uuid])
            ->assertJsonMissing(['module' => 'invoices', 'uuid' => $invoice->uuid])
            ->assertJsonPath('meta.sections.patients.enabled', true)
            ->assertJsonPath('meta.sections.invoices.enabled', false);
    }

    public function test_global_search_respects_branch_scope(): void
    {
        $this->seed();
        $north = Branch::query()->create(['name' => 'North Search', 'code' => 'NSEARCH', 'status' => 'active']);
        $south = Branch::query()->create(['name' => 'South Search', 'code' => 'SSEARCH', 'status' => 'active']);
        $user = $this->userWithPermissions('North Search User', [
            PermissionKey::PATIENTS_VIEW,
            PermissionKey::APPOINTMENTS_VIEW,
            PermissionKey::VISITS_VIEW,
            PermissionKey::FINANCE_VIEW,
            PermissionKey::TREATMENT_PLANS_VIEW,
        ]);
        $user->branches()->sync([$north->id]);

        $northPatient = $this->patient('Scoped Needle North', $north->id);
        $southPatient = $this->patient('Scoped Needle South', $south->id);
        $northAppointment = Appointment::query()->create($this->appointmentPayload($northPatient->id, 'Scoped Needle North appointment', $north->id));
        $southAppointment = Appointment::query()->create($this->appointmentPayload($southPatient->id, 'Scoped Needle South appointment', $south->id));
        $northInvoice = $this->invoice($northPatient->id, $north->id, invoiceNumber: 'INV-SCOPED-NEEDLE-NORTH');
        $southInvoice = $this->invoice($southPatient->id, $south->id, invoiceNumber: 'INV-SCOPED-NEEDLE-SOUTH');

        Sanctum::actingAs($user);

        $this->getJson('/api/global-search?q=Scoped%20Needle&limit=10')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $northPatient->uuid])
            ->assertJsonFragment(['uuid' => $northAppointment->uuid])
            ->assertJsonFragment(['uuid' => $northInvoice->uuid])
            ->assertJsonMissing(['uuid' => $southPatient->uuid])
            ->assertJsonMissing(['uuid' => $southAppointment->uuid])
            ->assertJsonMissing(['uuid' => $southInvoice->uuid]);
    }

    public function test_global_search_respects_doctor_scope(): void
    {
        $this->seed();
        $doctorA = Doctor::query()->create(['name' => 'Search Doctor A', 'status' => 'active']);
        $doctorB = Doctor::query()->create(['name' => 'Search Doctor B', 'status' => 'active']);
        $user = $this->userWithPermissions('Doctor Search User', [
            PermissionKey::PATIENTS_VIEW,
            PermissionKey::APPOINTMENTS_VIEW,
            PermissionKey::VISITS_VIEW,
            PermissionKey::FINANCE_VIEW,
            PermissionKey::TREATMENT_PLANS_VIEW,
        ]);
        $user->doctorAccess()->sync([$doctorA->id]);

        $patientA = $this->patient('Doctor Needle A');
        $patientB = $this->patient('Doctor Needle B');
        $appointmentA = Appointment::query()->create($this->appointmentPayload($patientA->id, 'Doctor Needle A appointment', doctorId: $doctorA->id));
        $appointmentB = Appointment::query()->create($this->appointmentPayload($patientB->id, 'Doctor Needle B appointment', doctorId: $doctorB->id));

        Sanctum::actingAs($user);

        $this->getJson('/api/global-search?q=Doctor%20Needle&limit=10')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $patientA->uuid])
            ->assertJsonFragment(['uuid' => $appointmentA->uuid])
            ->assertJsonMissing(['uuid' => $patientB->uuid])
            ->assertJsonMissing(['uuid' => $appointmentB->uuid]);
    }

    private function userWithPermissions(string $roleName, array $permissionKeys): User
    {
        $role = Role::query()->create(['name' => $roleName]);
        $role->permissions()->sync(Permission::query()->whereIn('key', $permissionKeys)->pluck('id')->all());

        return User::factory()->create(['role_id' => $role->id]);
    }

    private function patient(string $name, ?int $branchId = null): Patient
    {
        return Patient::query()->create([
            'branch_id' => $branchId,
            'file_number' => 'GS-'.Str::random(8),
            'full_name' => $name,
            'phone' => '+9665'.random_int(10000000, 99999999),
            'status' => 'active',
        ]);
    }

    private function appointmentPayload(int $patientId, string $title, ?int $branchId = null, int $doctorId = 101): array
    {
        return [
            'patient_id' => $patientId,
            'branch_id' => $branchId,
            'doctor_id' => $doctorId,
            'title' => $title,
            'appointment_type' => 'consultation',
            'start_at' => now()->addDay(),
            'end_at' => now()->addDay()->addMinutes(30),
            'status' => 'new',
            'confirmation_status' => 'pending',
            'is_waiting_list' => false,
            'is_emergency' => false,
        ];
    }

    private function visit(int $patientId, ?int $branchId = null, int $doctorId = 101, string $diagnosis = 'Search diagnosis'): Visit
    {
        return Visit::query()->create([
            'patient_id' => $patientId,
            'branch_id' => $branchId,
            'doctor_id' => $doctorId,
            'visit_date' => now(),
            'diagnosis' => $diagnosis,
            'status' => 'draft',
        ]);
    }

    private function invoice(int $patientId, ?int $branchId = null, int $doctorId = 101, string $invoiceNumber = 'INV-GLOBAL-SEARCH'): Invoice
    {
        return Invoice::query()->create([
            'patient_id' => $patientId,
            'branch_id' => $branchId,
            'doctor_id' => $doctorId,
            'invoice_number' => $invoiceNumber,
            'invoice_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
        ]);
    }

    private function treatmentPlanPayload(int $patientId, ?int $branchId = null, int $doctorId = 101, string $title = 'Global search treatment'): array
    {
        return [
            'patient_id' => $patientId,
            'branch_id' => $branchId,
            'doctor_id' => $doctorId,
            'title' => $title,
            'diagnosis' => $title,
            'status' => 'draft',
            'approval_status' => 'draft',
            'estimated_total' => 100,
            'progress_percent' => 0,
        ];
    }
}
