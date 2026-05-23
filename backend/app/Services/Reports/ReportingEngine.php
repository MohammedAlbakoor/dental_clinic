<?php

namespace App\Services\Reports;

use App\Models\Appointment;
use App\Models\Asset;
use App\Models\AssetMaintenance;
use App\Models\DentalChartItem;
use App\Models\Doctor;
use App\Models\DoctorCommission;
use App\Models\Employee;
use App\Models\EmployeeAttendance;
use App\Models\Expense;
use App\Models\InventoryItem;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\PayrollItem;
use App\Models\Payroll;
use App\Models\Purchase;
use App\Models\Supplier;
use App\Models\Visit;
use Carbon\CarbonPeriod;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

final class ReportingEngine
{
    public const REPORTS = [
        'enterprise',
        'dashboard',
        'medical',
        'appointments',
        'financial',
        'inventory',
        'hr',
        'assets',
        'doctor_analytics',
        'branch_analytics',
        'revenue_analytics',
        'accounting_analytics',
        'inventory_analytics',
        'appointment_analytics',
        'supplier_balances',
        'purchase_invoices',
        'supplier_payments',
        'accounts_payable_aging',
        'invoice_payment_reconciliation',
    ];

    public function __construct(private readonly FinancialLedgerReportService $ledger) {}

    /**
     * @return array<string, mixed>
     */
    public function run(string $report, ReportFilter $filter): array
    {
        return match ($report) {
            'enterprise', 'dashboard' => $this->enterprise($filter),
            'medical' => $this->medical($filter),
            'appointments', 'appointment_analytics' => $this->appointmentAnalytics($filter),
            'financial', 'revenue_analytics' => $this->revenueAnalytics($filter),
            'accounting_analytics' => $this->accountingAnalytics($filter),
            'inventory', 'inventory_analytics' => $this->inventoryAnalytics($filter),
            'hr', 'doctor_analytics' => $this->doctorAnalytics($filter),
            'assets' => $this->assets($filter),
            'branch_analytics' => $this->branchAnalytics($filter),
            'supplier_balances' => $this->supplierBalances($filter),
            'purchase_invoices' => $this->purchaseInvoices($filter),
            'supplier_payments' => $this->supplierPayments($filter),
            'accounts_payable_aging' => $this->accountsPayableAging($filter),
            'invoice_payment_reconciliation' => $this->invoicePaymentReconciliation($filter),
            default => $this->enterprise($filter),
        };
    }

