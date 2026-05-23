<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Hr\StorePayrollRequest;
use App\Http\Resources\PayrollResource;
use App\Models\Employee;
use App\Models\Payroll;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class PayrollController extends ApiController
{
    public function index(Request $request): JsonResponse
    {
        $payrolls = Payroll::query()
            ->with('items.employee')
            ->latest('payroll_date')
            ->paginate($this->perPage($request))
            ->through(fn (Payroll $payroll): PayrollResource => new PayrollResource($payroll));

        return ApiResponse::paginated($payrolls);
    }

    public function store(StorePayrollRequest $request): JsonResponse
    {
        $data = $request->validated();

        $payroll = DB::transaction(function () use ($data, $request): Payroll {
            $payroll = Payroll::query()->create([
                'year' => $data['year'],
                'month' => $data['month'],
                'payroll_date' => isset($data['payroll_date']) ? Carbon::parse($data['payroll_date']) : now(),
                'status' => $data['status'] ?? 'draft',
                'created_by' => $request->user()?->id,
            ]);

            $rows = $data['items'] ?? Employee::query()->where('status', 'active')->get()->map(fn (Employee $employee): array => ['employee_id' => $employee->id])->all();
            $gross = 0;
            $deductions = 0;
            $advances = 0;
            foreach ($rows as $row) {
                $employee = isset($row['employee_uuid'])
                    ? Employee::query()->where('uuid', $row['employee_uuid'])->first()
                    : Employee::query()->find($row['employee_id'] ?? null);
                if (! $employee) {
                    continue;
                }
                $base = round((float) $employee->salary, 2);
                $rowAdvances = round((float) ($row['advances'] ?? 0), 2);
                $rowDeductions = round((float) ($row['deductions'] ?? 0), 2);
                $net = round($base - $rowAdvances - $rowDeductions, 2);
                $payroll->items()->create([
                    'employee_id' => $employee->id,
                    'base_salary' => $base,
                    'advances' => $rowAdvances,
                    'deductions' => $rowDeductions,
                    'net_salary' => $net,
                    'notes' => $row['notes'] ?? null,
                ]);
                $gross += $base;
                $advances += $rowAdvances;
                $deductions += $rowDeductions;
            }

            $payroll->forceFill([
                'gross_total' => $gross,
                'advances_total' => $advances,
                'deductions_total' => $deductions,
                'net_total' => $gross - $advances - $deductions,
            ])->save();

            return $payroll->load('items.employee');
        });

        return ApiResponse::created(new PayrollResource($payroll), 'Payroll created.');
    }

    public function show(Payroll $payroll): JsonResponse
    {
        return ApiResponse::success(new PayrollResource($payroll->load('items.employee')));
    }
}
