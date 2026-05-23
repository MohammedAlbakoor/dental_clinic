<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Hr\StoreAttendanceRequest;
use App\Http\Resources\EmployeeAttendanceResource;
use App\Models\Employee;
use App\Models\EmployeeAttendance;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;

class AttendanceController extends ApiController
{
    public function index(Request $request): JsonResponse
    {
        $rows = EmployeeAttendance::query()
            ->with('employee')
            ->when($request->filled('employee_uuid'), fn (Builder $query) => $query->whereHas('employee', fn (Builder $employee) => $employee->where('uuid', $request->string('employee_uuid')->toString())))
            ->when($request->filled('from'), fn (Builder $query) => $query->where('attendance_date', '>=', $request->date('from')))
            ->when($request->filled('to'), fn (Builder $query) => $query->where('attendance_date', '<=', $request->date('to')))
            ->latest('attendance_date');

        $paginated = $rows
            ->paginate($this->perPage($request))
            ->through(fn (EmployeeAttendance $row): EmployeeAttendanceResource => new EmployeeAttendanceResource($row));

        return ApiResponse::paginated($paginated);
    }

    public function store(StoreAttendanceRequest $request): JsonResponse
    {
        $data = $request->validated();
        $employee = null;
        if (isset($data['employee_id'])) {
            $employee = Employee::query()->find($data['employee_id']);
        }
        if (! $employee && isset($data['employee_uuid'])) {
            $employee = Employee::query()->where('uuid', $data['employee_uuid'])->first();
        }
        if (! $employee) {
            throw ValidationException::withMessages(['employee_id' => ['Employee is required.']]);
        }

        $row = EmployeeAttendance::query()->create([
            'employee_id' => $employee->id,
            'attendance_date' => Carbon::parse($data['attendance_date']),
            'check_in' => isset($data['check_in']) ? Carbon::parse($data['check_in']) : null,
            'check_out' => isset($data['check_out']) ? Carbon::parse($data['check_out']) : null,
            'status' => $data['status'],
            'notes' => $data['notes'] ?? null,
            'created_by' => $request->user()?->id,
        ]);

        return ApiResponse::created(new EmployeeAttendanceResource($row->load('employee')), 'Attendance recorded.');
    }
}