    public function enterprise(ReportFilter $filter): array
    {
        $ledger = $this->ledger->financialSummary($filter);
        $revenue = $ledger['cash_revenue'];
        $expenses = $this->sumMoney($filter->apply(Expense::query(), 'expense_date', ['branch_id']), 'amount');
        $labCosts = $ledger['lab_costs'];
        $appointments = $filter->apply(Appointment::query(), 'start_at', ['branch_id', 'doctor_id', 'patient_id']);
        $visits = $filter->apply(Visit::query(), 'visit_date', ['branch_id', 'doctor_id', 'patient_id']);
        $invoices = $filter->apply(Invoice::query(), 'invoice_date', ['branch_id', 'doctor_id', 'patient_id']);
        $openInvoices = $filter->applyDimensions(
            Invoice::query()->whereIn('status', ['unpaid', 'partially_paid', 'overdue']),
            ['branch_id', 'doctor_id', 'patient_id'],
        );

        return [
            'from' => $filter->from->toISOString(),
            'to' => $filter->to->toISOString(),
            'filters' => $filter->toArray(),
            'summary' => [
                'patients' => $this->patientQuery($filter)->count(),
                'appointments' => (clone $appointments)->count(),
                'visits' => (clone $visits)->count(),
                'revenue' => $revenue,
                'revenue_basis' => 'cash_basis_allocated_invoice_payments',
                'accrual_revenue' => $ledger['accrual_revenue'],
                'unallocated_payments' => $ledger['unallocated_payments'],
                'expenses' => $expenses,
                'lab_costs' => $labCosts,
                'net_profit' => round($revenue - $expenses - $labCosts, 2),
                'collection_rate' => $this->percent(
                    $this->sumMoney((clone $invoices), 'paid_amount'),
                    $this->sumMoney((clone $invoices), 'total'),
                ),
                'low_stock_items' => $this->inventoryItemsQuery($filter)->whereColumn('quantity_on_hand', '<=', 'minimum_quantity')->count(),
                'outstanding_balance' => $this->sumMoney($openInvoices, 'remaining_amount'),
            ],
            'kpis' => [
                $this->kpi('Revenue', $revenue, 'money', 'success'),
                $this->kpi('Net profit', round($revenue - $expenses - $labCosts, 2), 'money', $revenue >= ($expenses + $labCosts) ? 'success' : 'warning'),
                $this->kpi('Appointments', (clone $appointments)->count(), 'count', 'info'),
                $this->kpi('Collection rate', $this->percent($this->sumMoney((clone $invoices), 'paid_amount'), $this->sumMoney((clone $invoices), 'total')), 'percent', 'info'),
            ],
            'charts' => [
                'revenue_trend' => $this->moneySeriesFromAppliedQuery($this->ledger->allocatedPaymentQuery($filter), 'payment_date', 'amount', $filter),
                'appointments_by_status' => $this->countsBy((clone $appointments), 'status'),
                'revenue_by_branch' => $this->moneyBy((clone $invoices), 'branch_id', 'total'),
                'top_doctors_by_revenue' => $this->moneyBy((clone $invoices), 'doctor_id', 'total'),
            ],
            'sections' => [
                ['key' => 'doctor_analytics', 'endpoint' => '/api/reports/doctor-analytics'],
                ['key' => 'branch_analytics', 'endpoint' => '/api/reports/branch-analytics'],
                ['key' => 'revenue_analytics', 'endpoint' => '/api/reports/revenue-analytics'],
                ['key' => 'accounting_analytics', 'endpoint' => '/api/reports/accounting-analytics'],
                ['key' => 'inventory_analytics', 'endpoint' => '/api/reports/inventory-analytics'],
                ['key' => 'appointment_analytics', 'endpoint' => '/api/reports/appointment-analytics'],
            ],
        ];
    }

    public function medical(ReportFilter $filter): array
    {
        $visits = $filter->apply(Visit::query(), 'visit_date', ['branch_id', 'doctor_id', 'patient_id']);
        $patients = $this->patientQuery($filter);
        $newPatients = (clone $patients)->whereBetween('created_at', [$filter->from, $filter->to]);
        $dentalFindings = $this->dentalChartItemsQuery($filter);

        return [
            'patient_count' => (clone $patients)->count(),
            'new_patients' => $newPatients->count(),
            'visits_count' => (clone $visits)->count(),
            'completed_visits' => (clone $visits)->where('status', 'completed')->count(),
            'visits_by_status' => $this->countsBy((clone $visits), 'status'),
            'dental_findings' => $this->countsBy((clone $dentalFindings), 'condition_code'),
            'charts' => [
                'visits_by_status' => $this->countsBy((clone $visits), 'status'),
                'dental_findings' => $this->countsBy((clone $dentalFindings), 'condition_code'),
            ],
        ];
    }

    public function appointmentAnalytics(ReportFilter $filter): array
    {
        $appointments = $filter->apply(Appointment::query(), 'start_at', ['branch_id', 'doctor_id', 'patient_id']);
        $total = (clone $appointments)->count();
        $completed = (clone $appointments)->where('status', 'completed')->count();
        $cancelled = (clone $appointments)->whereIn('status', ['cancelled', 'no_show'])->count();

        return [
            'appointment_count' => $total,
            'emergency_count' => (clone $appointments)->where('is_emergency', true)->count(),
            'waiting_list_count' => (clone $appointments)->where('is_waiting_list', true)->count(),
            'completion_rate' => $this->percent($completed, $total),
            'cancellation_rate' => $this->percent($cancelled, $total),
            'by_status' => $this->countsBy((clone $appointments), 'status'),
            'by_confirmation_status' => $this->countsBy((clone $appointments), 'confirmation_status'),
            'charts' => [
                'appointments_trend' => $this->countSeries(Appointment::query(), 'start_at', $filter, ['branch_id', 'doctor_id', 'patient_id']),
                'by_status' => $this->countsBy((clone $appointments), 'status'),
                'by_doctor' => $this->countsBy((clone $appointments), 'doctor_id'),
            ],
        ];
    }

