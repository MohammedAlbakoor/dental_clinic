<?php

namespace App\Services\Reports;

use App\Models\Expense;
use App\Models\ClinicalLabCase;
use App\Models\Invoice;
use App\Models\Payment;
use App\Models\Purchase;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use Illuminate\Database\Eloquent\Builder;

final class FinancialLedgerReportService
{
    private const VOID_STATUSES = ['cancelled', 'voided'];

    public function financialSummary(ReportFilter $filter): array
    {
        $invoiceTotal = $this->sumMoney($this->invoiceQuery($filter), 'total');
        $allocatedPayments = $this->sumMoney($this->allocatedPaymentQuery($filter), 'amount');
        $unallocatedPayments = $this->sumMoney($this->unallocatedPaymentQuery($filter), 'amount');
        $expenses = $this->sumMoney($filter->apply(Expense::query(), 'expense_date', ['branch_id']), 'amount');
        $labCosts = $this->sumMoney($this->labCostQuery($filter), 'actual_lab_cost');
        $receivables = $this->sumMoney(
            $filter->applyDimensions(Invoice::query(), ['branch_id', 'doctor_id', 'patient_id'])
                ->whereNotIn('status', self::VOID_STATUSES)
                ->whereIn('status', ['unpaid', 'partially_paid', 'overdue']),
            'remaining_amount',
        );

        return [
            'basis' => [
                'cash_revenue' => 'cash_basis_allocated_invoice_payments',
                'accrual_revenue' => 'accrual_basis_posted_invoices',
                'receivables' => 'accrual_basis_invoice_remaining_amount',
                'unallocated_payments' => 'liability_or_customer_credit_not_final_revenue',
            ],
            'accrual_revenue' => $invoiceTotal,
            'cash_revenue' => $allocatedPayments,
            'unallocated_payments' => $unallocatedPayments,
            'expenses' => $expenses,
            'lab_costs' => $labCosts,
            'cash_net_profit' => round($allocatedPayments - $expenses - $labCosts, 2),
            'accrual_net_profit' => round($invoiceTotal - $expenses - $labCosts, 2),
            'receivables' => $receivables,
        ];
    }

    public function profitLoss(ReportFilter $filter, string $basis = 'cash'): array
    {
        $basis = $basis === 'accrual' ? 'accrual' : 'cash';
        $summary = $this->financialSummary($filter);
        $revenue = $basis === 'accrual' ? $summary['accrual_revenue'] : $summary['cash_revenue'];

        return [
            'basis' => $basis === 'accrual'
                ? 'accrual_basis_posted_invoices'
                : 'cash_basis_allocated_invoice_payments',
            'revenue' => $revenue,
            'expenses' => $summary['expenses'],
            'lab_costs' => $summary['lab_costs'],
            'gross_profit' => round($revenue - $summary['lab_costs'], 2),
            'net_profit' => round($revenue - $summary['expenses'] - $summary['lab_costs'], 2),
            'unallocated_payments_excluded' => $summary['unallocated_payments'],
        ];
    }

    public function labCostQuery(ReportFilter $filter): Builder
    {
        $query = ClinicalLabCase::query()
            ->whereNotIn('status', ['cancelled'])
            ->where('actual_lab_cost', '>', 0)
            ->whereRaw('COALESCE(received_at, fitted_at, sent_at, created_at) between ? and ?', [$filter->from, $filter->to]);

        if ($filter->allowedBranchIds !== null) {
            $query->whereHas('visit', fn (Builder $visit) => $visit->whereIn('branch_id', $filter->allowedBranchIds));
        }
        if ($filter->branchId !== null) {
            $query->whereHas('visit', fn (Builder $visit) => $visit->where('branch_id', $filter->branchId));
        }

        return $filter->applyDimensions($query, ['doctor_id', 'patient_id']);
    }

    public function supplierBalances(ReportFilter $filter): array
    {
        $branchScoped = $filter->allowedBranchIds !== null || $filter->branchId !== null;

        return Supplier::query()
            ->when($branchScoped, function (Builder $query) use ($filter): void {
                $query->where(function (Builder $nested) use ($filter): void {
                    $nested->whereHas('purchases', fn (Builder $purchases) => $filter
                        ->apply($purchases->whereNotIn('status', self::VOID_STATUSES), 'purchase_date', ['branch_id']))
                        ->orWhereHas('payments', fn (Builder $payments) => $filter
                            ->apply($payments, 'payment_date', ['branch_id']));
                });
            })
            ->withSum([
                'purchases as period_purchase_total' => fn (Builder $query) => $filter
                    ->apply($query->whereNotIn('status', self::VOID_STATUSES), 'purchase_date', ['branch_id']),
            ], 'total')
            ->withSum([
                'payments as period_payment_total' => fn (Builder $query) => $filter
                    ->apply($query, 'payment_date', ['branch_id']),
            ], 'amount')
            ->orderBy('name')
            ->get()
            ->map(function (Supplier $supplier) use ($branchScoped): array {
                $purchaseTotal = $this->money($supplier->period_purchase_total ?? 0);
                $paymentTotal = $this->money($supplier->period_payment_total ?? 0);
                $openingBalance = $branchScoped ? 0.0 : $this->money($supplier->opening_balance);
                $calculatedBalance = $this->money($openingBalance + $purchaseTotal - $paymentTotal);
                $currentBalance = $branchScoped ? $calculatedBalance : $this->money($supplier->current_balance);

                return [
                    'supplier_id' => $supplier->id,
                    'supplier_uuid' => $supplier->uuid,
                    'supplier_name' => $supplier->name,
                    'opening_balance' => $openingBalance,
                    'purchase_total' => $purchaseTotal,
                    'payment_total' => $paymentTotal,
                    'calculated_balance' => $calculatedBalance,
                    'current_balance' => $currentBalance,
                    'variance' => $this->money($currentBalance - $calculatedBalance),
                ];
            })
            ->values()
            ->all();
    }

