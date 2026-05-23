<?php

namespace App\Services\Accounting;

use App\Models\FinancialMonitorRun;
use App\Models\Purchase;
use App\Models\SupplierPayment;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schema;

final class FinancialMonitoringService
{
    /**
     * @return array{run: FinancialMonitorRun, checks: array<int, array{name: string, severity: string, count: int, sample_ids: array<int, mixed>, notes: string}>, total_issues: int, status: string}
     */
    public function run(): array
    {
        $startedAt = now();
        $checks = $this->checks();
        $totalIssues = array_sum(array_column($checks, 'count'));
        $status = $totalIssues > 0 ? FinancialMonitorRun::STATUS_DEGRADED : FinancialMonitorRun::STATUS_OK;

        foreach ($checks as $check) {
            if ($check['count'] > 0) {
                Log::warning('financial.monitor.issue_detected', [
                    'check' => $check['name'],
                    'severity' => $check['severity'],
                    'count' => $check['count'],
                    'sample_ids' => $check['sample_ids'],
                    'notes' => $check['notes'],
                ]);
            }
        }

        $run = FinancialMonitorRun::query()->create([
            'status' => $status,
            'total_issues' => $totalIssues,
            'checks' => $checks,
            'started_at' => $startedAt,
            'completed_at' => now(),
        ]);

        return [
            'run' => $run,
            'checks' => $checks,
            'total_issues' => $totalIssues,
            'status' => $status,
        ];
    }

    /**
     * @return array<int, array{name: string, severity: string, count: int, sample_ids: array<int, mixed>, notes: string}>
     */
    public function checks(): array
    {
        return [
            $this->invoiceTotalMismatch(),
            $this->invoiceRemainingMismatch(),
            $this->invoiceStatusMismatch(),
            $this->supplierBalanceMismatch(),
            $this->orphanFinancialRecords(),
            $this->unbalancedJournalEntries(),
            $this->purchasesWithoutJournalEntries(),
            $this->supplierPaymentsWithoutJournalEntries(),
        ];
    }

    private function invoiceTotalMismatch(): array
    {
        if (! $this->hasTables(['invoices', 'invoice_items'])) {
            return $this->missingTable('invoice_total_mismatch', 'invoices/invoice_items');
        }

        $rows = DB::table('invoices')
            ->leftJoin('invoice_items', 'invoice_items.invoice_id', '=', 'invoices.id')
            ->select('invoices.id')
            ->whereNull('invoices.deleted_at')
            ->groupBy('invoices.id', 'invoices.subtotal', 'invoices.discount_value', 'invoices.tax_value', 'invoices.total')
            ->havingRaw('ABS(COALESCE(SUM(invoice_items.total), 0) - invoices.subtotal) > 0.009 OR ABS((COALESCE(SUM(invoice_items.total), 0) - invoices.discount_value + invoices.tax_value) - invoices.total) > 0.009')
            ->orderBy('invoices.id')
            ->get();

        return $this->result(
            'invoice_total_mismatch',
            'critical',
            $rows->count(),
            $rows->pluck('id'),
            'Invoice subtotal or total does not match its line items, invoice discount, and tax.',
        );
    }

    private function invoiceRemainingMismatch(): array
    {
        if (! $this->hasTables(['invoices', 'payments'])) {
            return $this->missingTable('invoice_remaining_mismatch', 'invoices/payments');
        }

        $paidSubquery = DB::table('payments')
            ->select('invoice_id', DB::raw('SUM(amount) as paid_total'))
            ->whereNull('deleted_at')
            ->whereNotNull('invoice_id')
            ->groupBy('invoice_id');

        $rows = DB::table('invoices')
            ->leftJoinSub($paidSubquery, 'payment_totals', 'payment_totals.invoice_id', '=', 'invoices.id')
            ->whereNull('invoices.deleted_at')
            ->whereNotIn('invoices.status', ['cancelled', 'refunded'])
            ->whereRaw('ABS(invoices.paid_amount - CASE WHEN COALESCE(payment_totals.paid_total, 0) < 0 THEN 0 ELSE COALESCE(payment_totals.paid_total, 0) END) > 0.009 OR ABS(invoices.remaining_amount - CASE WHEN invoices.total - CASE WHEN COALESCE(payment_totals.paid_total, 0) < 0 THEN 0 ELSE COALESCE(payment_totals.paid_total, 0) END < 0 THEN 0 ELSE invoices.total - CASE WHEN COALESCE(payment_totals.paid_total, 0) < 0 THEN 0 ELSE COALESCE(payment_totals.paid_total, 0) END END) > 0.009')
            ->orderBy('invoices.id')
            ->pluck('invoices.id');

        return $this->result(
            'invoice_remaining_mismatch',
            'critical',
            $rows->count(),
            $rows,
            'Invoice paid or remaining amount does not match active payments.',
        );
    }