    public function revenueAnalytics(ReportFilter $filter): array
    {
        $payments = $this->ledger->allocatedPaymentQuery($filter);
        $invoices = $filter->apply(Invoice::query(), 'invoice_date', ['branch_id', 'doctor_id', 'patient_id']);
        $revenue = $this->sumMoney((clone $payments), 'amount');
        $invoiceTotal = $this->sumMoney((clone $invoices), 'total');
        $paid = $this->sumMoney((clone $invoices), 'paid_amount');

        return [
            'basis' => [
                'revenue' => 'cash_basis_allocated_invoice_payments',
                'invoice_total' => 'accrual_basis_posted_invoices',
                'unallocated_payments' => 'excluded_from_final_revenue',
            ],
            'revenue' => $revenue,
            'invoice_total' => $invoiceTotal,
            'unallocated_payments' => $this->ledger->sumMoney($this->ledger->unallocatedPaymentQuery($filter), 'amount'),
            'average_invoice' => round($invoiceTotal / max((clone $invoices)->count(), 1), 2),
            'collection_rate' => $this->percent($paid, $invoiceTotal),
            'outstanding_balance' => $this->sumMoney($filter->applyDimensions(
                Invoice::query()->whereIn('status', ['unpaid', 'partially_paid', 'overdue']),
                ['branch_id', 'doctor_id', 'patient_id'],
            ), 'remaining_amount'),
            'charts' => [
                'revenue_trend' => $this->moneySeriesFromAppliedQuery($this->ledger->allocatedPaymentQuery($filter), 'payment_date', 'amount', $filter),
                'invoice_status' => $this->countsBy((clone $invoices), 'status'),
                'revenue_by_doctor' => $this->moneyBy((clone $invoices), 'doctor_id', 'total'),
                'revenue_by_branch' => $this->moneyBy((clone $invoices), 'branch_id', 'total'),
            ],
        ];
    }

    public function accountingAnalytics(ReportFilter $filter): array
    {
        $ledger = $this->ledger->financialSummary($filter);
        $revenue = $ledger['cash_revenue'];
        $expenses = $ledger['expenses'];
        $labCosts = $ledger['lab_costs'];

        return [
            'basis' => $ledger['basis'],
            'revenue' => $revenue,
            'accrual_revenue' => $ledger['accrual_revenue'],
            'unallocated_payments' => $ledger['unallocated_payments'],
            'expenses' => $expenses,
            'lab_costs' => $labCosts,
            'net_profit' => round($revenue - $expenses - $labCosts, 2),
            'payments_count' => $this->ledger->allocatedPaymentQuery($filter)->count(),
            'expenses_count' => $filter->apply(Expense::query(), 'expense_date', ['branch_id'])->count(),
            'charts' => [
                'payments_by_method' => $this->countsBy($this->ledger->allocatedPaymentQuery($filter), 'payment_method'),
                'expense_trend' => $this->moneySeries(Expense::query(), 'expense_date', 'amount', $filter, ['branch_id']),
                'expense_categories' => $this->countsBy($filter->apply(Expense::query(), 'expense_date', ['branch_id']), 'expense_category_id'),
            ],
        ];
    }

    public function supplierBalances(ReportFilter $filter): array
    {
        $rows = $this->ledger->supplierBalances($filter);

        return [
            'basis' => 'accounts_payable_balance_by_supplier',
            'summary' => [
                'purchase_total' => round(collect($rows)->sum('purchase_total'), 2),
                'payment_total' => round(collect($rows)->sum('payment_total'), 2),
                'calculated_balance' => round(collect($rows)->sum('calculated_balance'), 2),
                'current_balance' => round(collect($rows)->sum('current_balance'), 2),
                'variance' => round(collect($rows)->sum('variance'), 2),
            ],
            'rows' => $rows,
        ];
    }

    public function purchaseInvoices(ReportFilter $filter): array
    {
        $rows = $this->ledger->purchaseInvoices($filter);

        return [
            'basis' => 'accrual_basis_purchase_invoices',
            'summary' => [
                'total' => round(collect($rows)->sum('total'), 2),
                'paid_amount' => round(collect($rows)->sum('paid_amount'), 2),
                'remaining_amount' => round(collect($rows)->sum('remaining_amount'), 2),
            ],
            'rows' => $rows,
        ];
    }