    public function purchaseInvoices(ReportFilter $filter): array
    {
        return $this->purchaseQuery($filter)
            ->with('supplier')
            ->orderByDesc('purchase_date')
            ->get()
            ->map(fn (Purchase $purchase): array => [
                'purchase_id' => $purchase->id,
                'purchase_uuid' => $purchase->uuid,
                'purchase_number' => $purchase->purchase_number,
                'supplier_invoice_number' => $purchase->supplier_invoice_number,
                'supplier_uuid' => $purchase->supplier?->uuid,
                'supplier_name' => $purchase->supplier?->name,
                'purchase_date' => $purchase->purchase_date?->toDateString(),
                'due_date' => $purchase->due_date?->toDateString(),
                'total' => $this->money($purchase->total),
                'paid_amount' => $this->money($purchase->paid_amount),
                'remaining_amount' => $this->money($purchase->remaining_amount),
                'status' => $purchase->status,
            ])
            ->values()
            ->all();
    }

    public function supplierPayments(ReportFilter $filter): array
    {
        return $this->supplierPaymentQuery($filter)
            ->with(['supplier', 'purchase'])
            ->orderByDesc('payment_date')
            ->get()
            ->map(fn (SupplierPayment $payment): array => [
                'payment_id' => $payment->id,
                'payment_uuid' => $payment->uuid,
                'supplier_uuid' => $payment->supplier?->uuid,
                'supplier_name' => $payment->supplier?->name,
                'purchase_uuid' => $payment->purchase?->uuid,
                'purchase_number' => $payment->purchase?->purchase_number,
                'payment_date' => $payment->payment_date?->toDateString(),
                'payment_method' => $payment->payment_method,
                'reference_number' => $payment->reference_number,
                'amount' => $this->money($payment->amount),
            ])
            ->values()
            ->all();
    }

    public function accountsPayableAging(ReportFilter $filter): array
    {
        $asOf = $filter->to->copy()->endOfDay();
        $buckets = [
            'current' => 0.0,
            '1_30' => 0.0,
            '31_60' => 0.0,
            '61_90' => 0.0,
            '90_plus' => 0.0,
        ];

        $rows = Purchase::query()
            ->with('supplier')
            ->whereNotIn('status', [...self::VOID_STATUSES, 'paid'])
            ->where('remaining_amount', '>', 0)
            ->where('purchase_date', '<=', $asOf)
            ->tap(fn (Builder $query) => $filter->applyDimensions($query, ['branch_id']))
            ->get()
            ->map(function (Purchase $purchase) use (&$buckets, $asOf): array {
                $dueDate = ($purchase->due_date ?? $purchase->purchase_date)->copy()->endOfDay();
                $daysOverdue = max(0, (int) floor($dueDate->diffInDays($asOf, false)));
                $bucket = match (true) {
                    $daysOverdue === 0 => 'current',
                    $daysOverdue <= 30 => '1_30',
                    $daysOverdue <= 60 => '31_60',
                    $daysOverdue <= 90 => '61_90',
                    default => '90_plus',
                };
                $remaining = $this->money($purchase->remaining_amount);
                $buckets[$bucket] = $this->money($buckets[$bucket] + $remaining);

                return [
                    'purchase_uuid' => $purchase->uuid,
                    'purchase_number' => $purchase->purchase_number,
                    'supplier_uuid' => $purchase->supplier?->uuid,
                    'supplier_name' => $purchase->supplier?->name,
                    'due_date' => $dueDate->toDateString(),
                    'days_overdue' => $daysOverdue,
                    'bucket' => $bucket,
                    'remaining_amount' => $remaining,
                ];
            })
            ->values()
            ->all();

        return [
            'as_of' => $asOf->toDateString(),
            'buckets' => array_map(fn (float $value): float => $this->money($value), $buckets),
            'total' => $this->money(array_sum($buckets)),
            'rows' => $rows,
        ];
    }