    private function invoiceStatusMismatch(): array
    {
        if (! $this->hasTable('invoices')) {
            return $this->missingTable('payment_status_mismatch', 'invoices');
        }

        $rows = DB::table('invoices')
            ->whereNull('deleted_at')
            ->whereNotIn('status', ['cancelled', 'refunded'])
            ->where(function (Builder $query): void {
                $query
                    ->where(function (Builder $nested): void {
                        $nested->where('remaining_amount', '<=', 0)->where('status', '<>', 'paid');
                    })
                    ->orWhere(function (Builder $nested): void {
                        $nested->where('remaining_amount', '>', 0)->where('paid_amount', '>', 0)->where('status', '<>', 'partially_paid');
                    })
                    ->orWhere(function (Builder $nested): void {
                        $nested->where('remaining_amount', '>', 0)->where('paid_amount', '<=', 0)->where('status', '<>', 'unpaid');
                    });
            })
            ->orderBy('id')
            ->pluck('id');

        return $this->result(
            'payment_status_mismatch',
            'high',
            $rows->count(),
            $rows,
            'Invoice payment status does not match paid and remaining amounts.',
        );
    }

    private function supplierBalanceMismatch(): array
    {
        if (! $this->hasTables(['suppliers', 'purchases', 'supplier_payments'])) {
            return $this->missingTable('supplier_balance_mismatch', 'suppliers/purchases/supplier_payments');
        }

        $purchaseSubquery = DB::table('purchases')
            ->select('supplier_id', DB::raw('SUM(total) as purchase_total'))
            ->whereNull('deleted_at')
            ->whereNotNull('supplier_id')
            ->where('status', '<>', 'cancelled')
            ->groupBy('supplier_id');

        $paymentSubquery = DB::table('supplier_payments')
            ->select('supplier_id', DB::raw('SUM(amount) as payment_total'))
            ->whereNull('deleted_at')
            ->groupBy('supplier_id');

        $rows = DB::table('suppliers')
            ->leftJoinSub($purchaseSubquery, 'purchase_totals', 'purchase_totals.supplier_id', '=', 'suppliers.id')
            ->leftJoinSub($paymentSubquery, 'payment_totals', 'payment_totals.supplier_id', '=', 'suppliers.id')
            ->whereNull('suppliers.deleted_at')
            ->whereRaw('ABS(suppliers.current_balance - (suppliers.opening_balance + COALESCE(purchase_totals.purchase_total, 0) - COALESCE(payment_totals.payment_total, 0))) > 0.009')
            ->orderBy('suppliers.id')
            ->pluck('suppliers.id');

        return $this->result(
            'supplier_balance_mismatch',
            'critical',
            $rows->count(),
            $rows,
            'Supplier current balance does not match opening balance plus purchases minus supplier payments.',
        );
    }

    private function orphanFinancialRecords(): array
    {
        $sampleIds = collect();
        $count = 0;

        if ($this->hasTables(['payments', 'patients'])) {
            $query = DB::table('payments')
                ->leftJoin('patients', 'patients.id', '=', 'payments.patient_id')
                ->whereNull('payments.deleted_at')
                ->where(function (Builder $query): void {
                    $query->whereNull('payments.patient_id')->orWhereNull('patients.id');
                })
                ->select('payments.id');
            $count += (clone $query)->count();
            $sampleIds = $sampleIds->merge((clone $query)->orderBy('payments.id')->limit(10)->pluck('payments.id')->map(fn ($id): string => 'payment:'.$id));
        }

        if ($this->hasTables(['payments', 'invoices'])) {
            $query = DB::table('payments')
                ->leftJoin('invoices', 'invoices.id', '=', 'payments.invoice_id')
                ->whereNull('payments.deleted_at')
                ->whereNotNull('payments.invoice_id')
                ->whereNull('invoices.id')
                ->select('payments.id');
            $count += (clone $query)->count();
            $sampleIds = $sampleIds->merge((clone $query)->orderBy('payments.id')->limit(10)->pluck('payments.id')->map(fn ($id): string => 'payment_invoice:'.$id));
        }

        if ($this->hasTables(['invoice_items', 'invoices'])) {
            $query = DB::table('invoice_items')
                ->leftJoin('invoices', 'invoices.id', '=', 'invoice_items.invoice_id')
                ->whereNull('invoices.id')
                ->select('invoice_items.id');
            $count += (clone $query)->count();
            $sampleIds = $sampleIds->merge((clone $query)->orderBy('invoice_items.id')->limit(10)->pluck('invoice_items.id')->map(fn ($id): string => 'invoice_item:'.$id));
        }

        if ($this->hasTables(['supplier_payments', 'suppliers'])) {
            $query = DB::table('supplier_payments')
                ->leftJoin('suppliers', 'suppliers.id', '=', 'supplier_payments.supplier_id')
                ->whereNull('supplier_payments.deleted_at')
                ->where(function (Builder $query): void {
                    $query->whereNull('supplier_payments.supplier_id')->orWhereNull('suppliers.id');
                })
                ->select('supplier_payments.id');
            $count += (clone $query)->count();
            $sampleIds = $sampleIds->merge((clone $query)->orderBy('supplier_payments.id')->limit(10)->pluck('supplier_payments.id')->map(fn ($id): string => 'supplier_payment:'.$id));
        }

        if ($this->hasTables(['supplier_payments', 'purchases'])) {
            $query = DB::table('supplier_payments')
                ->leftJoin('purchases', 'purchases.id', '=', 'supplier_payments.purchase_id')
                ->whereNull('supplier_payments.deleted_at')
                ->whereNotNull('supplier_payments.purchase_id')
                ->whereNull('purchases.id')
                ->select('supplier_payments.id');
            $count += (clone $query)->count();
            $sampleIds = $sampleIds->merge((clone $query)->orderBy('supplier_payments.id')->limit(10)->pluck('supplier_payments.id')->map(fn ($id): string => 'supplier_payment_purchase:'.$id));
        }

        if ($this->hasTables(['purchase_items', 'purchases'])) {
            $query = DB::table('purchase_items')
                ->leftJoin('purchases', 'purchases.id', '=', 'purchase_items.purchase_id')
                ->whereNull('purchases.id')
                ->select('purchase_items.id');
            $count += (clone $query)->count();
            $sampleIds = $sampleIds->merge((clone $query)->orderBy('purchase_items.id')->limit(10)->pluck('purchase_items.id')->map(fn ($id): string => 'purchase_item:'.$id));
        }

        return $this->result(
            'orphan_financial_records',
            'critical',
            $count,
            $sampleIds,
            'Financial rows reference missing parent records.',
        );
    }