    public function supplierPayments(ReportFilter $filter): array
    {
        $rows = $this->ledger->supplierPayments($filter);

        return [
            'basis' => 'cash_basis_supplier_payments',
            'summary' => ['total' => round(collect($rows)->sum('amount'), 2)],
            'rows' => $rows,
        ];
    }

    public function accountsPayableAging(ReportFilter $filter): array
    {
        return [
            'basis' => 'accrual_basis_open_purchase_invoice_remaining_amounts',
            ...$this->ledger->accountsPayableAging($filter),
        ];
    }

    public function invoicePaymentReconciliation(ReportFilter $filter): array
    {
        return [
            'basis' => 'invoice_totals_vs_allocated_payment_ledger',
            ...$this->ledger->invoicePaymentReconciliation($filter),
        ];
    }

    public function inventoryAnalytics(ReportFilter $filter): array
    {
        $itemQuery = $this->inventoryItemsQuery($filter);
        $purchases = $filter->apply(Purchase::query(), 'purchase_date', ['branch_id']);

        return [
            'items_count' => (clone $itemQuery)->count(),
            'low_stock_count' => (clone $itemQuery)->whereColumn('quantity_on_hand', '<=', 'minimum_quantity')->count(),
            'stock_value' => $this->stockValue((clone $itemQuery)),
            'purchase_total' => $this->sumMoney((clone $purchases), 'total'),
            'supplier_balance' => $this->sumMoney($filter->applyDimensions(Purchase::query(), ['branch_id']), 'remaining_amount'),
            'charts' => [
                'stock_by_category' => $this->stockByCategory((clone $itemQuery)),
                'low_stock_by_branch' => $this->countsBy((clone $itemQuery)->whereColumn('quantity_on_hand', '<=', 'minimum_quantity'), 'branch_id'),
                'purchase_trend' => $this->moneySeries(Purchase::query(), 'purchase_date', 'total', $filter, ['branch_id']),
            ],
        ];
    }

    public function doctorAnalytics(ReportFilter $filter): array
    {
        $doctors = $this->doctorQuery($filter)->get();
        $invoices = $filter->apply(Invoice::query(), 'invoice_date', ['branch_id', 'doctor_id', 'patient_id']);
        $visits = $filter->apply(Visit::query(), 'visit_date', ['branch_id', 'doctor_id', 'patient_id']);
        $commissions = $this->doctorCommissionQuery($filter);

        return [
            'doctors_count' => $doctors->count(),
            'employees_count' => $this->employeeQuery($filter)->count(),
            'payroll_total' => $this->payrollTotal($filter),
            'commission_due' => $this->sumMoney((clone $commissions)->where('status', 'due'), 'commission_amount'),
            'doctor_rows' => $doctors->map(fn (Doctor $doctor): array => [
                'doctor_id' => $doctor->id,
                'name' => $doctor->name,
                'visits' => (clone $visits)->where('doctor_id', $doctor->id)->count(),
                'revenue' => $this->sumMoney((clone $invoices)->where('doctor_id', $doctor->id), 'total'),
                'commission_due' => $this->sumMoney((clone $commissions)->where('doctor_id', $doctor->id)->where('status', 'due'), 'commission_amount'),
            ])->values()->all(),
            'attendance_by_status' => $this->countsBy($this->employeeAttendanceQuery($filter), 'status'),
            'charts' => [
                'revenue_by_doctor' => $this->moneyBy((clone $invoices), 'doctor_id', 'total'),
                'visits_by_doctor' => $this->countsBy((clone $visits), 'doctor_id'),
            ],
        ];
    }

    public function branchAnalytics(ReportFilter $filter): array
    {
        $invoices = $filter->apply(Invoice::query(), 'invoice_date', ['branch_id', 'doctor_id', 'patient_id']);
        $appointments = $filter->apply(Appointment::query(), 'start_at', ['branch_id', 'doctor_id', 'patient_id']);
        $patientsByBranch = $this->countsBy($this->patientQuery($filter), 'branch_id');
        $revenueByBranch = $this->moneyBy((clone $invoices), 'branch_id', 'total');
        $appointmentsByBranch = $this->countsBy((clone $appointments), 'branch_id');

        return [
            'branch_count' => collect([
                ...collect($revenueByBranch)->pluck('label')->all(),
                ...collect($appointmentsByBranch)->pluck('label')->all(),
                ...collect($patientsByBranch)->pluck('label')->all(),
            ])->unique()->count(),
            'charts' => [
                'revenue_by_branch' => $revenueByBranch,
                'appointments_by_branch' => $appointmentsByBranch,
                'patients_by_branch' => $patientsByBranch,
            ],
        ];
    }