    public function invoicePaymentReconciliation(ReportFilter $filter): array
    {
        $rows = $this->invoiceQuery($filter)
            ->withSum('payments as payment_total', 'amount')
            ->orderByDesc('invoice_date')
            ->get()
            ->map(function (Invoice $invoice): array {
                $invoiceTotal = $this->money($invoice->total);
                $paymentTotal = $this->money($invoice->payment_total ?? 0);
                $calculatedRemaining = $this->money($invoiceTotal - $paymentTotal);
                $storedRemaining = $this->money($invoice->remaining_amount);
                $expectedStatus = $this->expectedInvoiceStatus($invoiceTotal, $paymentTotal, $invoice->status);

                return [
                    'invoice_id' => $invoice->id,
                    'invoice_uuid' => $invoice->uuid,
                    'invoice_number' => $invoice->invoice_number,
                    'invoice_total' => $invoiceTotal,
                    'stored_paid_amount' => $this->money($invoice->paid_amount),
                    'payment_total' => $paymentTotal,
                    'stored_remaining_amount' => $storedRemaining,
                    'calculated_remaining_amount' => $calculatedRemaining,
                    'remaining_variance' => $this->money($storedRemaining - $calculatedRemaining),
                    'stored_status' => $invoice->status,
                    'expected_status' => $expectedStatus,
                    'status_matches' => $invoice->status === $expectedStatus,
                ];
            })
            ->values();

        return [
            'summary' => [
                'invoice_total' => $this->money($rows->sum('invoice_total')),
                'stored_paid_amount' => $this->money($rows->sum('stored_paid_amount')),
                'payment_total' => $this->money($rows->sum('payment_total')),
                'stored_remaining_amount' => $this->money($rows->sum('stored_remaining_amount')),
                'calculated_remaining_amount' => $this->money($rows->sum('calculated_remaining_amount')),
                'remaining_variance' => $this->money($rows->sum('remaining_variance')),
                'mismatch_count' => $rows->filter(fn (array $row): bool => $row['remaining_variance'] !== 0.0 || ! $row['status_matches'])->count(),
            ],
            'rows' => $rows->all(),
        ];
    }

    public function allocatedPaymentQuery(ReportFilter $filter): Builder
    {
        return $this->applyPaymentInvoiceDoctorScope($filter->apply(
            Payment::query()
                ->whereNotNull('invoice_id')
                ->whereHas('invoice', fn (Builder $query) => $query->whereNotIn('status', self::VOID_STATUSES)),
            'payment_date',
            ['branch_id', 'patient_id'],
        ), $filter);
    }

    public function unallocatedPaymentQuery(ReportFilter $filter): Builder
    {
        $query = $filter->apply(Payment::query()->whereNull('invoice_id'), 'payment_date', ['branch_id', 'patient_id']);

        if ($filter->allowedDoctorIds !== null || $filter->doctorId !== null) {
            $query->whereRaw('1 = 0');
        }

        return $query;
    }

    public function invoiceQuery(ReportFilter $filter): Builder
    {
        return $filter->apply(
            Invoice::query()->whereNotIn('status', self::VOID_STATUSES),
            'invoice_date',
            ['branch_id', 'doctor_id', 'patient_id'],
        );
    }

    public function purchaseQuery(ReportFilter $filter): Builder
    {
        return $filter->apply(Purchase::query()->whereNotIn('status', self::VOID_STATUSES), 'purchase_date', ['branch_id']);
    }

    public function supplierPaymentQuery(ReportFilter $filter): Builder
    {
        return $filter->apply(SupplierPayment::query(), 'payment_date', ['branch_id']);
    }

    public function sumMoney(Builder $query, string $column): float
    {
        return $this->money($query->sum($column));
    }

    private function applyPaymentInvoiceDoctorScope(Builder $query, ReportFilter $filter): Builder
    {
        if ($filter->allowedDoctorIds !== null) {
            if ($filter->allowedDoctorIds === []) {
                return $query->whereRaw('1 = 0');
            }

            $query->whereHas('invoice', fn (Builder $invoice) => $invoice->whereIn('doctor_id', $filter->allowedDoctorIds));
        }

        if ($filter->doctorId !== null) {
            $query->whereHas('invoice', fn (Builder $invoice) => $invoice->where('doctor_id', $filter->doctorId));
        }

        return $query;
    }

    private function expectedInvoiceStatus(float $total, float $paid, string $storedStatus): string
    {
        if (in_array($storedStatus, self::VOID_STATUSES, true)) {
            return $storedStatus;
        }
        if ($paid <= 0.009) {
            return 'unpaid';
        }
        if ($paid + 0.009 >= $total) {
            return 'paid';
        }

        return 'partially_paid';
    }

    private function money(float|int|string|null $value): float
    {
        return round((float) ($value ?? 0), 2);
    }
}
