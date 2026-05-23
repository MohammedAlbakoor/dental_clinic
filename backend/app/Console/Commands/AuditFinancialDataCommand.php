<?php

namespace App\Console\Commands;

use App\Models\Purchase;
use App\Models\SupplierPayment;
use Illuminate\Console\Command;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

class AuditFinancialDataCommand extends Command
{
    private const CONFIRMATION_TOKEN = 'APPLY_SAFE_FINANCIAL_FIXES';

    protected $signature = 'finance:audit-data
        {--fix : Apply safe duplicate-number repairs after explicit confirmation}
        {--confirm= : Required token for --fix: APPLY_SAFE_FINANCIAL_FIXES}';

    protected $description = 'Dry-run audit for financial data that can break production constraint migrations.';

    public function handle(): int
    {
        if ($this->option('fix') && $this->option('confirm') !== self::CONFIRMATION_TOKEN) {
            $this->error('Refusing to modify data. Re-run with --fix --confirm='.self::CONFIRMATION_TOKEN.' after reviewing the dry-run report.');

            return self::FAILURE;
        }

        if ($this->option('fix')) {
            $this->applySafeFixes();
        }

        $checks = $this->checks();
        $total = array_sum(array_column($checks, 'count'));

        $this->info('Financial data audit mode: '.($this->option('fix') ? 'FIXED_SAFE_DUPLICATES_THEN_RECHECKED' : 'DRY_RUN_NO_CHANGES'));
        $this->table(
            ['Check', 'Severity', 'Count', 'Sample IDs', 'Notes'],
            array_map(fn (array $check): array => [
                $check['name'],
                $check['severity'],
                $check['count'],
                $check['sample_ids'] ?: '-',
                $check['notes'],
            ], $checks),
        );

        if ($total > 0) {
            $this->warn("Financial data audit found {$total} potential issue(s). Review and repair before applying stricter constraints.");
        } else {
            $this->info('Financial data audit found no potential issues.');
        }

        return self::SUCCESS;
    }

    /**
     * @return array<int, array{name: string, severity: string, count: int, sample_ids: string, notes: string}>
     */
    private function checks(): array
    {
        return [
            $this->duplicateInvoiceNumbers(),
            $this->duplicateSupplierInvoiceNumbers(),
            $this->negativeAmounts('invoices', ['subtotal', 'discount_value', 'tax_value', 'total', 'paid_amount', 'remaining_amount'], 'negative_invoice_amounts'),
            $this->negativeAmounts('invoice_items', ['quantity', 'unit_price', 'discount_value', 'tax_value', 'total'], 'negative_invoice_item_amounts'),
            $this->invalidPaymentAmounts(),
            $this->negativeAmounts('expenses', ['amount'], 'negative_expense_amounts'),
            $this->negativeAmounts('purchases', ['subtotal', 'discount_value', 'tax_value', 'total', 'paid_amount', 'remaining_amount'], 'negative_purchase_amounts'),
            $this->negativeAmounts('purchase_items', ['quantity', 'unit_price', 'total'], 'negative_purchase_item_amounts'),
            $this->negativeAmounts('supplier_payments', ['amount'], 'negative_supplier_payment_amounts'),
            $this->invalidJournalLines(),
            $this->invoicesWithoutItems(),
            $this->paymentsMissingInvoice(),
            $this->paymentsMissingPatient(),
            $this->purchasesWithoutSupplier(),
            $this->purchaseItemsWithoutPurchase(),
            $this->unbalancedJournalEntries(),
            $this->purchasesWithoutJournalEntries(),
            $this->supplierPaymentsWithoutJournalEntries(),
        ];
    }

    private function duplicateInvoiceNumbers(): array
    {
        if (! $this->hasTable('invoices')) {
            return $this->missingTable('duplicate_invoice_numbers', 'invoices');
        }

        $duplicates = DB::table('invoices')
            ->select('invoice_number', DB::raw('COUNT(*) as records'))
            ->whereNotNull('invoice_number')
            ->groupBy('invoice_number')
            ->havingRaw('COUNT(*) > 1')
            ->get();

        $numbers = $duplicates->pluck('invoice_number')->all();
        $ids = $numbers === []
            ? collect()
            : DB::table('invoices')->whereIn('invoice_number', $numbers)->orderBy('id')->limit(10)->pluck('id');

        return $this->result(
            'duplicate_invoice_numbers',
            'critical',
            (int) $duplicates->sum('records'),
            $ids,
            'Invoice numbers must be unique before adding or relying on unique constraints.',
        );
    }

