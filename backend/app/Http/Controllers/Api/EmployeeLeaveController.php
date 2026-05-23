<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Hr\StoreEmployeeLeaveRequest;
use App\Http\Requests\Hr\UpdateEmployeeLeaveRequest;
use App\Http\Resources\EmployeeLeaveResource;
use App\Models\Employee;
use App\Models\EmployeeLeave;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;

class EmployeeLeaveController extends ApiController
{
    public function index(Request $request): JsonResponse
    {
        $rows = EmployeeLeave::query()
            ->with('employee')
            ->when($request->filled('employee_uuid'), fn (Builder $query) => $query->whereHas('employee', fn (Builder $employee) => $employee->where('uuid', $request->string('employee_uuid')->toString())))
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('from'), fn (Builder $query) => $query->where('end_date', '>=', $request->date('from')))
            ->when($request->filled('to'), fn (Builder $query) => $query->where('start_date', '<=', $request->date('to')))
            ->latest('start_date')
            ->get();

        return ApiResponse::success(EmployeeLeaveResource::collection($rows));
    }

    public function store(StoreEmployeeLeaveRequest $request): JsonResponse
    {
        $data = $request->validated();
        $employee = $this->employeeFor($data);

        $leave = EmployeeLeave::query()->create([
            'employee_id' => $employee->id,
            'start_date' => Carbon::parse($data['start_date']),
            'end_date' => Carbon::parse($data['end_date']),
            'type' => $data['type'],
            'status' => $data['status'] ?? 'pending',
            'notes' => $data['notes'] ?? null,
            'created_by' => $request->user()?->id,
        ]);

        return ApiResponse::created(new EmployeeLeaveResource($leave->load('employee')), 'Leave request recorded.');
    }

    public function show(EmployeeLeave $employeeLeave): JsonResponse
    {
        return ApiResponse::success(new EmployeeLeaveResource($employeeLeave->load('employee')));
    }

    public function update(UpdateEmployeeLeaveRequest $request, EmployeeLeave $employeeLeave): JsonResponse
    {
        $data = $request->validated();

        if (array_key_exists('employee_id', $data) || array_key_exists('employee_uuid', $data)) {
            $data['employee_id'] = $this->employeeFor($data)->id;
            unset($data['employee_uuid']);
        }

        if (isset($data['start_date'])) {
            $data['start_date'] = Carbon::parse($data['start_date']);
        }
        if (isset($data['end_date'])) {
            $data['end_date'] = Carbon::parse($data['end_date']);
        }

        $employeeLeave->update($data);

        return ApiResponse::success(new EmployeeLeaveResource($employeeLeave->refresh()->load('employee')), 'Leave request updated.');
    }

    public function approve(EmployeeLeave $employeeLeave): JsonResponse
    {
        $employeeLeave->update(['status' => 'approved']);

        return ApiResponse::success(new EmployeeLeaveResource($employeeLeave->refresh()->load('employee')), 'Leave request approved.');
    }

    public function reject(EmployeeLeave $employeeLeave): JsonResponse
    {
        $employeeLeave->update(['status' => 'rejected']);

        return ApiResponse::success(new EmployeeLeaveResource($employeeLeave->refresh()->load('employee')), 'Leave request rejected.');
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function employeeFor(array $data): Employee
    {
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

        return $employee;
    }
}
