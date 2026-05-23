<?php

namespace Tests\Feature;

use App\Models\DoctorCommission;
use App\Models\Employee;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class EmployeesDoctorsModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_manage_doctors_employees_attendance_payroll_and_commissions(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $doctor = $this->postJson('/api/doctors', [
            'name' => 'Dr. Lina',
            'specialty' => 'Endodontics',
            'phone' => '+966500005001',
            'email' => 'lina@example.com',
            'commission_type' => 'percentage',
            'commission_value' => 30,
        ])
            ->assertCreated()
            ->assertJsonPath('data.name', 'Dr. Lina')
            ->json('data');

        $employee = $this->postJson('/api/employees', [
            'name' => 'Reception One',
            'phone' => '+966500005002',
            'email' => 'reception@example.com',
            'job_title' => 'Receptionist',
            'salary' => 4500,
            'hire_date' => now()->subMonth()->toISOString(),
            'branch_id' => 1,
        ])
            ->assertCreated()
            ->assertJsonPath('data.salary', 4500)
            ->json('data');

        $this->postJson('/api/attendance', [
            'employee_uuid' => $employee['uuid'],
            'attendance_date' => now()->toDateString(),
            'check_in' => now()->setTime(9, 0)->toISOString(),
            'check_out' => now()->setTime(17, 0)->toISOString(),
            'status' => 'present',
        ])
            ->assertCreated()
            ->assertJsonPath('data.employee_uuid', $employee['uuid']);

        $leave = $this->postJson('/api/employee-leaves', [
            'employee_uuid' => $employee['uuid'],
            'start_date' => now()->addDays(3)->toDateString(),
            'end_date' => now()->addDays(5)->toDateString(),
            'type' => 'annual',
            'notes' => 'Family travel',
        ])
            ->assertCreated()
            ->assertJsonPath('data.employee_uuid', $employee['uuid'])
            ->assertJsonPath('data.status', 'pending')
            ->json('data');

        $this->getJson('/api/employee-leaves?status=pending')
            ->assertOk()
            ->assertJsonFragment(['uuid' => $leave['uuid']]);

        $this->postJson('/api/employee-leaves/'.$leave['uuid'].'/approve')
            ->assertOk()
            ->assertJsonPath('data.status', 'approved');

        $this->postJson('/api/payrolls', [
            'year' => (int) now()->format('Y'),
            'month' => (int) now()->format('m'),
            'items' => [
                [
                    'employee_uuid' => $employee['uuid'],
                    'advances' => 200,
                    'deductions' => 100,
                ],
            ],
        ])
            ->assertCreated()
            ->assertJsonPath('data.gross_total', 4500)
            ->assertJsonPath('data.advances_total', 200)
            ->assertJsonPath('data.deductions_total', 100)
            ->assertJsonPath('data.net_total', 4200);

        DoctorCommission::query()->create([
            'doctor_id' => $doctor['id'],
            'revenue_amount' => 1000,
            'commission_amount' => 300,
            'commission_date' => now(),
        ]);

        $this->getJson('/api/commissions')
            ->assertOk()
            ->assertJsonFragment(['doctor_uuid' => $doctor['uuid']])
            ->assertJsonFragment(['commission_amount' => 300]);

        $this->getJson('/api/doctor-performance')
            ->assertOk()
            ->assertJsonFragment(['doctor_uuid' => $doctor['uuid']])
            ->assertJsonFragment(['commission_due' => 300]);
    }

    public function test_hr_permissions_control_write_routes(): void
    {
        $this->seed();
        $role = Role::query()->create(['name' => 'HR Viewer']);
        $permissionIds = Permission::query()
            ->whereIn('key', [
                PermissionKey::DOCTORS_VIEW,
                PermissionKey::EMPLOYEES_VIEW,
                PermissionKey::EMPLOYEE_LEAVES_VIEW,
                PermissionKey::PAYROLL_VIEW,
                PermissionKey::COMMISSIONS_VIEW,
            ])
            ->pluck('id')
            ->all();
        $role->permissions()->sync($permissionIds);
        $user = User::factory()->create(['role_id' => $role->id]);
        $employee = Employee::query()->create(['name' => 'Readonly', 'salary' => 1000]);

        Sanctum::actingAs($user);

        $this->getJson('/api/doctors')->assertOk();
        $this->postJson('/api/doctors', ['name' => 'Blocked'])->assertForbidden();
        $this->postJson('/api/employees', ['name' => 'Blocked'])->assertForbidden();
        $this->postJson('/api/attendance', [
            'employee_uuid' => $employee->uuid,
            'attendance_date' => now()->toDateString(),
            'status' => 'present',
        ])->assertForbidden();
        $this->getJson('/api/employee-leaves')->assertOk();
        $this->postJson('/api/employee-leaves', [
            'employee_uuid' => $employee->uuid,
            'start_date' => now()->toDateString(),
            'end_date' => now()->addDay()->toDateString(),
            'type' => 'annual',
        ])->assertForbidden();
        $this->postJson('/api/payrolls', [
            'year' => 2026,
            'month' => 5,
        ])->assertForbidden();
    }
}