    private function duplicateSupplierInvoiceNumbers(): array
    {
        if (! $this->hasTable('purchases')) {
            return $this->missingTable('duplicate_supplier_invoice_numbers', 'purchases');
        }

        $duplicates = DB::table('purchases')
            ->select('supplier_id', 'supplier_invoice_number', DB::raw('COUNT(*) as records'))
            ->whereNotNull('supplier_id')
            ->whereNotNull('supplier_invoice_number')
            ->where('supplier_invoice_number', '<>', '')
            ->groupBy('supplier_id', 'supplier_invoice_number')
            ->havingRaw('COUNT(*) > 1')
            ->get();

        $sampleIds = collect();
        foreach ($duplicates->take(10) as $duplicate) {
            $sampleIds = $sampleIds->merge(
                DB::table('purchases')
                    ->where('supplier_id', $duplicate->supplier_id)
                    ->where('supplier_invoice_number', $duplicate->supplier_invoice_number)
                    ->orderBy('id')
                    ->limit(10)
                    ->pluck('id'),
            );
        }

        return $this->result(
            'duplicate_supplier_invoice_numbers',
            'critical',
            (int) $duplicates->sum('records'),
            $sampleIds->unique()->take(10),
            'Supplier invoice numbers must be unique per supplier.',
        );
    }

    /**
     * @param  array<int, string>  $columns
     */
    private function negativeAmounts(string $table, array $columns, string $name): array
    {
        if (! $this->hasTable($table)) {
            return $this->missingTable($name, $table);
        }

        $columns = array_values(array_filter($columns, fn (string $column): bool => $this->hasColumn($table, $column)));
        if ($columns === []) {
            return $this->result($name, 'low', 0, collect(), 'No audited amount columns exist on '.$table.'.');
        }

        $query = DB::table($table)->where(function (Builder $query) use ($columns): void {
            foreach ($columns as $column) {
                $query->orWhere($column, '<', 0);
            }
        });

        return $this->result(
            $name,
            'high',
            (clone $query)->count(),
            (clone $query)->orderBy('id')->limit(10)->pluck('id'),
            'Negative financial values can violate check constraints and reports.',
        );
    }

    private function invalidPaymentAmounts(): array
    {
        if (! $this->hasTable('payments')) {
            return $this->missingTable('invalid_payment_amount_signs', 'payments');
        }

        $query = DB::table('payments')->where(function (Builder $query): void {
            if ($this->hasColumn('payments', 'is_refund')) {
                $query
                    ->where(function (Builder $nested): void {
                        $nested->where('amount', '<', 0)->where(fn (Builder $refund): Builder => $refund->whereNull('is_refund')->orWhere('is_refund', false));
                    })
                    ->orWhere(function (Builder $nested): void {
                        $nested->where('amount', '>', 0)->where('is_refund', true);
                    });

                return;
            }

            $query->where('amount', '<', 0);
        });

        return $this->result(
            'invalid_payment_amount_signs',
            'high',
            (clone $query)->count(),
            (clone $query)->orderBy('id')->limit(10)->pluck('id'),
            'Payments must be positive unless they are refund rows with the expected sign.',
        );
    }

    private function invalidJournalLines(): array
    {
        if (! $this->hasTable('journal_entry_lines')) {
            return $this->missingTable('invalid_journal_line_amounts', 'journal_entry_lines');
        }

        $query = DB::table('journal_entry_lines')
            ->where(function (Builder $query): void {
                $query
                    ->where('debit', '<', 0)
                    ->orWhere('credit', '<', 0)
                    ->orWhere(function (Builder $nested): void {
                        $nested->where('debit', '>', 0)->where('credit', '>', 0);
                    })
                    ->orWhere(function (Builder $nested): void {
                        $nested->where('debit', '=', 0)->where('credit', '=', 0);
                    });
            });

        return $this->result(
            'invalid_journal_line_amounts',
            'high',
            (clone $query)->count(),
            (clone $query)->orderBy('id')->limit(10)->pluck('id'),
            'Each journal line must have one non-negative debit or credit side.',
        );
    }

    private function invoicesWithoutItems(): array
    {
        if (! $this->hasTable('invoices') || ! $this->hasTable('invoice_items')) {
            return $this->missingTable('invoices_without_items', 'invoices/invoice_items');
        }

        $query = DB::table('invoices')
            ->leftJoin('invoice_items', 'invoice_items.invoice_id', '=', 'invoices.id')
            ->whereNull('invoice_items.id')
            ->select('invoices.id');
        $this->whereNotDeleted($query, 'invoices');

        return $this->result(
            'invoices_without_items',
            'medium',
            (clone $query)->count(),
            (clone $query)->orderBy('invoices.id')->limit(10)->pluck('invoices.id'),
            'Invoices without lines can break totals, exports, and accounting review.',
        );
    }

