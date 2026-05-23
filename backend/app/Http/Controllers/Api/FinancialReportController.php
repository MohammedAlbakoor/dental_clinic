<?php

namespace App\Http\Controllers\Api;

use App\Models\BankAccount;
use App\Models\Cashbox;
use App\Models\Doctor;
use App\Models\Invoice;
use App\Models\Payment;
use App\Models\ServiceCatalogItem;
use App\Services\Reports\FinancialLedgerReportService;
use App\Services\Reports\ReportFilter;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use Illuminate\Database\Query\Builder as QueryBuilder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class FinancialReportController extends ApiController
{
    public function __construct(
        private readonly FinancialLedgerReportService $ledger,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function financialSummary(Request $request): JsonResponse
    {
        $todayStart = now()->startOfDay();
        $todayEnd = now()->endOfDay();
        $monthStart = now()->startOfMonth();
        $todayFilter = ReportFilter::fromArray([
            'from' => $todayStart->toDateString(),
            'to' => $todayEnd->toDateString(),
            'branch_id' => $request->filled('branch_id') ? $request->integer('branch_id') : null,
        ], $this->accessScope->branchIds($request->user()), $this->accessScope->doctorIds($request->user()));
        $monthFilter = ReportFilter::fromArray([
            'from' => $monthStart->toDateString(),
            'to' => now()->endOfDay()->toDateString(),
            'branch_id' => $request->filled('branch_id') ? $request->integer('branch_id') : null,
        ], $this->accessScope->branchIds($request->user()), $this->accessScope->doctorIds($request->user()));

        $todayLedger = $this->ledger->financialSummary($todayFilter);
        $monthLedger = $this->ledger->financialSummary($monthFilter);
        $pendingDebts = (float) Invoice::query()
            ->tap(fn ($query) => $this->accessScope->applyInvoice($query, $request->user()))
            ->when($request->filled('branch_id'), fn ($query) => $query->where('branch_id', $request->integer('branch_id')))
            ->whereIn('status', ['unpaid', 'partially_paid'])
            ->sum('remaining_amount');

        return ApiResponse::success([
            'basis' => $todayLedger['basis'],
            'today_income' => round($todayLedger['cash_revenue'], 2),
            'today_expenses' => round($todayLedger['expenses'], 2),
            'net_profit' => round($todayLedger['cash_net_profit'], 2),
            'pending_debts' => round($pendingDebts, 2),
            'cashbox_balance' => round((float) $this->accessScope->applyBranch(Cashbox::query(), $request->user())->sum('current_balance'), 2),
            'bank_balance' => round((float) $this->accessScope->applyBranch(BankAccount::query(), $request->user())->sum('current_balance'), 2),
            'monthly_revenue' => round($monthLedger['cash_revenue'], 2),
            'monthly_accrual_revenue' => round($monthLedger['accrual_revenue'], 2),
            'unallocated_payments' => round($monthLedger['unallocated_payments'], 2),
            'doctor_commissions_due' => $this->doctorCommissionsTotal($request),
            'charts' => [
                'revenue_vs_expenses' => $this->revenueVsExpenses($request),
                'payment_methods' => $this->paymentMethods($request),
                'top_services' => $this->topServices($request),
                'doctor_revenue' => $this->doctorRevenue($request),
            ],
        ]);
    }

    public function profitLoss(Request $request): JsonResponse
    {
        [$from, $to] = $this->range($request);
        $filter = ReportFilter::fromArray([
            'from' => $from->toDateString(),
            'to' => $to->toDateString(),
            'branch_id' => $request->filled('branch_id') ? $request->integer('branch_id') : null,
        ], $this->accessScope->branchIds($request->user()), $this->accessScope->doctorIds($request->user()));
        $ledger = $this->ledger->profitLoss($filter, $request->string('basis', 'cash')->toString());

        return ApiResponse::success([
            'from' => $from->toISOString(),
            'to' => $to->toISOString(),
            ...$ledger,
        ]);
    }

    public function profitability(Request $request): JsonResponse
    {
        [$from, $to] = $this->range($request);
        $limit = min(max($request->integer('limit', 25), 1), 100);

        $serviceRows = $this->serviceProfitabilityRows($request, $from, $to, $limit);
        $doctorRows = $this->doctorProfitabilityRows($request, $from, $to, $limit);
        $labRows = $this->labSupplierProfitabilityRows($request, $from, $to, $limit);
        $overrides = $this->manualPriceOverrideRows($request, $from, $to, $limit);
        $unpaidLabCases = $this->unpaidLabCaseRows($request, $from, $to, $limit);

        return ApiResponse::success([
            'basis' => [
                'sales' => 'accrual_invoice_item_subtotal_excluding_tax',
                'discounts' => 'line_discounts_plus_allocated_invoice_discount',
                'lab_cost' => 'clinical_lab_cases.actual_lab_cost_linked_to_invoice_items_or_lab_supplier',
                'profit' => 'net_sales_minus_actual_lab_cost',
                'scope' => 'branch_and_doctor_scope_applied_to_invoices_and_lab_cases',
            ],
            'from' => $from->toISOString(),
            'to' => $to->toISOString(),
            'service_profitability' => [
                'summary' => $this->profitabilitySummary($serviceRows),
                'rows' => $serviceRows,
            ],
            'doctor_profitability' => [
                'summary' => $this->profitabilitySummary($doctorRows),
                'rows' => $doctorRows,
            ],
            'lab_supplier_profitability' => [
                'summary' => $this->profitabilitySummary($labRows),
                'rows' => $labRows,
            ],
            'services_without_price' => [
                'count' => $this->servicesWithoutPriceQuery()->count(),
                'rows' => $this->servicesWithoutPriceRows($limit),
            ],
            'manual_price_overrides' => [
                'count' => $this->manualPriceOverrideQuery($request, $from, $to)->count(),
                'rows' => $overrides,
            ],
            'unpaid_lab_cases' => [
                'count' => $this->unpaidLabCaseQuery($request, $from, $to)->count(),
                'total_actual_lab_cost' => round((float) $this->unpaidLabCaseQuery($request, $from, $to)
                    ->selectRaw('COALESCE(SUM(COALESCE(clinical_lab_cases.actual_lab_cost, clinical_lab_cases.cost, 0)), 0) as total')
                    ->value('total'), 2),
                'rows' => $unpaidLabCases,
            ],
        ]);
    }

    public function patientBalances(Request $request): JsonResponse
    {
        $rows = Invoice::query()
            ->select('patient_id', DB::raw('sum(remaining_amount) as balance'), DB::raw('count(*) as invoice_count'))
            ->with('patient')
            ->tap(fn ($query) => $this->accessScope->applyInvoice($query, $request->user()))
            ->when($request->filled('branch_id'), fn ($query) => $query->where('branch_id', $request->integer('branch_id')))
            ->whereIn('status', ['unpaid', 'partially_paid'])
            ->groupBy('patient_id')
            ->havingRaw('sum(remaining_amount) > 0')
            ->get()
            ->map(fn (Invoice $invoice): array => [
                'patient_id' => $invoice->patient_id,
                'patient_uuid' => $invoice->patient?->uuid,
                'patient_name' => $invoice->patient?->full_name,
                'balance' => round((float) $invoice->balance, 2),
                'invoice_count' => (int) $invoice->invoice_count,
            ])
            ->values();

        return ApiResponse::success($rows);
    }

    public function doctorCommissions(Request $request): JsonResponse
    {
        [$from, $to] = $this->range($request);
        $rate = (float) config('accounting.doctor_commission_rate', 0.30);

        $rows = Invoice::query()
            ->select('doctor_id', DB::raw('sum(paid_amount) as revenue'))
            ->whereNotNull('doctor_id')
            ->tap(fn ($query) => $this->accessScope->applyInvoice($query, $request->user()))
            ->when($request->filled('branch_id'), fn ($query) => $query->where('branch_id', $request->integer('branch_id')))
            ->whereBetween('invoice_date', [$from, $to])
            ->groupBy('doctor_id')
            ->get();

        $doctorNames = Doctor::query()
            ->whereIn('id', $rows->pluck('doctor_id')->filter()->all())
            ->pluck('name', 'id');

        $rows = $rows
            ->map(fn (Invoice $invoice): array => [
                'doctor_id' => $invoice->doctor_id,
                'doctor_name' => $doctorNames->get($invoice->doctor_id),
                'revenue' => round((float) $invoice->revenue, 2),
                'commission_rate' => $rate,
                'commission_due' => round((float) $invoice->revenue * $rate, 2),
            ])
            ->values();

        return ApiResponse::success($rows, meta: ['commission_rate' => $rate]);
    }

    public function supplierBalances(Request $request): JsonResponse
    {
        return ApiResponse::success([
            'basis' => 'accounts_payable_balance_by_supplier',
            'rows' => $this->ledger->supplierBalances($this->reportFilter($request)),
        ]);
    }

    public function purchaseInvoices(Request $request): JsonResponse
    {
        $rows = $this->ledger->purchaseInvoices($this->reportFilter($request));

        return ApiResponse::success([
            'basis' => 'accrual_basis_purchase_invoices',
            'total' => round(collect($rows)->sum('total'), 2),
            'paid_amount' => round(collect($rows)->sum('paid_amount'), 2),
            'remaining_amount' => round(collect($rows)->sum('remaining_amount'), 2),
            'rows' => $rows,
        ]);
    }

    public function supplierPayments(Request $request): JsonResponse
    {
        $rows = $this->ledger->supplierPayments($this->reportFilter($request));

        return ApiResponse::success([
            'basis' => 'cash_basis_supplier_payments',
            'total' => round(collect($rows)->sum('amount'), 2),
            'rows' => $rows,
        ]);
    }

    public function accountsPayableAging(Request $request): JsonResponse
    {
        return ApiResponse::success([
            'basis' => 'accrual_basis_open_purchase_invoice_remaining_amounts',
            ...$this->ledger->accountsPayableAging($this->reportFilter($request)),
        ]);
    }

    public function invoicePaymentReconciliation(Request $request): JsonResponse
    {
        return ApiResponse::success([
            'basis' => 'invoice_totals_vs_allocated_payment_ledger',
            ...$this->ledger->invoicePaymentReconciliation($this->reportFilter($request)),
        ]);
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function serviceProfitabilityRows(Request $request, Carbon $from, Carbon $to, int $limit): array
    {
        return $this->invoiceItemProfitabilityBase($request, $from, $to)
            ->selectRaw('invoice_items.service_id')
            ->selectRaw("COALESCE(services.name, invoice_items.description, 'Uncatalogued service') as service_name")
            ->selectRaw("COALESCE(services.code, '') as service_code")
            ->selectRaw('COUNT(invoice_items.id) as item_count')
            ->selectRaw($this->profitabilitySelectSql())
            ->groupBy('invoice_items.service_id', 'services.name', 'services.code', 'invoice_items.description')
            ->orderByRaw('net_profit desc')
            ->limit($limit)
            ->get()
            ->map(fn (object $row): array => [
                'service_id' => $row->service_id === null ? null : (int) $row->service_id,
                'service_code' => $row->service_code,
                'service_name' => $row->service_name,
                'item_count' => (int) $row->item_count,
                ...$this->profitabilityMoneyColumns($row),
            ])
            ->values()
            ->all();
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function doctorProfitabilityRows(Request $request, Carbon $from, Carbon $to, int $limit): array
    {
        return $this->invoiceItemProfitabilityBase($request, $from, $to)
            ->leftJoin('doctors', 'doctors.id', '=', 'invoices.doctor_id')
            ->selectRaw('invoices.doctor_id')
            ->selectRaw("COALESCE(doctors.name, 'Unassigned doctor') as doctor_name")
            ->selectRaw('COUNT(invoice_items.id) as item_count')
            ->selectRaw($this->profitabilitySelectSql())
            ->groupBy('invoices.doctor_id', 'doctors.name')
            ->orderByRaw('net_profit desc')
            ->limit($limit)
            ->get()
            ->map(fn (object $row): array => [
                'doctor_id' => $row->doctor_id === null ? null : (int) $row->doctor_id,
                'doctor_name' => $row->doctor_name,
                'item_count' => (int) $row->item_count,
                ...$this->profitabilityMoneyColumns($row),
            ])
            ->values()
            ->all();
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function labSupplierProfitabilityRows(Request $request, Carbon $from, Carbon $to, int $limit): array
    {
        $billing = $this->labCaseBillingSubquery($request);

        return $this->labCaseBaseQuery($request, $from, $to)
            ->leftJoin('suppliers', 'suppliers.id', '=', 'clinical_lab_cases.lab_supplier_id')
            ->leftJoinSub($billing, 'lab_billing', 'lab_billing.clinical_lab_case_id', '=', 'clinical_lab_cases.id')
            ->selectRaw('clinical_lab_cases.lab_supplier_id as supplier_id')
            ->selectRaw("COALESCE(suppliers.name, clinical_lab_cases.lab_name, 'Unassigned lab') as supplier_name")
            ->selectRaw('COUNT(DISTINCT clinical_lab_cases.id) as lab_case_count')
            ->selectRaw('COALESCE(SUM(lab_billing.gross_sales), 0) as gross_sales')
            ->selectRaw('COALESCE(SUM(lab_billing.discounts), 0) as discounts')
            ->selectRaw('COALESCE(SUM(lab_billing.net_sales), 0) as net_sales')
            ->selectRaw('COALESCE(SUM(COALESCE(clinical_lab_cases.actual_lab_cost, clinical_lab_cases.cost, 0)), 0) as lab_cost')
            ->selectRaw('(COALESCE(SUM(lab_billing.net_sales), 0) - COALESCE(SUM(COALESCE(clinical_lab_cases.actual_lab_cost, clinical_lab_cases.cost, 0)), 0)) as net_profit')
            ->groupBy('clinical_lab_cases.lab_supplier_id', 'suppliers.name', 'clinical_lab_cases.lab_name')
            ->orderByRaw('net_profit desc')
            ->limit($limit)
            ->get()
            ->map(fn (object $row): array => [
                'supplier_id' => $row->supplier_id === null ? null : (int) $row->supplier_id,
                'supplier_name' => $row->supplier_name,
                'lab_case_count' => (int) $row->lab_case_count,
                ...$this->profitabilityMoneyColumns($row),
            ])
            ->values()
            ->all();
    }

    private function invoiceItemProfitabilityBase(Request $request, Carbon $from, Carbon $to): QueryBuilder
    {
        return $this->applyInvoiceReportScope(
            DB::table('invoice_items')
                ->join('invoices', 'invoice_items.invoice_id', '=', 'invoices.id')
                ->leftJoin('services', 'services.id', '=', 'invoice_items.service_id')
                ->leftJoin('clinical_lab_cases', 'clinical_lab_cases.id', '=', 'invoice_items.clinical_lab_case_id')
                ->whereNull('invoices.deleted_at')
                ->whereNotIn('invoices.status', ['cancelled', 'voided'])
                ->whereBetween('invoices.invoice_date', [$from, $to]),
            $request,
        );
    }

    private function labCaseBillingSubquery(Request $request): QueryBuilder
    {
        return $this->applyInvoiceReportScope(
            DB::table('invoice_items')
                ->join('invoices', 'invoice_items.invoice_id', '=', 'invoices.id')
                ->whereNotNull('invoice_items.clinical_lab_case_id')
                ->whereNull('invoices.deleted_at')
                ->whereNotIn('invoices.status', ['cancelled', 'voided'])
                ->selectRaw('invoice_items.clinical_lab_case_id')
                ->selectRaw('SUM('.$this->lineSubtotalSql().') as gross_sales')
                ->selectRaw('SUM('.$this->discountSql().') as discounts')
                ->selectRaw('SUM('.$this->netSalesSql().') as net_sales')
                ->groupBy('invoice_items.clinical_lab_case_id'),
            $request,
        );
    }

    private function labCaseBaseQuery(Request $request, Carbon $from, Carbon $to): QueryBuilder
    {
        return $this->applyLabCaseReportScope(
            DB::table('clinical_lab_cases')
                ->leftJoin('visits', 'visits.id', '=', 'clinical_lab_cases.visit_id')
                ->leftJoin('patients', 'patients.id', '=', 'clinical_lab_cases.patient_id')
                ->whereNull('clinical_lab_cases.deleted_at')
                ->whereNotIn('clinical_lab_cases.status', ['cancelled'])
                ->whereRaw(
                    'COALESCE(clinical_lab_cases.received_at, clinical_lab_cases.fitted_at, clinical_lab_cases.sent_at, clinical_lab_cases.created_at) between ? and ?',
                    [$from, $to],
                ),
            $request,
        );
    }

    private function manualPriceOverrideQuery(Request $request, Carbon $from, Carbon $to): QueryBuilder
    {
        return $this->applyInvoiceReportScope(
            DB::table('invoice_items')
                ->join('invoices', 'invoice_items.invoice_id', '=', 'invoices.id')
                ->leftJoin('services', 'services.id', '=', 'invoice_items.service_id')
                ->leftJoin('patients', 'patients.id', '=', 'invoices.patient_id')
                ->whereNull('invoices.deleted_at')
                ->whereNotIn('invoices.status', ['cancelled', 'voided'])
                ->whereBetween('invoices.invoice_date', [$from, $to])
                ->whereNotNull('invoice_items.catalog_unit_price')
                ->whereRaw('ROUND(invoice_items.unit_price * 100) <> ROUND(invoice_items.catalog_unit_price * 100)'),
            $request,
        );
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function manualPriceOverrideRows(Request $request, Carbon $from, Carbon $to, int $limit): array
    {
        return $this->manualPriceOverrideQuery($request, $from, $to)
            ->select([
                'invoice_items.id',
                'invoice_items.uuid',
                'invoice_items.description',
                'invoice_items.unit_price',
                'invoice_items.catalog_unit_price',
                'invoice_items.price_override_reason',
                'invoices.uuid as invoice_uuid',
                'invoices.invoice_number',
                'invoices.invoice_date',
                'patients.full_name as patient_name',
                'services.name as service_name',
            ])
            ->orderByDesc('invoices.invoice_date')
            ->limit($limit)
            ->get()
            ->map(fn (object $row): array => [
                'invoice_item_id' => (int) $row->id,
                'invoice_item_uuid' => $row->uuid,
                'invoice_uuid' => $row->invoice_uuid,
                'invoice_number' => $row->invoice_number,
                'invoice_date' => Carbon::parse($row->invoice_date)->toDateString(),
                'patient_name' => $row->patient_name,
                'service_name' => $row->service_name ?? $row->description,
                'description' => $row->description,
                'catalog_unit_price' => round((float) $row->catalog_unit_price, 2),
                'unit_price' => round((float) $row->unit_price, 2),
                'difference' => round((float) $row->unit_price - (float) $row->catalog_unit_price, 2),
                'reason' => $row->price_override_reason,
            ])
            ->values()
            ->all();
    }

    private function unpaidLabCaseQuery(Request $request, Carbon $from, Carbon $to): QueryBuilder
    {
        return $this->labCaseBaseQuery($request, $from, $to)
            ->leftJoin('purchases', 'purchases.id', '=', 'clinical_lab_cases.lab_purchase_id')
            ->whereRaw('COALESCE(clinical_lab_cases.actual_lab_cost, clinical_lab_cases.cost, 0) > 0')
            ->where(function (QueryBuilder $query): void {
                $query->whereNull('clinical_lab_cases.lab_purchase_id')
                    ->orWhereNull('purchases.id')
                    ->orWhere('purchases.remaining_amount', '>', 0)
                    ->orWhereNotIn('purchases.status', ['paid']);
            });
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function unpaidLabCaseRows(Request $request, Carbon $from, Carbon $to, int $limit): array
    {
        return $this->unpaidLabCaseQuery($request, $from, $to)
            ->leftJoin('suppliers', 'suppliers.id', '=', 'clinical_lab_cases.lab_supplier_id')
            ->leftJoin('services', 'services.id', '=', 'clinical_lab_cases.service_id')
            ->select([
                'clinical_lab_cases.id',
                'clinical_lab_cases.uuid',
                'clinical_lab_cases.status',
                'clinical_lab_cases.sent_at',
                'clinical_lab_cases.due_at',
                'clinical_lab_cases.actual_lab_cost',
                'clinical_lab_cases.cost',
                'clinical_lab_cases.lab_purchase_id',
                'suppliers.name as supplier_name',
                'services.name as service_name',
                'purchases.purchase_number',
                'purchases.remaining_amount',
            ])
            ->orderByDesc('clinical_lab_cases.created_at')
            ->limit($limit)
            ->get()
            ->map(fn (object $row): array => [
                'lab_case_id' => (int) $row->id,
                'lab_case_uuid' => $row->uuid,
                'supplier_name' => $row->supplier_name,
                'service_name' => $row->service_name,
                'status' => $row->status,
                'sent_at' => $row->sent_at ? Carbon::parse($row->sent_at)->toDateString() : null,
                'due_at' => $row->due_at ? Carbon::parse($row->due_at)->toDateString() : null,
                'actual_lab_cost' => round((float) ($row->actual_lab_cost ?? $row->cost ?? 0), 2),
                'purchase_number' => $row->purchase_number,
                'purchase_remaining_amount' => $row->remaining_amount === null ? null : round((float) $row->remaining_amount, 2),
            ])
            ->values()
            ->all();
    }

    private function servicesWithoutPriceQuery(): \Illuminate\Database\Eloquent\Builder
    {
        return ServiceCatalogItem::query()
            ->where('is_active', true)
            ->where(fn ($query) => $query
                ->whereNull('default_unit_price')
                ->orWhere('default_unit_price', '<=', 0));
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function servicesWithoutPriceRows(int $limit): array
    {
        return $this->servicesWithoutPriceQuery()
            ->select(['id', 'uuid', 'code', 'name', 'category', 'default_unit_price', 'currency'])
            ->orderBy('name')
            ->limit($limit)
            ->get()
            ->map(fn (ServiceCatalogItem $service): array => [
                'service_id' => $service->id,
                'service_uuid' => $service->uuid,
                'code' => $service->code,
                'name' => $service->name,
                'category' => $service->category,
                'default_unit_price' => round((float) $service->default_unit_price, 2),
                'currency' => $service->currency,
            ])
            ->values()
            ->all();
    }

    private function applyInvoiceReportScope(QueryBuilder $query, Request $request): QueryBuilder
    {
        $branchIds = $this->accessScope->branchIds($request->user());
        if ($branchIds !== null) {
            $branchIds === []
                ? $query->whereRaw('1 = 0')
                : $query->whereIn('invoices.branch_id', $branchIds);
        }

        $doctorIds = $this->accessScope->doctorIds($request->user());
        if ($doctorIds !== null) {
            $doctorIds === []
                ? $query->whereRaw('1 = 0')
                : $query->whereIn('invoices.doctor_id', $doctorIds);
        }

        return $query
            ->when($request->filled('branch_id'), fn (QueryBuilder $query) => $query->where('invoices.branch_id', $request->integer('branch_id')))
            ->when($request->filled('doctor_id'), fn (QueryBuilder $query) => $query->where('invoices.doctor_id', $request->integer('doctor_id')))
            ->when($request->filled('patient_id'), fn (QueryBuilder $query) => $query->where('invoices.patient_id', $request->integer('patient_id')));
    }

    private function applyLabCaseReportScope(QueryBuilder $query, Request $request): QueryBuilder
    {
        $branchColumn = DB::raw('COALESCE(visits.branch_id, patients.branch_id)');
        $doctorColumn = DB::raw('COALESCE(clinical_lab_cases.doctor_id, visits.doctor_id)');

        $branchIds = $this->accessScope->branchIds($request->user());
        if ($branchIds !== null) {
            $branchIds === []
                ? $query->whereRaw('1 = 0')
                : $query->whereIn($branchColumn, $branchIds);
        }

        $doctorIds = $this->accessScope->doctorIds($request->user());
        if ($doctorIds !== null) {
            $doctorIds === []
                ? $query->whereRaw('1 = 0')
                : $query->whereIn($doctorColumn, $doctorIds);
        }

        return $query
            ->when($request->filled('branch_id'), fn (QueryBuilder $query) => $query->where($branchColumn, $request->integer('branch_id')))
            ->when($request->filled('doctor_id'), fn (QueryBuilder $query) => $query->where($doctorColumn, $request->integer('doctor_id')))
            ->when($request->filled('patient_id'), fn (QueryBuilder $query) => $query->where('clinical_lab_cases.patient_id', $request->integer('patient_id')));
    }

    private function profitabilitySelectSql(): string
    {
        return implode(', ', [
            'COALESCE(SUM('.$this->lineSubtotalSql().'), 0) as gross_sales',
            'COALESCE(SUM('.$this->discountSql().'), 0) as discounts',
            'COALESCE(SUM('.$this->netSalesSql().'), 0) as net_sales',
            'COALESCE(SUM(COALESCE(clinical_lab_cases.actual_lab_cost, clinical_lab_cases.cost, 0)), 0) as lab_cost',
            '(COALESCE(SUM('.$this->netSalesSql().'), 0) - COALESCE(SUM(COALESCE(clinical_lab_cases.actual_lab_cost, clinical_lab_cases.cost, 0)), 0)) as net_profit',
        ]);
    }

    private function lineSubtotalSql(): string
    {
        return '(invoice_items.quantity * invoice_items.unit_price)';
    }

    private function allocatedInvoiceDiscountSql(): string
    {
        return '(CASE WHEN invoices.subtotal > 0 THEN invoices.discount_value * ('.$this->lineSubtotalSql().' / invoices.subtotal) ELSE 0 END)';
    }

    private function discountSql(): string
    {
        return '(COALESCE(invoice_items.discount_value, 0) + '.$this->allocatedInvoiceDiscountSql().')';
    }

    private function netSalesSql(): string
    {
        return '('.$this->lineSubtotalSql().' - '.$this->discountSql().')';
    }

    /**
     * @param  array<int, array<string, mixed>>  $rows
     * @return array<string, float>
     */
    private function profitabilitySummary(array $rows): array
    {
        return [
            'gross_sales' => round((float) collect($rows)->sum('gross_sales'), 2),
            'discounts' => round((float) collect($rows)->sum('discounts'), 2),
            'net_sales' => round((float) collect($rows)->sum('net_sales'), 2),
            'lab_cost' => round((float) collect($rows)->sum('lab_cost'), 2),
            'net_profit' => round((float) collect($rows)->sum('net_profit'), 2),
        ];
    }

    /**
     * @return array<string, float>
     */
    private function profitabilityMoneyColumns(object $row): array
    {
        return [
            'gross_sales' => round((float) $row->gross_sales, 2),
            'discounts' => round((float) $row->discounts, 2),
            'net_sales' => round((float) $row->net_sales, 2),
            'lab_cost' => round((float) $row->lab_cost, 2),
            'net_profit' => round((float) $row->net_profit, 2),
        ];
    }

    private function doctorCommissionsTotal(Request $request): float
    {
        $rate = (float) config('accounting.doctor_commission_rate', 0.30);

        return round((float) Invoice::query()
            ->whereNotNull('doctor_id')
            ->tap(fn ($query) => $this->accessScope->applyInvoice($query, $request->user()))
            ->when($request->filled('branch_id'), fn ($query) => $query->where('branch_id', $request->integer('branch_id')))
            ->sum('paid_amount') * $rate, 2);
    }

    private function revenueVsExpenses(Request $request): array
    {
        $start = now()->subDays(5)->startOfDay();

        return collect(range(0, 5))->map(function (int $offset) use ($request, $start): array {
            $day = $start->copy()->addDays($offset);
            $next = $day->copy()->endOfDay();

            return [
                'date' => $day->toDateString(),
                'revenue' => $this->ledger->financialSummary(ReportFilter::fromArray([
                    'from' => $day->toDateString(),
                    'to' => $next->toDateString(),
                    'branch_id' => $request->filled('branch_id') ? $request->integer('branch_id') : null,
                ], $this->accessScope->branchIds($request->user()), $this->accessScope->doctorIds($request->user())))['cash_revenue'],
                'expenses' => $this->ledger->financialSummary(ReportFilter::fromArray([
                    'from' => $day->toDateString(),
                    'to' => $next->toDateString(),
                    'branch_id' => $request->filled('branch_id') ? $request->integer('branch_id') : null,
                ], $this->accessScope->branchIds($request->user()), $this->accessScope->doctorIds($request->user())))['expenses'],
            ];
        })->all();
    }

    private function paymentMethods(Request $request): array
    {
        return Payment::query()
            ->select('payment_method', DB::raw('sum(amount) as total'))
            ->tap(fn ($query) => $this->accessScope->applyPayment($query, $request->user()))
            ->whereNotNull('invoice_id')
            ->whereHas('invoice', fn ($query) => $query->whereNotIn('status', ['cancelled', 'voided']))
            ->when($request->filled('branch_id'), fn ($query) => $query->where('branch_id', $request->integer('branch_id')))
            ->groupBy('payment_method')
            ->get()
            ->map(fn (Payment $payment): array => [
                'method' => $payment->payment_method,
                'total' => round((float) $payment->total, 2),
            ])
            ->values()
            ->all();
    }

    private function topServices(Request $request): array
    {
        return DB::table('invoice_items')
            ->join('invoices', 'invoice_items.invoice_id', '=', 'invoices.id')
            ->select('invoice_items.description', DB::raw('sum(invoice_items.total) as total'))
            ->when($this->accessScope->branchIds($request->user()) !== null, fn ($query) => $query->whereIn('invoices.branch_id', $this->accessScope->branchIds($request->user()) ?? []))
            ->when($this->accessScope->doctorIds($request->user()) !== null, fn ($query) => $query->whereIn('invoices.doctor_id', $this->accessScope->doctorIds($request->user()) ?? []))
            ->when($request->filled('branch_id'), fn ($query) => $query->where('invoices.branch_id', $request->integer('branch_id')))
            ->groupBy('invoice_items.description')
            ->orderByRaw('sum(invoice_items.total) desc')
            ->limit(5)
            ->get()
            ->map(fn (object $row): array => [
                'description' => $row->description,
                'total' => round((float) $row->total, 2),
            ])
            ->all();
    }

    private function doctorRevenue(Request $request): array
    {
        return Invoice::query()
            ->select('doctor_id', DB::raw('sum(paid_amount) as total'))
            ->whereNotNull('doctor_id')
            ->tap(fn ($query) => $this->accessScope->applyInvoice($query, $request->user()))
            ->when($request->filled('branch_id'), fn ($query) => $query->where('branch_id', $request->integer('branch_id')))
            ->groupBy('doctor_id')
            ->get()
            ->map(fn (Invoice $invoice): array => [
                'doctor_id' => $invoice->doctor_id,
                'total' => round((float) $invoice->total, 2),
            ])
            ->values()
            ->all();
    }

    private function range(Request $request): array
    {
        $from = $request->filled('from')
            ? Carbon::parse($request->string('from')->toString())->startOfDay()
            : now()->startOfMonth();
        $to = $request->filled('to')
            ? Carbon::parse($request->string('to')->toString())->endOfDay()
            : now()->endOfDay();

        return [$from, $to];
    }

    private function reportFilter(Request $request): ReportFilter
    {
        return ReportFilter::fromArray([
            'from' => $request->filled('from') ? $request->string('from')->toString() : null,
            'to' => $request->filled('to') ? $request->string('to')->toString() : null,
            'branch_id' => $request->filled('branch_id') ? $request->integer('branch_id') : null,
            'doctor_id' => $request->filled('doctor_id') ? $request->integer('doctor_id') : null,
            'patient_id' => $request->filled('patient_id') ? $request->integer('patient_id') : null,
            'group_by' => $request->filled('group_by') ? $request->string('group_by')->toString() : 'day',
        ], $this->accessScope->branchIds($request->user()), $this->accessScope->doctorIds($request->user()));
    }
}