    private function unbalancedJournalEntries(): array
    {
        if (! $this->hasTables(['journal_entries', 'journal_entry_lines'])) {
            return $this->missingTable('unbalanced_journal_entries', 'journal_entries/journal_entry_lines');
        }

        $rows = DB::table('journal_entries')
            ->leftJoin('journal_entry_lines', 'journal_entry_lines.journal_entry_id', '=', 'journal_entries.id')
            ->select('journal_entries.id')
            ->groupBy('journal_entries.id')
            ->havingRaw('COUNT(journal_entry_lines.id) = 0 OR ABS(COALESCE(SUM(journal_entry_lines.debit), 0) - COALESCE(SUM(journal_entry_lines.credit), 0)) > 0.009')
            ->orderBy('journal_entries.id')
            ->pluck('journal_entries.id');

        return $this->result(
            'unbalanced_journal_entries',
            'critical',
            $rows->count(),
            $rows,
            'Journal entry debits and credits are not balanced.',
        );
    }

    private function purchasesWithoutJournalEntries(): array
    {
        if (! $this->hasTables(['purchases', 'journal_entries'])) {
            return $this->missingTable('purchases_without_journal_entries', 'purchases/journal_entries');
        }

        $query = DB::table('purchases')
            ->leftJoin('journal_entries', function ($join): void {
                $join->on('journal_entries.source_id', '=', 'purchases.id')
                    ->where('journal_entries.source_type', Purchase::class);
            })
            ->whereNull('purchases.deleted_at')
            ->where('purchases.status', '<>', 'cancelled')
            ->whereNull('journal_entries.id')
            ->select('purchases.id');

        return $this->result(
            'purchases_without_journal_entries',
            'high',
            (clone $query)->count(),
            (clone $query)->orderBy('purchases.id')->limit(10)->pluck('purchases.id'),
            'Active purchases do not have a matching journal entry.',
        );
    }

    private function supplierPaymentsWithoutJournalEntries(): array
    {
        if (! $this->hasTables(['supplier_payments', 'journal_entries'])) {
            return $this->missingTable('supplier_payments_without_journal_entries', 'supplier_payments/journal_entries');
        }

        $query = DB::table('supplier_payments')
            ->leftJoin('journal_entries', function ($join): void {
                $join->on('journal_entries.source_id', '=', 'supplier_payments.id')
                    ->where('journal_entries.source_type', SupplierPayment::class);
            })
            ->whereNull('supplier_payments.deleted_at')
            ->whereNull('journal_entries.id')
            ->select('supplier_payments.id');

        return $this->result(
            'supplier_payments_without_journal_entries',
            'high',
            (clone $query)->count(),
            (clone $query)->orderBy('supplier_payments.id')->limit(10)->pluck('supplier_payments.id'),
            'Supplier payments do not have a matching journal entry.',
        );
    }

    /**
     * @param  array<int, string>  $tables
     */
    private function hasTables(array $tables): bool
    {
        foreach ($tables as $table) {
            if (! $this->hasTable($table)) {
                return false;
            }
        }

        return true;
    }

    private function hasTable(string $table): bool
    {
        return Schema::hasTable($table);
    }

    /**
     * @param  Collection<int, mixed>  $ids
     * @return array{name: string, severity: string, count: int, sample_ids: array<int, mixed>, notes: string}
     */
    private function result(string $name, string $severity, int $count, Collection $ids, string $notes): array
    {
        return [
            'name' => $name,
            'severity' => $severity,
            'count' => $count,
            'sample_ids' => $ids->filter(fn ($id): bool => $id !== null)->take(10)->values()->all(),
            'notes' => $notes,
        ];
    }

    /**
     * @return array{name: string, severity: string, count: int, sample_ids: array<int, mixed>, notes: string}
     */
    private function missingTable(string $name, string $table): array
    {
        return $this->result($name, 'low', 0, collect(), "Skipped because {$table} is not present.");
    }
}