    public function assets(ReportFilter $filter): array
    {
        return [
            'assets_count' => Asset::query()->count(),
            'purchase_value' => $this->sumMoney(Asset::query(), 'purchase_price'),
            'maintenance_due_count' => AssetMaintenance::query()
                ->where('status', 'scheduled')
                ->where('scheduled_date', '<=', now()->addDays(30))
                ->count(),
            'maintenance_cost' => $this->sumMoney(AssetMaintenance::query()->whereBetween('scheduled_date', [$filter->from, $filter->to]), 'cost'),
            'by_status' => $this->countsBy(Asset::query(), 'status'),
            'charts' => [
                'by_status' => $this->countsBy(Asset::query(), 'status'),
            ],
        ];
    }

    private function kpi(string $label, float|int $value, string $format, string $tone): array
    {
        return compact('label', 'value', 'format', 'tone');
    }

    private function percent(float|int $value, float|int $total): float
    {
        return $total <= 0 ? 0 : round(($value / $total) * 100, 2);
    }

    private function countsBy(Builder $query, string $column): array
    {
        return $query
            ->select($column, DB::raw('count(*) as count'))
            ->whereNotNull($column)
            ->groupBy($column)
            ->orderBy($column)
            ->get()
            ->map(fn (object $row): array => [
                'label' => (string) $row->{$column},
                'count' => (int) $row->count,
                'value' => (int) $row->count,
            ])
            ->values()
            ->all();
    }

    private function moneyBy(Builder $query, string $column, string $amountColumn): array
    {
        return $query
            ->select($column, DB::raw("SUM({$amountColumn}) as value"))
            ->whereNotNull($column)
            ->groupBy($column)
            ->orderByDesc('value')
            ->limit(12)
            ->get()
            ->map(fn (object $row): array => [
                'label' => (string) $row->{$column},
                'value' => round((float) $row->value, 2),
            ])
            ->values()
            ->all();
    }

    private function stockByCategory(Builder $query): array
    {
        return $query
            ->leftJoin('inventory_categories', 'inventory_categories.id', '=', 'inventory_items.category_id')
            ->selectRaw('COALESCE(inventory_categories.name, ?) as label, SUM(inventory_items.quantity_on_hand) as value', ['Uncategorized'])
            ->groupBy('inventory_items.category_id', 'inventory_categories.name')
            ->orderByDesc('value')
            ->limit(12)
            ->get()
            ->map(fn (object $row): array => [
                'label' => (string) $row->label,
                'value' => round((float) $row->value, 2),
            ])
            ->values()
            ->all();
    }

    private function stockValue(Builder $query): float
    {
        return round((float) $query->sum(DB::raw('quantity_on_hand * purchase_price')), 2);
    }

    private function countSeries(Builder $query, string $dateColumn, ReportFilter $filter, array $columns = []): array
    {
        $rows = $filter->apply($query, $dateColumn, $columns)
            ->selectRaw($this->dateBucketExpression($dateColumn).' as series_date, COUNT(*) as value')
            ->groupBy('series_date')
            ->orderBy('series_date')
            ->get();
        $series = $this->emptySeries($filter);
        foreach ($rows as $row) {
            $key = $this->seriesKey($row->series_date, $filter);
            $series[$key] = ($series[$key] ?? 0) + (int) $row->value;
        }

        return $this->seriesArray($series);
    }

    private function moneySeries(Builder $query, string $dateColumn, string $amountColumn, ReportFilter $filter, array $columns = []): array
    {
        return $this->moneySeriesFromAppliedQuery(
            $filter->apply($query, $dateColumn, $columns),
            $dateColumn,
            $amountColumn,
            $filter,
        );
    }