    private function paymentsMissingInvoice(): array
    {
        if (! $this->hasTable('payments')) {
            return $this->missingTable('payments_missing_invoice', 'payments');
        }

        $query = DB::table('payments')
            ->leftJoin('invoices', 'invoices.id', '=', 'payments.invoice_id')
            ->where(function (Builder $query): void {
                $query->whereNull('payments.invoice_id')->orWhereNull('invoices.id');
            })
            ->select('payments.id');
        $this->whereNotDeleted($query, 'payments');

        return $this->result(
            'payments_missing_invoice',
            'medium',
            (clone $query)->count(),
            (clone $query)->orderBy('payments.id')->limit(10)->pluck('payments.id'),
            'Unallocated payments may be intentional, but must be reviewed before strict invoice linkage.',
        );
    }

    private function paymentsMissingPatient(): array
    {
        if (! $this->hasTable('payments') || ! $this->hasTable('patients')) {
            return $this->missingTable('payments_missing_patient', 'payments/patients');
        }

        $query = DB::table('payments')
            ->leftJoin('patients', 'patients.id', '=', 'payments.patient_id')
            ->where(function (Builder $query): void {
                $query->whereNull('payments.patient_id')->orWhereNull('patients.id');
            })
            ->select('payments.id');
        $this->whereNotDeleted($query, 'payments');

        return $this->result(
            'payments_missing_patient',
            'critical',
            (clone $query)->count(),
            (clone $query)->orderBy('payments.id')->limit(10)->pluck('payments.id'),
            'Payments must resolve to a valid patient.',
        );
    }

    private function purchasesWithoutSupplier(): array
    {
        if (! $this->hasTable('purchases') || ! $this->hasTable('suppliers')) {
            return $this->missingTable('purchases_without_supplier', 'purchases/suppliers');
        }

        $query = DB::table('purchases')
            ->leftJoin('suppliers', 'suppliers.id', '=', 'purchases.supplier_id')
            ->where(function (Builder $query): void {
                $query->whereNull('purchases.supplier_id')->orWhereNull('suppliers.id');
            })
            ->select('purchases.id');
        $this->whereNotDeleted($query, 'purchases');

        return $this->result(
            'purchases_without_supplier',
            'high',
            (clone $query)->count(),
            (clone $query)->orderBy('purchases.id')->limit(10)->pluck('purchases.id'),
            'Purchases must resolve to a valid supplier before supplier-led constraints.',
        );
    }

    private function purchaseItemsWithoutPurchase(): array
    {
        if (! $this->hasTable('purchase_items') || ! $this->hasTable('purchases')) {
            return $this->missingTable('purchase_items_without_purchase', 'purchase_items/purchases');
        }

        $query = DB::table('purchase_items')
            ->leftJoin('purchases', 'purchases.id', '=', 'purchase_items.purchase_id')
            ->where(function (Builder $query): void {
                $query->whereNull('purchase_items.purchase_id')->orWhereNull('purchases.id');
            })
            ->select('purchase_items.id');

        return $this->result(
            'purchase_items_without_purchase',
            'critical',
            (clone $query)->count(),
            (clone $query)->orderBy('purchase_items.id')->limit(10)->pluck('purchase_items.id'),
            'Purchase items must belong to an existing purchase.',
        );
    }

    private function unbalancedJournalEntries(): array
    {
        if (! $this->hasTable('journal_entries') || ! $this->hasTable('journal_entry_lines')) {
            return $this->missingTable('unbalanced_journal_entries', 'journal_entries/journal_entry_lines');
        }

        $rows = DB::table('journal_entries')
            ->leftJoin('journal_entry_lines', 'journal_entry_lines.journal_entry_id', '=', 'journal_entries.id')
            ->select('journal_entries.id')
            ->groupBy('journal_entries.id')
            ->havingRaw('COUNT(journal_entry_lines.id) = 0 OR ABS(COALESCE(SUM(journal_entry_lines.debit), 0) - COALESCE(SUM(journal_entry_lines.credit), 0)) > 0.009')
            ->orderBy('journal_entries.id')
            ->get();

        return $this->result(
            'unbalanced_journal_entries',
            'critical',
            $rows->count(),
            $rows->pluck('id')->take(10),
            'Journal debits and credits must balance per entry.',
        );
    }

