<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Hr\StoreEmployeeRequest;
use App\Http\Resources\EmployeeResource;
use App\Models\Employee;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class EmployeeController extends ApiController
{
    public function index(Request $request): JsonResponse
    {
        $employees = Employee::query()
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->orderBy('name');

        $paginated = $employees
            ->paginate($this->perPage($request))
            ->through(fn (Employee $employee): EmployeeResource => new EmployeeResource($employee));

        return ApiResponse::paginated($paginated);
    }

    public function store(StoreEmployeeRequest $request): JsonResponse
    {
        $data = $request->validated();
        $employee = Employee::query()->create([
            ...$data,
            'salary' => round((float) ($data['salary'] ?? 0), 2),
            'hire_date' => isset($data['hire_date']) ? Carbon::parse($data['hire_date']) : null,
            'status' => $data['status'] ?? 'active',
        ]);

        return ApiResponse::created(new EmployeeResource($employee), 'Employee created.');
    }

    public function show(Employee $employee): JsonResponse
    {
        return ApiResponse::success(new EmployeeResource($employee));
    }

    public function update(StoreEmployeeRequest $request, Employee $employee): JsonResponse
    {
        $employee->fill($request->validated())->save();

        return ApiResponse::success(new EmployeeResource($employee->refresh()), 'Employee updated.');
    }
}