    private function moneySeriesFromAppliedQuery(Builder $query, string $dateColumn, string $amountColumn, ReportFilter $filter): array
    {
        $rows = $query
            ->selectRaw($this->dateBucketExpression($dateColumn).' as series_date, SUM('.$amountColumn.') as value')
            ->groupBy('series_date')
            ->orderBy('series_date')
            ->get();
        $series = $this->emptySeries($filter);
        foreach ($rows as $row) {
            $key = $this->seriesKey($row->series_date, $filter);
            $series[$key] = round(($series[$key] ?? 0) + (float) $row->value, 2);
        }

        return $this->seriesArray($series);
    }

    private function dateBucketExpression(string $dateColumn): string
    {
        return match (DB::connection()->getDriverName()) {
            'sqlite' => "date({$dateColumn})",
            'pgsql' => "DATE({$dateColumn})",
            default => "DATE({$dateColumn})",
        };
    }

    private function emptySeries(ReportFilter $filter): array
    {
        $series = [];
        $period = CarbonPeriod::create($filter->from, '1 day', $filter->to);
        foreach ($period as $date) {
            $series[$this->seriesKey($date, $filter)] = 0;
        }

        return $series;
    }

    private function seriesKey(mixed $date, ReportFilter $filter): string
    {
        $carbon = $date instanceof \DateTimeInterface ? Carbon::parse($date) : Carbon::parse((string) $date);

        return match ($filter->groupBy) {
            'month' => $carbon->format('Y-m'),
            'week' => $carbon->format('o-\WW'),
            default => $carbon->toDateString(),
        };
    }

    private function seriesArray(array $series): array
    {
        return collect($series)
            ->map(fn (float|int $value, string $label): array => [
                'label' => $label,
                'value' => $value,
            ])
            ->values()
            ->all();
    }

    private function sumMoney(Builder $query, string $column): float
    {
        return round((float) $query->sum($column), 2);
    }

    private function inventoryItemsQuery(ReportFilter $filter): Builder
    {
        return InventoryItem::query()
            ->when($filter->allowedBranchIds !== null, fn (Builder $query) => $query->whereIn('branch_id', $filter->allowedBranchIds))
            ->when($filter->branchId, fn (Builder $query, int $branchId) => $query->where('branch_id', $branchId));
    }

    private function patientQuery(ReportFilter $filter): Builder
    {
        return Patient::query()
            ->when($filter->allowedBranchIds !== null, fn (Builder $query) => $query->whereIn('branch_id', $filter->allowedBranchIds))
            ->when($filter->branchId, fn (Builder $query, int $branchId) => $query->where('branch_id', $branchId))
            ->when($filter->patientId, fn (Builder $query, int $patientId) => $query->whereKey($patientId))
            ->when(
                $filter->allowedDoctorIds !== null && $filter->doctorId !== null && ! in_array($filter->doctorId, $filter->allowedDoctorIds, true),
                fn (Builder $query) => $query->whereRaw('1 = 0'),
            )
            ->when($filter->allowedDoctorIds !== null && $filter->doctorId === null, fn (Builder $query) => $this->wherePatientLinkedToDoctors($query, $filter->allowedDoctorIds))
            ->when($filter->doctorId !== null, fn (Builder $query) => $this->wherePatientLinkedToDoctors($query, [$filter->doctorId]));
    }

    private function dentalChartItemsQuery(ReportFilter $filter): Builder
    {
        return DentalChartItem::query()
            ->when($filter->allowedBranchIds !== null, fn (Builder $query) => $query->whereHas('patient', fn (Builder $patient) => $patient->whereIn('branch_id', $filter->allowedBranchIds)))
            ->when($filter->branchId, fn (Builder $query, int $branchId) => $query->whereHas('patient', fn (Builder $patient) => $patient->where('branch_id', $branchId)))
            ->when($filter->patientId, fn (Builder $query, int $patientId) => $query->where('patient_id', $patientId))
            ->when($filter->allowedDoctorIds !== null, fn (Builder $query) => $filter->allowedDoctorIds === []
                ? $query->whereRaw('1 = 0')
                : $query->whereIn('doctor_id', $filter->allowedDoctorIds))
            ->when($filter->doctorId, fn (Builder $query, int $doctorId) => $query->where('doctor_id', $doctorId));
    }