    private function purchasesWithoutJournalEntries(): array
    {
        if (! $this->hasTable('purchases') || ! $this->hasTable('journal_entries')) {
            return $this->missingTable('purchases_without_journal_entries', 'purchases/journal_entries');
        }

        $query = DB::table('purchases')
            ->leftJoin('journal_entries', function ($join): void {
                $join->on('journal_entries.source_id', '=', 'purchases.id')
                    ->where('journal_entries.source_type', Purchase::class);
            })
            ->whereNull('journal_entries.id')
            ->select('purchases.id');
        $this->whereNotDeleted($query, 'purchases');

        return $this->result(
            'purchases_without_journal_entries',
            'high',
            (clone $query)->count(),
            (clone $query)->orderBy('purchases.id')->limit(10)->pluck('purchases.id'),
            'Purchases should have journal entries before financial reporting is locked down.',
        );
    }

    private function supplierPaymentsWithoutJournalEntries(): array
    {
        if (! $this->hasTable('supplier_payments') || ! $this->hasTable('journal_entries')) {
            return $this->missingTable('supplier_payments_without_journal_entries', 'supplier_payments/journal_entries');
        }

        $query = DB::table('supplier_payments')
            ->leftJoin('journal_entries', function ($join): void {
                $join->on('journal_entries.source_id', '=', 'supplier_payments.id')
                    ->where('journal_entries.source_type', SupplierPayment::class);
            })
            ->whereNull('journal_entries.id')
            ->select('supplier_payments.id');
        $this->whereNotDeleted($query, 'supplier_payments');

        return $this->result(
            'supplier_payments_without_journal_entries',
            'high',
            (clone $query)->count(),
            (clone $query)->orderBy('supplier_payments.id')->limit(10)->pluck('supplier_payments.id'),
            'Supplier payments should have journal entries before financial reporting is locked down.',
        );
    }

    private function applySafeFixes(): void
    {
        $this->fixDuplicateInvoiceNumbers();
        $this->fixDuplicateSupplierInvoiceNumbers();
    }

    private function fixDuplicateInvoiceNumbers(): void
    {
        if (! $this->hasTable('invoices')) {
            return;
        }

        $duplicates = DB::table('invoices')
            ->select('invoice_number')
            ->whereNotNull('invoice_number')
            ->groupBy('invoice_number')
            ->havingRaw('COUNT(*) > 1')
            ->pluck('invoice_number');

        foreach ($duplicates as $number) {
            $ids = DB::table('invoices')->where('invoice_number', $number)->orderBy('id')->pluck('id')->all();
            foreach (array_slice($ids, 1) as $id) {
                DB::table('invoices')->where('id', $id)->update([
                    'invoice_number' => $number.'-DUP-'.$id,
                    'updated_at' => now(),
                ]);
            }
        }
    }

    private function fixDuplicateSupplierInvoiceNumbers(): void
    {
        if (! $this->hasTable('purchases')) {
            return;
        }

        $duplicates = DB::table('purchases')
            ->select('supplier_id', 'supplier_invoice_number')
            ->whereNotNull('supplier_id')
            ->whereNotNull('supplier_invoice_number')
            ->where('supplier_invoice_number', '<>', '')
            ->groupBy('supplier_id', 'supplier_invoice_number')
            ->havingRaw('COUNT(*) > 1')
            ->get();

        foreach ($duplicates as $duplicate) {
            $ids = DB::table('purchases')
                ->where('supplier_id', $duplicate->supplier_id)
                ->where('supplier_invoice_number', $duplicate->supplier_invoice_number)
                ->orderBy('id')
                ->pluck('id')
                ->all();

            foreach (array_slice($ids, 1) as $id) {
                DB::table('purchases')->where('id', $id)->update([
                    'supplier_invoice_number' => $duplicate->supplier_invoice_number.'-DUP-'.$id,
                    'updated_at' => now(),
                ]);
            }
        }
    }

    private function hasTable(string $table): bool
    {
        return Schema::hasTable($table);
    }

    private function hasColumn(string $table, string $column): bool
    {
        return Schema::hasColumn($table, $column);
    }

    private function whereNotDeleted(Builder $query, string $table): void
    {
        if ($this->hasColumn($table, 'deleted_at')) {
            $query->whereNull("{$table}.deleted_at");
        }
    }

    /**
     * @param  Collection<int, mixed>  $ids
     * @return array{name: string, severity: string, count: int, sample_ids: string, notes: string}
     */
    private function result(string $name, string $severity, int $count, Collection $ids, string $notes): array
    {
        return [
            'name' => $name,
            'severity' => $severity,
            'count' => $count,
            'sample_ids' => $ids->filter(fn ($id): bool => $id !== null)->take(10)->implode(', '),
            'notes' => $notes,
        ];
    }

    /**
     * @return array{name: string, severity: string, count: int, sample_ids: string, notes: string}
     */
    private function missingTable(string $name, string $table): array
    {
        return $this->result($name, 'low', 0, collect(), "Skipped because {$table} is not present.");
    }
}