    /**
     * @param  array<int>  $doctorIds
     */
    private function wherePatientLinkedToDoctors(Builder $query, array $doctorIds): Builder
    {
        if ($doctorIds === []) {
            return $query->whereRaw('1 = 0');
        }

        return $query->where(function (Builder $nested) use ($doctorIds): void {
            $nested->whereHas('appointments', fn (Builder $appointments) => $appointments->whereIn('doctor_id', $doctorIds))
                ->orWhereHas('visits', fn (Builder $visits) => $visits->whereIn('doctor_id', $doctorIds))
                ->orWhereHas('treatmentPlans', fn (Builder $plans) => $plans->whereIn('doctor_id', $doctorIds))
                ->orWhereHas('invoices', fn (Builder $invoices) => $invoices->whereIn('doctor_id', $doctorIds));
        });
    }

    private function doctorQuery(ReportFilter $filter): Builder
    {
        $query = Doctor::query()
            ->when($filter->allowedDoctorIds !== null, fn (Builder $doctor) => $doctor->whereIn('id', $filter->allowedDoctorIds))
            ->when($filter->doctorId, fn (Builder $doctor, int $doctorId) => $doctor->whereKey($doctorId));

        if ($filter->allowedBranchIds !== null || $filter->branchId !== null || $filter->patientId !== null) {
            $doctorIds = collect([
                ...$filter->apply(Invoice::query()->whereNotNull('doctor_id'), 'invoice_date', ['branch_id', 'doctor_id', 'patient_id'])->distinct()->pluck('doctor_id')->all(),
                ...$filter->apply(Visit::query()->whereNotNull('doctor_id'), 'visit_date', ['branch_id', 'doctor_id', 'patient_id'])->distinct()->pluck('doctor_id')->all(),
            ])->unique()->values()->all();

            $query->whereIn('id', $doctorIds);
        }

        return $query;
    }

    private function doctorCommissionQuery(ReportFilter $filter): Builder
    {
        return DoctorCommission::query()
            ->whereBetween('commission_date', [$filter->from, $filter->to])
            ->when($filter->allowedDoctorIds !== null, fn (Builder $query) => $query->whereIn('doctor_id', $filter->allowedDoctorIds))
            ->when($filter->doctorId, fn (Builder $query, int $doctorId) => $query->where('doctor_id', $doctorId))
            ->when(
                $filter->allowedBranchIds !== null || $filter->branchId !== null || $filter->patientId !== null,
                fn (Builder $query) => $query->whereIn('invoice_id', $filter->applyDimensions(Invoice::query()->select('id'), ['branch_id', 'doctor_id', 'patient_id'])),
            );
    }

    private function employeeQuery(ReportFilter $filter): Builder
    {
        return Employee::query()
            ->when($filter->allowedBranchIds !== null, fn (Builder $query) => $query->whereIn('branch_id', $filter->allowedBranchIds))
            ->when($filter->branchId, fn (Builder $query, int $branchId) => $query->where('branch_id', $branchId));
    }

    private function employeeAttendanceQuery(ReportFilter $filter): Builder
    {
        return EmployeeAttendance::query()
            ->whereBetween('attendance_date', [$filter->from, $filter->to])
            ->when($filter->allowedBranchIds !== null, fn (Builder $query) => $query->whereHas('employee', fn (Builder $employee) => $employee->whereIn('branch_id', $filter->allowedBranchIds)))
            ->when($filter->branchId, fn (Builder $query, int $branchId) => $query->whereHas('employee', fn (Builder $employee) => $employee->where('branch_id', $branchId)));
    }

    private function payrollTotal(ReportFilter $filter): float
    {
        if ($filter->allowedBranchIds === null && $filter->branchId === null) {
            return $this->sumMoney(Payroll::query()->whereBetween('payroll_date', [$filter->from, $filter->to]), 'net_total');
        }

        return round((float) PayrollItem::query()
            ->join('payrolls', 'payroll_items.payroll_id', '=', 'payrolls.id')
            ->join('employees', 'payroll_items.employee_id', '=', 'employees.id')
            ->whereBetween('payrolls.payroll_date', [$filter->from, $filter->to])
            ->when($filter->allowedBranchIds !== null, fn ($query) => $query->whereIn('employees.branch_id', $filter->allowedBranchIds))
            ->when($filter->branchId, fn ($query, int $branchId) => $query->where('employees.branch_id', $branchId))
            ->sum('payroll_items.net_salary'), 2);
    }
}
