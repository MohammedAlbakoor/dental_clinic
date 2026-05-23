<?php

namespace App\Services\Accounting;

use App\Models\BankAccount;
use App\Models\Cashbox;
use App\Models\ClinicalLabCase;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\Invoice;
use App\Models\JournalEntry;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\ServiceCatalogItem;
use App\Models\User;
use App\Models\Visit;
use App\Services\AuditLogService;
use App\Services\Settings\EnterpriseSettingsService;
use App\Services\Support\DocumentNumberService;
use App\Support\Audit\AuditEvent;
use App\Support\Permissions\PermissionKey;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class AccountingService
{
    public function __construct(
        private readonly AuditLogService $auditLogService,
        private readonly DocumentNumberService $documentNumberService,
        private readonly AccountingPeriodService $accountingPeriodService,
        private readonly EnterpriseSettingsService $settingsService,
    ) {}

    public function createInvoice(array $data, ?User $actor): Invoice
    {
        $this->authorizeDiscount($data, $actor);

        return DB::transaction(function () use ($data, $actor): Invoice {
            $invoiceDate = isset($data['invoice_date']) ? Carbon::parse($data['invoice_date']) : now();
            $this->accountingPeriodService->assertOpenFor($invoiceDate, 'create invoice');

            $patient = $this->patientFrom($data);
            $visit = $this->visitFrom($data, $patient);
            $items = $this->normalizedItems($data['items'] ?? []);
            $items = $this->applyVisitToItems($items, $visit, $patient, $actor);
            $totals = $this->invoiceTotals($items, $data);

            $invoice = Invoice::query()->create([
                'uuid' => $data['uuid'] ?? null,
                'patient_id' => $patient->id,
                'visit_id' => $visit?->id,
                'doctor_id' => $data['doctor_id'] ?? $visit?->doctor_id,
                'branch_id' => $data['branch_id'] ?? $visit?->branch_id ?? $patient->branch_id,
                'invoice_number' => $data['invoice_number'] ?? $this->invoiceNumber(),
                'invoice_date' => $invoiceDate,
                'due_date' => isset($data['due_date']) ? Carbon::parse($data['due_date']) : null,
                'subtotal' => $totals['subtotal'],
                'discount_type' => $data['discount_type'] ?? null,
                'discount_value' => $this->money($data['discount_value'] ?? 0),
                'tax_value' => $this->money($data['tax_value'] ?? 0),
                'total' => $totals['total'],
                'paid_amount' => 0,
                'remaining_amount' => $totals['total'],
                'status' => $this->statusFromPaymentTotals($totals['total'], 0),
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            $this->syncInvoiceItems($invoice, $items, $actor);
            $this->recordInvoiceJournal($invoice, 'invoice', "Invoice {$invoice->invoice_number}", $actor);
            $this->record('invoices.created', $invoice, $actor, [
                'before' => null,
                'after' => $this->financialSnapshot($invoice->refresh()),
            ]);

            return $invoice->load(['patient', 'doctor', 'visit', 'items.visit', 'items.service', 'items.clinicalLabCase', 'payments', 'attachments']);
        });
    }

    public function updateInvoice(Invoice $invoice, array $data, ?User $actor): Invoice
    {
        $this->authorizeDiscount($data, $actor);

        return DB::transaction(function () use ($invoice, $data, $actor): Invoice {
            $invoice->loadMissing(['payments', 'items']);
            $this->accountingPeriodService->assertOpenFor($invoice->invoice_date, 'update invoice');
            if (isset($data['invoice_date'])) {
                $this->accountingPeriodService->assertOpenFor(Carbon::parse($data['invoice_date']), 'move invoice');
            }

            $financialMutation = $this->invoiceFinancialMutationRequested($data);
            if ($financialMutation && $invoice->payments()->exists()) {
                throw ValidationException::withMessages([
                    'invoice' => ['Invoices with payments cannot be financially modified. Reverse or remove the payments first.'],
                ]);
            }

            $before = $this->financialSnapshot($invoice);
            $originalInvoice = $invoice->replicate();
            $originalInvoice->id = $invoice->id;
            $patient = (isset($data['patient_uuid']) || isset($data['patient_id']))
                ? $this->patientFrom($data)
                : $invoice->patient;
            $hasVisitInput = array_key_exists('visit_uuid', $data) || array_key_exists('visit_id', $data);
            $visit = $hasVisitInput ? $this->visitFrom($data, $patient) : $invoice->visit;
            if ($visit) {
                $this->ensureVisitMatchesInvoiceContext($visit, $patient, $data);
            }

            $payload = Arr::only($data, [
                'doctor_id',
                'branch_id',
                'discount_type',
                'discount_value',
                'tax_value',
                'notes',
            ]);

            if (isset($data['patient_uuid']) || isset($data['patient_id'])) {
                $payload['patient_id'] = $patient->id;
            }

            if ($hasVisitInput) {
                $payload['visit_id'] = $visit?->id;
            }

            if ($visit && ! array_key_exists('doctor_id', $payload)) {
                $payload['doctor_id'] = $visit->doctor_id;
            }

            if ($visit && ! array_key_exists('branch_id', $payload)) {
                $payload['branch_id'] = $visit->branch_id;
            }

            if (isset($data['invoice_date'])) {
                $payload['invoice_date'] = Carbon::parse($data['invoice_date']);
            }

            if (array_key_exists('due_date', $data)) {
                $payload['due_date'] = $data['due_date'] ? Carbon::parse($data['due_date']) : null;
            }

            if (array_key_exists('items', $data)) {
                $items = $this->normalizedItems($data['items']);
                $items = $this->applyVisitToItems($items, $visit ?? $invoice->visit, $patient, $actor);
                $totals = $this->invoiceTotals($items, [...$invoice->toArray(), ...$payload]);
                $payload += [
                    'subtotal' => $totals['subtotal'],
                    'total' => $totals['total'],
                ];
                $this->syncInvoiceItems($invoice, $items, $actor);
            } else {
                $items = $invoice->items()->get()->map(fn ($item): array => [
                    'uuid' => $item->uuid,
                    'service_id' => $item->service_id,
                    'treatment_plan_item_id' => $item->treatment_plan_item_id,
                    'visit_id' => $item->visit_id,
                    'clinical_lab_case_id' => $item->clinical_lab_case_id,
                    'tooth_number' => $item->tooth_number,
                    'description' => $item->description,
                    'quantity' => (float) $item->quantity,
                    'unit_price' => (float) $item->unit_price,
                    'catalog_unit_price' => $item->catalog_unit_price === null ? null : (float) $item->catalog_unit_price,
                    'price_override_reason' => $item->price_override_reason,
                    'discount_value' => (float) $item->discount_value,
                    'tax_value' => (float) $item->tax_value,
                    'total' => (float) $item->total,
                ])->all();
                $totals = $this->invoiceTotals($items, [...$invoice->toArray(), ...$payload]);
                $payload += [
                    'subtotal' => $totals['subtotal'],
                    'total' => $totals['total'],
                ];
            }

            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $invoice->sync_version + 1;
            if ($financialMutation) {
                $this->recordInvoiceReversalJournal($originalInvoice, 'invoice_update_reversal', 'Invoice update reversal '.$invoice->invoice_number, $actor);
            }

            $invoice->fill($payload)->save();
            $this->refreshInvoicePaymentStatus($invoice->refresh());
            if ($financialMutation) {
                $this->recordInvoiceJournal($invoice->refresh(), 'invoice_update', 'Invoice update '.$invoice->invoice_number, $actor);
            }

            $this->record('invoices.updated', $invoice->refresh(), $actor, [
                'discount_changed' => array_key_exists('discount_value', $data) || array_key_exists('discount_type', $data),
                'financial_changed' => $financialMutation,
                'reason' => $data['reason'] ?? null,
                'before' => $before,
                'after' => $this->financialSnapshot($invoice),
            ]);

            return $invoice->refresh()->load(['patient', 'doctor', 'visit', 'items.visit', 'items.service', 'items.clinicalLabCase', 'payments', 'attachments']);
        });
    }

    public function deleteInvoice(Invoice $invoice, ?User $actor, ?string $reason = null): void
    {
        DB::transaction(function () use ($invoice, $actor, $reason): void {
            $invoice->loadMissing(['payments']);
            $this->accountingPeriodService->assertOpenFor($invoice->invoice_date, 'cancel invoice');

            if ($invoice->payments()->exists()) {
                throw ValidationException::withMessages([
                    'invoice' => ['Invoices with payments cannot be deleted or cancelled through this endpoint. Reverse or remove the payments first.'],
                ]);
            }

            if ($invoice->status === 'cancelled') {
                return;
            }

            $before = $this->financialSnapshot($invoice);
            $this->recordInvoiceReversalJournal($invoice, 'invoice_cancellation', 'Invoice cancellation '.$invoice->invoice_number, $actor);
            $invoice->forceFill([
                'status' => 'cancelled',
                'paid_amount' => 0,
                'remaining_amount' => 0,
                'updated_by' => $actor?->id,
                'deleted_by' => $actor?->id,
                'sync_version' => $invoice->sync_version + 1,
            ])->save();

            $this->record('invoices.cancelled', $invoice->refresh(), $actor, [
                'reason' => $reason,
                'previous_total' => $this->money($invoice->total),
                'before' => $before,
                'after' => $this->financialSnapshot($invoice),
            ]);
        });
    }

    public function createPayment(array $data, ?User $actor, ?Invoice $invoice = null): Payment
    {
        return DB::transaction(function () use ($data, $actor, $invoice): Payment {
            $paymentDate = isset($data['payment_date']) ? Carbon::parse($data['payment_date']) : now();
            $this->accountingPeriodService->assertOpenFor($paymentDate, 'create payment');

            $invoice ??= $this->invoiceFrom($data);
            if ($invoice) {
                $invoice = Invoice::query()
                    ->whereKey($invoice->id)
                    ->lockForUpdate()
                    ->firstOrFail();
                $data['invoice_id'] = $invoice->id;
                $data['patient_id'] ??= $invoice->patient_id;
                $data['branch_id'] ??= $invoice->branch_id;
            }

            $patient = $this->patientFrom($data);
            if ($invoice) {
                $this->ensurePaymentMatchesInvoiceContext($invoice, $patient, $data);
            }
            $cashboxId = $this->cashboxId($data);
            $bankAccountId = $this->bankAccountId($data);
            $this->ensureSingleSettlementAccount($cashboxId, $bankAccountId);
            $amount = $this->positiveMoney($data['amount'], 'amount');
            $this->ensurePaymentAmountAllowed($invoice, $amount);

            $payment = Payment::query()->create([
                'uuid' => $data['uuid'] ?? null,
                'patient_id' => $patient->id,
                'invoice_id' => $data['invoice_id'] ?? null,
                'branch_id' => $data['branch_id'] ?? $patient->branch_id,
                'cashbox_id' => $cashboxId,
                'bank_account_id' => $bankAccountId,
                'amount' => $amount,
                'payment_method' => $data['payment_method'],
                'payment_date' => $paymentDate,
                'reference_number' => $data['reference_number'] ?? $this->receiptNumber(),
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            $this->moveCashOrBank($cashboxId, $bankAccountId, (float) $payment->amount);
            if ($payment->invoice_id) {
                $this->refreshInvoicePaymentStatus($payment->invoice);
            }

            $this->recordJournal(
                type: 'payment',
                source: $payment,
                entryDate: $payment->payment_date,
                description: "Receipt {$payment->reference_number}",
                actor: $actor,
                lines: [
                    ['account_code' => $payment->bank_account_id ? '1020' : '1010', 'account_name' => $payment->bank_account_id ? 'Bank' : 'Cashbox', 'debit' => $payment->amount, 'credit' => 0],
                    ['account_code' => '1100', 'account_name' => 'Accounts receivable', 'debit' => 0, 'credit' => $payment->amount],
                ],
            );
            $this->record('payments.created', $payment, $actor, [
                'before' => null,
                'after' => $this->financialSnapshot($payment),
            ]);

            return $payment->load(['patient', 'invoice', 'cashbox', 'bankAccount']);
        });
    }

    public function refundPayment(Payment $payment, array $data, ?User $actor): Payment
    {
        return DB::transaction(function () use ($payment, $data, $actor): Payment {
            $payment->loadMissing(['invoice', 'patient']);
            $refundDate = isset($data['payment_date']) ? Carbon::parse($data['payment_date']) : now();
            $this->accountingPeriodService->assertOpenFor($refundDate, 'refund payment');

            if ($payment->is_refund || (float) $payment->amount <= 0) {
                throw ValidationException::withMessages([
                    'payment' => ['Only original positive payments can be refunded.'],
                ]);
            }

            $alreadyRefunded = abs((float) Payment::query()
                ->where('refunded_payment_id', $payment->id)
                ->where('is_refund', true)
                ->sum('amount'));
            $refundable = $this->money((float) $payment->amount - $alreadyRefunded);

            if ($refundable <= 0.009) {
                throw ValidationException::withMessages([
                    'amount' => ['This payment has already been fully refunded.'],
                ]);
            }

            $amount = $this->money($data['amount'] ?? $refundable);
            if ($amount - $refundable > 0.009) {
                throw ValidationException::withMessages([
                    'amount' => ['Refund amount cannot exceed the remaining refundable payment amount.'],
                ]);
            }

            $refund = Payment::query()->create([
                'uuid' => $data['uuid'] ?? null,
                'patient_id' => $payment->patient_id,
                'invoice_id' => $payment->invoice_id,
                'refunded_payment_id' => $payment->id,
                'branch_id' => $payment->branch_id,
                'cashbox_id' => $payment->cashbox_id,
                'bank_account_id' => $payment->bank_account_id,
                'amount' => -1 * $amount,
                'is_refund' => true,
                'payment_method' => $payment->payment_method,
                'payment_date' => $refundDate,
                'reference_number' => $data['reference_number'] ?? $this->refundNumber(),
                'notes' => $data['notes'] ?? "Refund for {$payment->reference_number}",
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            $this->moveCashOrBank($payment->cashbox_id, $payment->bank_account_id, -1 * $amount);
            if ($refund->invoice_id) {
                $this->refreshInvoicePaymentStatus($refund->invoice);
            }

            $this->recordJournal(
                type: 'refund',
                source: $refund,
                entryDate: $refund->payment_date,
                description: "Refund {$refund->reference_number}",
                actor: $actor,
                lines: [
                    ['account_code' => '1100', 'account_name' => 'Accounts receivable', 'debit' => $amount, 'credit' => 0],
                    ['account_code' => $refund->bank_account_id ? '1020' : '1010', 'account_name' => $refund->bank_account_id ? 'Bank' : 'Cashbox', 'debit' => 0, 'credit' => $amount],
                ],
            );
            $this->record('payments.refunded', $refund, $actor, [
                'refunded_payment_id' => $payment->id,
                'refunded_payment_uuid' => $payment->uuid,
                'reason' => $data['reason'] ?? $data['notes'] ?? null,
                'before' => $this->financialSnapshot($payment),
                'after' => $this->financialSnapshot($refund),
            ]);

            return $refund->load(['patient', 'invoice', 'cashbox', 'bankAccount', 'refundedPayment']);
        });
    }

    public function updatePayment(Payment $payment, array $data, ?User $actor): Payment
    {
        return DB::transaction(function () use ($payment, $data, $actor): Payment {
            $payment = Payment::query()
                ->whereKey($payment->id)
                ->lockForUpdate()
                ->firstOrFail();
            $payment->loadMissing(['invoice', 'patient', 'cashbox', 'bankAccount']);
            $this->accountingPeriodService->assertOpenFor($payment->payment_date, 'update payment');
            if (isset($data['payment_date'])) {
                $this->accountingPeriodService->assertOpenFor(Carbon::parse($data['payment_date']), 'move payment');
            }

            $this->ensurePaymentCanBeMutated($payment, 'updated');

            $oldInvoice = $payment->invoice;
            $oldCashboxId = $payment->cashbox_id;
            $oldBankAccountId = $payment->bank_account_id;
            $oldAmount = (float) $payment->amount;
            $before = $this->financialSnapshot($payment);
            $hasInvoiceInput = array_key_exists('invoice_id', $data) || array_key_exists('invoice_uuid', $data);
            $invoice = $hasInvoiceInput ? $this->invoiceFrom($data) : $payment->invoice;
            if ($invoice) {
                $invoice = Invoice::query()
                    ->whereKey($invoice->id)
                    ->lockForUpdate()
                    ->firstOrFail();
            }

            if ($hasInvoiceInput && ! $invoice) {
                throw ValidationException::withMessages([
                    'invoice_uuid' => ['The selected invoice does not exist.'],
                ]);
            }

            if ($invoice) {
                $data['invoice_id'] = $invoice->id;
                $data['patient_id'] ??= $invoice->patient_id;
                $data['branch_id'] ??= $invoice->branch_id;
            }

            $patient = (array_key_exists('patient_id', $data) || array_key_exists('patient_uuid', $data))
                ? $this->patientFrom($data)
                : ($invoice?->patient ?? $payment->patient);

            if (! $patient) {
                throw ValidationException::withMessages([
                    'patient_id' => ['A patient is required for this financial transaction.'],
                ]);
            }

            if ($invoice) {
                $this->ensurePaymentMatchesInvoiceContext($invoice, $patient, $data);
            }

            $cashboxId = (array_key_exists('cashbox_id', $data) || array_key_exists('cashbox_uuid', $data))
                ? $this->cashboxId($data)
                : $payment->cashbox_id;
            $bankAccountId = (array_key_exists('bank_account_id', $data) || array_key_exists('bank_account_uuid', $data))
                ? $this->bankAccountId($data)
                : $payment->bank_account_id;
            $this->ensureSingleSettlementAccount($cashboxId, $bankAccountId);
            $amount = array_key_exists('amount', $data) ? $this->positiveMoney($data['amount'], 'amount') : $oldAmount;
            $this->ensurePaymentAmountAllowed($invoice, $amount, $payment);

            $payload = [
                'patient_id' => $patient->id,
                'invoice_id' => $invoice?->id,
                'branch_id' => $data['branch_id'] ?? $patient->branch_id,
                'cashbox_id' => $cashboxId,
                'bank_account_id' => $bankAccountId,
                'amount' => $amount,
                'payment_method' => $data['payment_method'] ?? $payment->payment_method,
                'updated_by' => $actor?->id,
                'sync_version' => $payment->sync_version + 1,
            ];

            if (array_key_exists('payment_date', $data)) {
                $payload['payment_date'] = Carbon::parse($data['payment_date']);
            }
            if (array_key_exists('reference_number', $data)) {
                $payload['reference_number'] = $data['reference_number'];
            }
            if (array_key_exists('notes', $data)) {
                $payload['notes'] = $data['notes'];
            }

            $this->moveCashOrBank($oldCashboxId, $oldBankAccountId, -1 * $oldAmount);
            $this->moveCashOrBank($cashboxId, $bankAccountId, $amount);
            $payment->fill($payload)->save();

            if ($oldInvoice && (! $invoice || $oldInvoice->id !== $invoice->id)) {
                $this->refreshInvoicePaymentStatus($oldInvoice->refresh());
            }
            if ($invoice) {
                $this->refreshInvoicePaymentStatus($invoice->refresh());
            }

            $this->recordPaymentAdjustmentJournal(
                payment: $payment->refresh(),
                type: 'payment_update',
                description: "Payment update {$payment->reference_number}",
                actor: $actor,
                oldCashboxId: $oldCashboxId,
                oldBankAccountId: $oldBankAccountId,
                oldAmount: $oldAmount,
                newCashboxId: $cashboxId,
                newBankAccountId: $bankAccountId,
                newAmount: $amount,
            );
            $this->record('payments.updated', $payment->refresh(), $actor, [
                'reason' => $data['reason'] ?? null,
                'before' => $before,
                'after' => $this->financialSnapshot($payment),
            ]);

            return $payment->refresh()->load(['patient', 'invoice', 'cashbox', 'bankAccount', 'refundedPayment']);
        });
    }

    public function deletePayment(Payment $payment, ?User $actor, ?string $reason = null): void
    {
        DB::transaction(function () use ($payment, $actor, $reason): void {
            $payment->loadMissing(['invoice', 'patient', 'cashbox', 'bankAccount']);
            $this->accountingPeriodService->assertOpenFor($payment->payment_date, 'delete payment');
            $this->ensurePaymentCanBeMutated($payment, 'deleted');
            $before = $this->financialSnapshot($payment);

            $this->moveCashOrBank($payment->cashbox_id, $payment->bank_account_id, -1 * (float) $payment->amount);
            $payment->forceFill([
                'updated_by' => $actor?->id,
                'deleted_by' => $actor?->id,
                'sync_version' => $payment->sync_version + 1,
            ])->save();
            $payment->delete();

            if ($payment->invoice) {
                $this->refreshInvoicePaymentStatus($payment->invoice->refresh());
            }

            $this->recordPaymentAdjustmentJournal(
                payment: $payment,
                type: 'payment_delete',
                description: "Payment delete {$payment->reference_number}",
                actor: $actor,
                oldCashboxId: $payment->cashbox_id,
                oldBankAccountId: $payment->bank_account_id,
                oldAmount: (float) $payment->amount,
                newCashboxId: null,
                newBankAccountId: null,
                newAmount: 0,
            );
            $this->record('payments.deleted', $payment, $actor, [
                'reason' => $reason,
                'before' => $before,
                'after' => $this->financialSnapshot($payment),
            ]);
        });
    }

    public function createExpense(array $data, ?User $actor): Expense
    {
        return DB::transaction(function () use ($data, $actor): Expense {
            $expenseDate = isset($data['expense_date']) ? Carbon::parse($data['expense_date']) : now();
            $this->accountingPeriodService->assertOpenFor($expenseDate, 'create expense');

            $category = $this->expenseCategoryFrom($data);
            $cashboxId = $this->cashboxId($data);
            $bankAccountId = $this->bankAccountId($data);
            $amount = $this->positiveMoney($data['amount'], 'amount');

            $expense = Expense::query()->create([
                'branch_id' => $data['branch_id'] ?? null,
                'expense_category_id' => $category->id,
                'amount' => $amount,
                'expense_date' => $expenseDate,
                'payment_method' => $data['payment_method'],
                'cashbox_id' => $cashboxId,
                'bank_account_id' => $bankAccountId,
                'description' => $data['description'],
                'attachment_file_id' => $data['attachment_file_id'] ?? null,
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            $this->moveCashOrBank($cashboxId, $bankAccountId, -1 * (float) $expense->amount);
            $this->recordJournal(
                type: 'expense',
                source: $expense,
                entryDate: $expense->expense_date,
                description: $expense->description,
                actor: $actor,
                lines: [
                    ['account_code' => '5100', 'account_name' => 'Clinic expenses', 'debit' => $expense->amount, 'credit' => 0],
                    ['account_code' => $expense->bank_account_id ? '1020' : '1010', 'account_name' => $expense->bank_account_id ? 'Bank' : 'Cashbox', 'debit' => 0, 'credit' => $expense->amount],
                ],
            );
            $this->record('expenses.created', $expense, $actor);

            return $expense->load(['category', 'cashbox', 'bankAccount']);
        });
    }

    public function createAdjustmentJournal(array $data, ?User $actor): JournalEntry
    {
        return DB::transaction(function () use ($data, $actor): JournalEntry {
            $entryDate = isset($data['entry_date']) ? Carbon::parse($data['entry_date']) : now();
            $this->accountingPeriodService->assertOpenFor($entryDate, 'record adjustment journal');
            $lines = $data['lines'] ?? [];

            if (count($lines) < 2) {
                throw ValidationException::withMessages([
                    'lines' => ['An adjustment journal requires at least two lines.'],
                ]);
            }

            $debitCents = array_sum(array_map(fn (array $line): int => $this->moneyCents($line['debit'] ?? 0), $lines));
            $creditCents = array_sum(array_map(fn (array $line): int => $this->moneyCents($line['credit'] ?? 0), $lines));
            if ($debitCents <= 0 || $debitCents !== $creditCents) {
                throw ValidationException::withMessages([
                    'lines' => ['Adjustment journal lines must be balanced and greater than zero.'],
                ]);
            }

            $entry = JournalEntry::query()->create([
                'entry_number' => $this->journalNumber(),
                'type' => 'adjustment',
                'entry_date' => $entryDate,
                'description' => $data['description'] ?? 'Accounting adjustment',
                'source_type' => null,
                'source_id' => null,
                'created_by' => $actor?->id,
            ]);

            foreach ($lines as $line) {
                $entry->lines()->create([
                    'account_code' => $line['account_code'],
                    'account_name' => $line['account_name'],
                    'debit' => $this->money($line['debit'] ?? 0),
                    'credit' => $this->money($line['credit'] ?? 0),
                    'memo' => $line['memo'] ?? null,
                ]);
            }

            $this->record('journal_entries.adjustment_created', $entry, $actor, [
                'entry_date' => $entryDate->toDateString(),
                'description' => $entry->description,
            ]);

            return $entry->refresh()->load('lines');
        });
    }

    private function patientFrom(array $data): Patient
    {
        $patient = null;
        if (isset($data['patient_id'])) {
            $patient = Patient::query()->find($data['patient_id']);
        }

        if (! $patient && isset($data['patient_uuid'])) {
            $patient = Patient::query()->where('uuid', $data['patient_uuid'])->first();
        }

        if (! $patient) {
            throw ValidationException::withMessages([
                'patient_id' => ['A patient is required for this financial transaction.'],
            ]);
        }

        return $patient;
    }

    private function invoiceFrom(array $data): ?Invoice
    {
        if (isset($data['invoice_id'])) {
            return Invoice::query()->with('visit')->find($data['invoice_id']);
        }

        if (isset($data['invoice_uuid'])) {
            return Invoice::query()->with('visit')->where('uuid', $data['invoice_uuid'])->first();
        }

        return null;
    }

    private function visitFrom(array $data, Patient $patient): ?Visit
    {
        $visit = null;
        if (array_key_exists('visit_id', $data)) {
            $visit = $data['visit_id'] === null ? null : Visit::query()->find($data['visit_id']);
        }

        if (! $visit && ! array_key_exists('visit_id', $data) && isset($data['visit_uuid'])) {
            $visit = Visit::query()->where('uuid', $data['visit_uuid'])->first();
        }

        if (! $visit) {
            return null;
        }

        $this->ensureVisitMatchesInvoiceContext($visit, $patient, $data);

        return $visit;
    }

    private function ensureVisitMatchesInvoiceContext(Visit $visit, Patient $patient, array $data): void
    {
        if ($visit->patient_id !== $patient->id) {
            throw ValidationException::withMessages([
                'visit_uuid' => ['The selected visit belongs to a different patient.'],
            ]);
        }

        if (isset($data['doctor_id']) && $visit->doctor_id && (int) $data['doctor_id'] !== (int) $visit->doctor_id) {
            throw ValidationException::withMessages([
                'doctor_id' => ['The invoice doctor must match the linked visit doctor.'],
            ]);
        }

        if (isset($data['branch_id']) && $visit->branch_id && (int) $data['branch_id'] !== (int) $visit->branch_id) {
            throw ValidationException::withMessages([
                'branch_id' => ['The invoice branch must match the linked visit branch.'],
            ]);
        }
    }

    private function ensurePaymentMatchesInvoiceContext(Invoice $invoice, Patient $patient, array $data): void
    {
        if (isset($data['patient_id']) && (int) $data['patient_id'] !== (int) $invoice->patient_id) {
            throw ValidationException::withMessages([
                'patient_id' => ['The payment patient must match the linked invoice patient.'],
            ]);
        }

        if (isset($data['patient_uuid']) && $patient->uuid !== (string) $data['patient_uuid']) {
            throw ValidationException::withMessages([
                'patient_uuid' => ['The payment patient must match the linked invoice patient.'],
            ]);
        }

        if ($invoice->patient_id !== $patient->id) {
            throw ValidationException::withMessages([
                'patient_uuid' => ['The payment patient must match the linked invoice patient.'],
            ]);
        }

        if (isset($data['branch_id']) && $invoice->branch_id && (int) $data['branch_id'] !== (int) $invoice->branch_id) {
            throw ValidationException::withMessages([
                'branch_id' => ['The payment branch must match the linked invoice branch.'],
            ]);
        }
    }

    private function ensurePaymentCanBeMutated(Payment $payment, string $action): void
    {
        if ($payment->is_refund) {
            throw ValidationException::withMessages([
                'payment' => ["Refund payments cannot be {$action}. Create a correcting payment instead."],
            ]);
        }

        if (Payment::query()->where('refunded_payment_id', $payment->id)->where('is_refund', true)->exists()) {
            throw ValidationException::withMessages([
                'payment' => ["Payments with refund records cannot be {$action}."],
            ]);
        }
    }

    private function cashboxId(array $data): ?int
    {
        if (isset($data['cashbox_id'])) {
            $id = (int) $data['cashbox_id'];
            if (! Cashbox::query()->whereKey($id)->exists()) {
                throw ValidationException::withMessages([
                    'cashbox_id' => ['The selected cashbox does not exist.'],
                ]);
            }

            return $id;
        }

        if (isset($data['cashbox_uuid'])) {
            $id = Cashbox::query()->where('uuid', $data['cashbox_uuid'])->value('id');
            if (! $id) {
                throw ValidationException::withMessages([
                    'cashbox_uuid' => ['The selected cashbox does not exist.'],
                ]);
            }

            return (int) $id;
        }

        return null;
    }

    private function bankAccountId(array $data): ?int
    {
        if (isset($data['bank_account_id'])) {
            $id = (int) $data['bank_account_id'];
            if (! BankAccount::query()->whereKey($id)->exists()) {
                throw ValidationException::withMessages([
                    'bank_account_id' => ['The selected bank account does not exist.'],
                ]);
            }

            return $id;
        }

        if (isset($data['bank_account_uuid'])) {
            $id = BankAccount::query()->where('uuid', $data['bank_account_uuid'])->value('id');
            if (! $id) {
                throw ValidationException::withMessages([
                    'bank_account_uuid' => ['The selected bank account does not exist.'],
                ]);
            }

            return (int) $id;
        }

        return null;
    }

    private function expenseCategoryFrom(array $data): ExpenseCategory
    {
        $category = null;
        if (isset($data['expense_category_id'])) {
            $category = ExpenseCategory::query()->find($data['expense_category_id']);
        }

        if (! $category && isset($data['expense_category_code'])) {
            $category = ExpenseCategory::query()->where('code', $data['expense_category_code'])->first();
        }

        if (! $category) {
            throw ValidationException::withMessages([
                'expense_category_id' => ['An expense category is required.'],
            ]);
        }

        return $category;
    }

    private function normalizedItems(array $items): array
    {
        $serviceIds = collect($items)
            ->pluck('service_id')
            ->filter()
            ->unique()
            ->values();
        $services = $serviceIds->isEmpty()
            ? collect()
            : ServiceCatalogItem::query()->with('pricingRules')->whereIn('id', $serviceIds)->get()->keyBy('id');

        return array_map(function (array $item) use ($services): array {
            $quantity = $this->positiveDecimal($item['quantity'], 'items.*.quantity');
            $unitPrice = $this->nonNegativeMoney($item['unit_price'], 'items.*.unit_price');
            $discount = $this->nonNegativeMoney($item['discount_value'] ?? 0, 'items.*.discount_value');
            $tax = $this->nonNegativeMoney($item['tax_value'] ?? 0, 'items.*.tax_value');
            $lineSubtotal = $this->lineSubtotal($quantity, $unitPrice);
            $service = isset($item['service_id']) ? $services->get((int) $item['service_id']) : null;

            if ($service && $this->moneyCents($unitPrice) === 0) {
                throw ValidationException::withMessages([
                    'items.*.unit_price' => ['The selected service has no price. Set a service price before creating the invoice.'],
                ]);
            }

            if ($this->moneyCents($discount) > $this->moneyCents($lineSubtotal)) {
                throw ValidationException::withMessages([
                    'items.*.discount_value' => ['Line discount cannot exceed the line subtotal.'],
                ]);
            }

            $lineTotal = $this->fromCents($this->moneyCents($lineSubtotal) - $this->moneyCents($discount) + $this->moneyCents($tax));

            return [
                ...Arr::only($item, ['uuid', 'service_id', 'treatment_plan_item_id', 'visit_id', 'visit_uuid', 'clinical_lab_case_id', 'clinical_lab_case_uuid', 'tooth_number', 'surface', 'description']),
                'quantity' => $quantity,
                'unit_price' => $unitPrice,
                'catalog_unit_price' => $service
                    ? $this->money((float) $service->default_unit_price)
                    : null,
                'price_override_reason' => $this->nullableTrimmedString($item['price_override_reason'] ?? null),
                'discount_value' => $discount,
                'tax_value' => $tax,
                'total' => $this->money($lineTotal),
            ];
        }, $items);
    }

    private function isAllowedCatalogPrice(float $unitPrice, ?float $catalogPrice): bool
    {
        return $catalogPrice !== null
            && $this->moneyCents($unitPrice) === $this->moneyCents($catalogPrice);
    }

    private function applyVisitToItems(array $items, ?Visit $invoiceVisit, Patient $patient, ?User $actor): array
    {
        return array_map(function (array $item) use ($invoiceVisit, $patient, $actor): array {
            $visit = $this->visitFrom($item, $patient) ?? $invoiceVisit;
            if ($visit) {
                $item['visit_id'] = $visit->id;
            }
            $item['clinical_lab_case_id'] = $this->clinicalLabCaseIdForItem($item, $visit, $patient);
            $item = $this->applyCatalogPricePolicy($item, $visit, $actor);

            return $item;
        }, $items);
    }

    private function applyCatalogPricePolicy(array $item, ?Visit $visit, ?User $actor): array
    {
        if (empty($item['service_id'])) {
            return $item;
        }

        $service = ServiceCatalogItem::query()
            ->with('pricingRules')
            ->find((int) $item['service_id']);
        if (! $service) {
            return $item;
        }

        $catalogPrice = $this->catalogPriceForInvoiceItem($service, $item, $visit);
        $item['catalog_unit_price'] = $this->money($catalogPrice);

        if ($this->isAllowedCatalogPrice((float) $item['unit_price'], $catalogPrice)) {
            $item['price_override_reason'] = null;

            return $item;
        }

        if (! $this->billingBool('allow_invoice_price_editing', true)) {
            throw ValidationException::withMessages([
                'items.*.unit_price' => ['Invoice price editing is disabled by billing settings.'],
            ]);
        }

        if (! ($actor?->hasPermission(PermissionKey::FINANCE_PRICES_OVERRIDE) ?? false)) {
            throw ValidationException::withMessages([
                'items.*.unit_price' => ['You do not have permission to override catalog service prices.'],
            ]);
        }

        return $item;
    }

    private function catalogPriceForInvoiceItem(ServiceCatalogItem $service, array $item, ?Visit $visit): float
    {
        $visitTooth = $this->visitToothForInvoiceItem($item, $visit);
        $context = [
            'tooth_type' => $this->toothTypeFromNumber((string) ($item['tooth_number'] ?? $visitTooth?->tooth_number ?? '')),
            'surface_count' => $visitTooth?->surface_count ?? $this->surfaceCountFrom($item['surface'] ?? $visitTooth?->surface ?? null),
            'severity' => $visitTooth?->severity,
            'doctor_id' => $visit?->doctor_id,
            'branch_id' => $visit?->branch_id,
            'material_type' => $visitTooth?->material_type
                ? mb_strtolower(trim((string) $visitTooth->material_type))
                : null,
        ];

        $best = $service->pricingRules
            ->filter(fn ($rule): bool => $rule->is_active && $this->pricingRuleMatches($rule, $context))
            ->sort(fn ($a, $b): int => [
                $this->pricingRuleSpecificity($b),
                (int) $b->priority,
                (int) $b->id,
            ] <=> [
                $this->pricingRuleSpecificity($a),
                (int) $a->priority,
                (int) $a->id,
            ])
            ->first();

        return (float) ($best?->unit_price ?? $visitTooth?->proposed_unit_price ?? $service->default_unit_price);
    }

    private function visitToothForInvoiceItem(array $item, ?Visit $visit): ?object
    {
        if (! $visit || empty($item['service_id'])) {
            return null;
        }

        $visit->loadMissing('teeth');

        return $visit->teeth
            ->first(function ($tooth) use ($item): bool {
                if (! empty($item['treatment_plan_item_id'])) {
                    return (int) $tooth->treatment_plan_item_id === (int) $item['treatment_plan_item_id'];
                }
                if ((int) $tooth->service_id !== (int) $item['service_id']) {
                    return false;
                }
                if (! empty($item['tooth_number']) && (string) $tooth->tooth_number !== (string) $item['tooth_number']) {
                    return false;
                }
                if (! empty($item['surface']) && $tooth->surface && (string) $tooth->surface !== (string) $item['surface']) {
                    return false;
                }

                return true;
            });
    }

    private function pricingRuleMatches(object $rule, array $context): bool
    {
        if ($rule->tooth_type && $rule->tooth_type !== 'general' && $rule->tooth_type !== $context['tooth_type']) {
            return false;
        }
        foreach (['surface_count', 'severity', 'doctor_id', 'branch_id'] as $field) {
            if ($rule->{$field} !== null && (string) $rule->{$field} !== (string) ($context[$field] ?? '')) {
                return false;
            }
        }
        if ($rule->material_type && mb_strtolower((string) $rule->material_type) !== ($context['material_type'] ?? null)) {
            return false;
        }

        return true;
    }

    private function pricingRuleSpecificity(object $rule): int
    {
        $score = 0;
        foreach (['surface_count', 'severity', 'doctor_id', 'branch_id', 'material_type'] as $field) {
            if ($rule->{$field} !== null && $rule->{$field} !== '') {
                $score++;
            }
        }
        if ($rule->tooth_type && $rule->tooth_type !== 'general') {
            $score++;
        }

        return $score;
    }

    private function toothTypeFromNumber(string $toothNumber): string
    {
        $number = preg_replace('/\D/', '', $toothNumber) ?: '';
        if ($number === '') {
            return 'general';
        }

        $position = (int) substr($number, -1);
        if (in_array($position, [1, 2, 3], true)) {
            return 'anterior';
        }
        if (in_array($position, [4, 5], true)) {
            return ((int) $number >= 50 && (int) $number <= 85) ? 'molar' : 'premolar';
        }
        if (in_array($position, [6, 7, 8], true)) {
            return 'molar';
        }

        return 'general';
    }

    private function surfaceCountFrom(mixed $surface): ?int
    {
        if ($surface === null || trim((string) $surface) === '') {
            return null;
        }

        $parts = preg_split('/[,\s+]+/', trim((string) $surface), -1, PREG_SPLIT_NO_EMPTY);

        return $parts === false || $parts === [] ? 1 : count(array_unique($parts));
    }

    private function clinicalLabCaseIdForItem(array $item, ?Visit $visit, Patient $patient): ?int
    {
        $case = null;
        if (! empty($item['clinical_lab_case_id'])) {
            $case = ClinicalLabCase::query()->with('service')->find((int) $item['clinical_lab_case_id']);
        }

        if (! $case && ! empty($item['clinical_lab_case_uuid'])) {
            $case = ClinicalLabCase::query()
                ->with('service')
                ->where('uuid', $item['clinical_lab_case_uuid'])
                ->first();
        }

        if ($case) {
            $this->ensureLabCaseMatchesInvoiceItem($case, $item, $visit, $patient);

            return $case->id;
        }

        if (empty($item['service_id']) || ! $visit) {
            return null;
        }

        $service = ServiceCatalogItem::query()->find((int) $item['service_id']);
        if (! $service?->requires_lab_work) {
            return null;
        }

        $caseId = ClinicalLabCase::query()
            ->where('patient_id', $patient->id)
            ->where('visit_id', $visit->id)
            ->where('service_id', $service->id)
            ->whereNotIn('status', ['cancelled'])
            ->when(! empty($item['treatment_plan_item_id']), function ($query) use ($item): void {
                $query->where(function ($nested) use ($item): void {
                    $nested->whereNull('treatment_plan_item_id')
                        ->orWhere('treatment_plan_item_id', (int) $item['treatment_plan_item_id']);
                });
            })
            ->when(! empty($item['tooth_number']), function ($query) use ($item): void {
                $toothNumber = (string) $item['tooth_number'];
                $query->where(function ($nested) use ($toothNumber): void {
                    $nested->where('tooth_number', $toothNumber)
                        ->orWhereJsonContains('tooth_numbers', $toothNumber);
                });
            })
            ->when(! empty($item['surface']), fn ($query) => $query->where(function ($nested) use ($item): void {
                $nested->whereNull('surface')->orWhere('surface', $item['surface']);
            }))
            ->latest()
            ->value('id');

        if (! $caseId) {
            throw ValidationException::withMessages([
                'items.*.clinical_lab_case_id' => ['Lab work services require a linked clinical lab case before invoicing.'],
            ]);
        }

        return (int) $caseId;
    }

    private function ensureLabCaseMatchesInvoiceItem(ClinicalLabCase $case, array $item, ?Visit $visit, Patient $patient): void
    {
        if ($case->status === 'cancelled') {
            throw ValidationException::withMessages([
                'items.*.clinical_lab_case_id' => ['The selected lab case is cancelled.'],
            ]);
        }

        if ((int) $case->patient_id !== (int) $patient->id) {
            throw ValidationException::withMessages([
                'items.*.clinical_lab_case_id' => ['The selected lab case belongs to a different patient.'],
            ]);
        }

        if ($visit && $case->visit_id && (int) $case->visit_id !== (int) $visit->id) {
            throw ValidationException::withMessages([
                'items.*.clinical_lab_case_id' => ['The selected lab case belongs to a different visit.'],
            ]);
        }

        if (! empty($item['service_id']) && $case->service_id && (int) $case->service_id !== (int) $item['service_id']) {
            throw ValidationException::withMessages([
                'items.*.clinical_lab_case_id' => ['The selected lab case service does not match the invoice item service.'],
            ]);
        }

        if (! empty($item['treatment_plan_item_id']) && $case->treatment_plan_item_id && (int) $case->treatment_plan_item_id !== (int) $item['treatment_plan_item_id']) {
            throw ValidationException::withMessages([
                'items.*.clinical_lab_case_id' => ['The selected lab case belongs to a different treatment plan item.'],
            ]);
        }

        if (! empty($item['tooth_number']) && ! $this->labCaseContainsTooth($case, (string) $item['tooth_number'])) {
            throw ValidationException::withMessages([
                'items.*.clinical_lab_case_id' => ['The selected lab case is not linked to this tooth.'],
            ]);
        }

        if (! empty($item['surface']) && $case->surface && (string) $case->surface !== (string) $item['surface']) {
            throw ValidationException::withMessages([
                'items.*.clinical_lab_case_id' => ['The selected lab case surface does not match this invoice item.'],
            ]);
        }
    }

    private function labCaseContainsTooth(ClinicalLabCase $case, string $toothNumber): bool
    {
        if ($case->tooth_number && (string) $case->tooth_number === $toothNumber) {
            return true;
        }

        return in_array($toothNumber, array_map('strval', $case->tooth_numbers ?? []), true);
    }

    private function invoiceTotals(array $items, array $data): array
    {
        $subtotal = $this->sumCents(array_map(fn (array $item): float => $this->lineSubtotal($item['quantity'], $item['unit_price']), $items));
        $lineTotal = $this->sumCents(array_column($items, 'total'));
        $invoiceDiscount = $this->discountAmount(
            $subtotal,
            $data['discount_type'] ?? null,
            $this->nonNegativeMoney($data['discount_value'] ?? 0, 'discount_value'),
        );
        $invoiceTax = $this->nonNegativeMoney($data['tax_value'] ?? 0, 'tax_value');
        $totalCents = $this->moneyCents($lineTotal) - $this->moneyCents($invoiceDiscount) + $this->moneyCents($invoiceTax);

        if ($totalCents < 0) {
            throw ValidationException::withMessages([
                'discount_value' => ['Invoice discount cannot make the invoice total negative.'],
            ]);
        }

        return [
            'subtotal' => $subtotal,
            'total' => $this->fromCents($totalCents),
        ];
    }

    private function syncInvoiceItems(Invoice $invoice, array $items, ?User $actor): void
    {
        $invoice->items()->delete();
        foreach ($items as $item) {
            $created = $invoice->items()->create($item);
            if (
                $created->catalog_unit_price !== null &&
                $this->moneyCents($created->unit_price) !== $this->moneyCents($created->catalog_unit_price)
            ) {
                $this->record('invoice_items.price_overridden', $created, $actor, [
                    'invoice_id' => $invoice->id,
                    'invoice_uuid' => $invoice->uuid,
                    'service_id' => $created->service_id,
                    'catalog_unit_price' => $this->money($created->catalog_unit_price),
                    'unit_price' => $this->money($created->unit_price),
                    'reason' => $created->price_override_reason,
                ]);
            }
        }
    }

    private function refreshInvoicePaymentStatus(Invoice $invoice): void
    {
        $paid = $this->fromCents(max(0, $this->moneyCents($invoice->payments()->sum('amount'))));
        $remaining = $this->fromCents(max(0, $this->moneyCents($invoice->total) - $this->moneyCents($paid)));
        $status = $invoice->status;

        if (! in_array($status, ['cancelled', 'refunded'], true)) {
            $status = $this->statusFromPaymentTotals((float) $invoice->total, $paid);
        }

        $invoice->forceFill([
            'paid_amount' => $paid,
            'remaining_amount' => $remaining,
            'status' => $status,
            'sync_version' => $invoice->sync_version + 1,
        ])->save();
    }

    private function moveCashOrBank(?int $cashboxId, ?int $bankAccountId, float $amount): void
    {
        if ($cashboxId) {
            Cashbox::query()->whereKey($cashboxId)->increment('current_balance', $amount);
        }

        if ($bankAccountId) {
            BankAccount::query()->whereKey($bankAccountId)->increment('current_balance', $amount);
        }
    }

    private function recordJournal(
        string $type,
        object $source,
        Carbon $entryDate,
        string $description,
        ?User $actor,
        array $lines,
    ): void {
        $this->accountingPeriodService->assertOpenFor($entryDate, 'record journal entry');

        $entry = JournalEntry::query()->create([
            'entry_number' => $this->journalNumber(),
            'type' => $type,
            'entry_date' => $entryDate,
            'description' => $description,
            'source_type' => $source::class,
            'source_id' => $source->id,
            'created_by' => $actor?->id,
        ]);

        foreach ($lines as $line) {
            $entry->lines()->create([
                'account_code' => $line['account_code'],
                'account_name' => $line['account_name'],
                'debit' => $this->money($line['debit']),
                'credit' => $this->money($line['credit']),
                'memo' => $line['memo'] ?? null,
            ]);
        }
    }

    private function recordInvoiceJournal(Invoice $invoice, string $type, string $description, ?User $actor): void
    {
        $this->recordJournal(
            type: $type,
            source: $invoice,
            entryDate: $invoice->invoice_date,
            description: $description,
            actor: $actor,
            lines: [
                ['account_code' => '1100', 'account_name' => 'Accounts receivable', 'debit' => $invoice->total, 'credit' => 0],
                ['account_code' => '4100', 'account_name' => 'Clinical revenue', 'debit' => 0, 'credit' => $invoice->total],
            ],
        );
    }

    private function recordInvoiceReversalJournal(Invoice $invoice, string $type, string $description, ?User $actor): void
    {
        $this->recordJournal(
            type: $type,
            source: $invoice,
            entryDate: now(),
            description: $description,
            actor: $actor,
            lines: [
                ['account_code' => '4100', 'account_name' => 'Clinical revenue', 'debit' => $invoice->total, 'credit' => 0],
                ['account_code' => '1100', 'account_name' => 'Accounts receivable', 'debit' => 0, 'credit' => $invoice->total],
            ],
        );
    }

    private function recordPaymentAdjustmentJournal(
        Payment $payment,
        string $type,
        string $description,
        ?User $actor,
        ?int $oldCashboxId,
        ?int $oldBankAccountId,
        float $oldAmount,
        ?int $newCashboxId,
        ?int $newBankAccountId,
        float $newAmount,
    ): void {
        $lines = [
            ...$this->paymentMovementLines($oldCashboxId, $oldBankAccountId, $oldAmount, reverse: true),
            ...$this->paymentMovementLines($newCashboxId, $newBankAccountId, $newAmount, reverse: false),
        ];

        if ($lines === []) {
            return;
        }

        $this->recordJournal(
            type: $type,
            source: $payment,
            entryDate: now(),
            description: $description,
            actor: $actor,
            lines: $lines,
        );
    }

    private function paymentMovementLines(?int $cashboxId, ?int $bankAccountId, float $amount, bool $reverse): array
    {
        if (abs($amount) <= 0.009) {
            return [];
        }

        $effective = $reverse ? -1 * $amount : $amount;
        $assetAccount = $bankAccountId ? 'Bank' : 'Cashbox';
        $assetCode = $bankAccountId ? '1020' : '1010';
        $value = abs($effective);

        if ($effective > 0) {
            return [
                ['account_code' => $assetCode, 'account_name' => $assetAccount, 'debit' => $value, 'credit' => 0],
                ['account_code' => '1100', 'account_name' => 'Accounts receivable', 'debit' => 0, 'credit' => $value],
            ];
        }

        return [
            ['account_code' => '1100', 'account_name' => 'Accounts receivable', 'debit' => $value, 'credit' => 0],
            ['account_code' => $assetCode, 'account_name' => $assetAccount, 'debit' => 0, 'credit' => $value],
        ];
    }

    private function authorizeDiscount(array $data, ?User $actor): void
    {
        $hasDiscount = (float) ($data['discount_value'] ?? 0) > 0 ||
            collect($data['items'] ?? [])->contains(fn (array $item): bool => (float) ($item['discount_value'] ?? 0) > 0);

        if (! $hasDiscount || ($actor?->hasPermission(PermissionKey::FINANCE_DISCOUNTS_APPLY) ?? false)) {
            return;
        }

        $maxPercent = $this->billingNumber('max_discount_percent_without_manager', 0);
        if ($this->maxRequestedDiscountPercent($data) <= $maxPercent + 0.0001) {
            return;
        }

        if ($hasDiscount) {
            throw new AuthorizationException('You do not have permission to apply financial discounts.');
        }
    }

    private function maxRequestedDiscountPercent(array $data): float
    {
        $max = 0.0;
        $subtotal = 0.0;

        foreach ($data['items'] ?? [] as $item) {
            $lineSubtotal = max(0.0, (float) ($item['quantity'] ?? 1) * (float) ($item['unit_price'] ?? 0));
            $subtotal += $lineSubtotal;
            $lineDiscount = (float) ($item['discount_value'] ?? 0);
            if ($lineSubtotal > 0 && $lineDiscount > 0) {
                $max = max($max, $lineDiscount / $lineSubtotal * 100);
            }
        }

        $invoiceDiscount = (float) ($data['discount_value'] ?? 0);
        if ($invoiceDiscount > 0) {
            $max = max($max, ($data['discount_type'] ?? null) === 'percentage'
                ? $invoiceDiscount
                : ($subtotal > 0 ? $invoiceDiscount / $subtotal * 100 : 100));
        }

        return $max;
    }

    private function invoiceFinancialMutationRequested(array $data): bool
    {
        return Arr::hasAny($data, [
            'patient_id',
            'patient_uuid',
            'doctor_id',
            'doctor_uuid',
            'branch_id',
            'invoice_date',
            'discount_type',
            'discount_value',
            'tax_value',
            'items',
        ]);
    }

    private function discountAmount(float $subtotal, ?string $discountType, float $discountValue): float
    {
        if ($discountType === 'percentage') {
            if ($discountValue > 100) {
                throw ValidationException::withMessages([
                    'discount_value' => ['Percentage discount cannot exceed 100%.'],
                ]);
            }

            return $this->fromCents((int) round($this->moneyCents($subtotal) * $discountValue / 100));
        }

        if ($discountType === 'fixed') {
            if ($this->moneyCents($discountValue) > $this->moneyCents($subtotal)) {
                throw ValidationException::withMessages([
                    'discount_value' => ['Invoice discount cannot exceed the invoice subtotal.'],
                ]);
            }

            return $this->money($discountValue);
        }

        return 0;
    }

    private function invoiceNumber(): string
    {
        return $this->nextUnusedDocumentNumber(
            'INV',
            fn (string $number): bool => Invoice::query()->withTrashed()->where('invoice_number', $number)->exists(),
        );
    }

    private function receiptNumber(): string
    {
        return $this->nextUnusedDocumentNumber(
            'RCT',
            fn (string $number): bool => Payment::query()->withTrashed()->where('reference_number', $number)->exists(),
        );
    }

    private function refundNumber(): string
    {
        return $this->nextUnusedDocumentNumber(
            'RFND',
            fn (string $number): bool => Payment::query()->withTrashed()->where('reference_number', $number)->exists(),
        );
    }

    private function journalNumber(): string
    {
        return $this->nextUnusedDocumentNumber(
            'JE',
            fn (string $number): bool => JournalEntry::query()->where('entry_number', $number)->exists(),
        );
    }

    private function nextUnusedDocumentNumber(string $prefix, callable $exists): string
    {
        do {
            $number = $this->documentNumberService->next($prefix);
        } while ($exists($number));

        return $number;
    }

    private function money(mixed $value): float
    {
        return $this->fromCents($this->moneyCents($value));
    }

    private function nonNegativeMoney(mixed $value, string $field): float
    {
        $amount = $this->money($value);
        if ($this->moneyCents($amount) < 0) {
            throw ValidationException::withMessages([
                $field => ['The amount cannot be negative.'],
            ]);
        }

        return $amount;
    }

    private function positiveMoney(mixed $value, string $field): float
    {
        $amount = $this->money($value);
        if ($this->moneyCents($amount) <= 0) {
            throw ValidationException::withMessages([
                $field => ['The amount must be greater than zero.'],
            ]);
        }

        return $amount;
    }

    private function positiveDecimal(mixed $value, string $field): float
    {
        $amount = (float) $value;
        if ($amount <= 0) {
            throw ValidationException::withMessages([
                $field => ['The value must be greater than zero.'],
            ]);
        }

        return round($amount, 4);
    }

    private function nullableTrimmedString(mixed $value): ?string
    {
        if ($value === null) {
            return null;
        }

        $text = trim((string) $value);

        return $text === '' ? null : $text;
    }

    private function lineSubtotal(float $quantity, float $unitPrice): float
    {
        return $this->fromCents((int) round($quantity * $this->moneyCents($unitPrice)));
    }

    private function sumCents(array $amounts): float
    {
        return $this->fromCents(array_sum(array_map(fn (mixed $amount): int => $this->moneyCents($amount), $amounts)));
    }

    private function moneyCents(mixed $value): int
    {
        $raw = ((float) $value) * 100;
        if ($raw < 0) {
            return (int) round($raw);
        }

        return match ($this->billingString('price_rounding_method', 'standard')) {
            'up' => (int) ceil($raw - 0.0000001),
            'down' => (int) floor($raw + 0.0000001),
            default => (int) round($raw),
        };
    }

    private function fromCents(int $cents): float
    {
        return round($cents / 100, 2);
    }

    private function billingString(string $key, string $default): string
    {
        return (string) $this->settingsService->value('billing', $key, $default);
    }

    private function billingNumber(string $key, float $default): float
    {
        return (float) $this->settingsService->value('billing', $key, $default);
    }

    private function billingBool(string $key, bool $default): bool
    {
        $value = $this->settingsService->value('billing', $key, $default);

        return is_bool($value) ? $value : filter_var($value, FILTER_VALIDATE_BOOLEAN);
    }

    private function statusFromPaymentTotals(float $total, float $paid): string
    {
        $totalCents = $this->moneyCents($total);
        $paidCents = $this->moneyCents($paid);
        $remainingCents = max(0, $totalCents - $paidCents);

        return match (true) {
            $remainingCents <= 0 => 'paid',
            $paidCents > 0 => 'partially_paid',
            default => 'unpaid',
        };
    }

    private function ensureSingleSettlementAccount(?int $cashboxId, ?int $bankAccountId): void
    {
        if ($cashboxId && $bankAccountId) {
            throw ValidationException::withMessages([
                'cashbox_id' => ['Select either a cashbox or a bank account, not both.'],
                'bank_account_id' => ['Select either a cashbox or a bank account, not both.'],
            ]);
        }
    }

    private function ensurePaymentAmountAllowed(?Invoice $invoice, float $amount, ?Payment $existingPayment = null): void
    {
        if (! $invoice) {
            return;
        }

        $paidCents = $this->moneyCents($invoice->payments()
            ->when($existingPayment, fn ($query) => $query->whereKeyNot($existingPayment->id))
            ->sum('amount'));
        $remainingCents = max(0, $this->moneyCents($invoice->total) - $paidCents);

        if ($this->moneyCents($amount) > $remainingCents) {
            throw ValidationException::withMessages([
                'amount' => ['Payment amount cannot exceed the remaining invoice balance.'],
            ]);
        }
    }

    private function financialSnapshot(object $model): array
    {
        if ($model instanceof Invoice) {
            return [
                'uuid' => $model->uuid,
                'invoice_number' => $model->invoice_number,
                'patient_id' => $model->patient_id,
                'visit_id' => $model->visit_id,
                'invoice_date' => $model->invoice_date?->toISOString(),
                'due_date' => $model->due_date?->toISOString(),
                'subtotal' => $this->money($model->subtotal),
                'discount_type' => $model->discount_type,
                'discount_value' => $this->money($model->discount_value),
                'tax_value' => $this->money($model->tax_value),
                'total' => $this->money($model->total),
                'paid_amount' => $this->money($model->paid_amount),
                'remaining_amount' => $this->money($model->remaining_amount),
                'status' => $model->status,
                'sync_version' => $model->sync_version,
                'deleted_at' => $model->deleted_at?->toISOString(),
            ];
        }

        if ($model instanceof Payment) {
            return [
                'uuid' => $model->uuid,
                'patient_id' => $model->patient_id,
                'invoice_id' => $model->invoice_id,
                'cashbox_id' => $model->cashbox_id,
                'bank_account_id' => $model->bank_account_id,
                'amount' => $this->money($model->amount),
                'is_refund' => (bool) $model->is_refund,
                'refunded_payment_id' => $model->refunded_payment_id,
                'payment_method' => $model->payment_method,
                'payment_date' => $model->payment_date?->toISOString(),
                'reference_number' => $model->reference_number,
                'sync_version' => $model->sync_version,
                'deleted_at' => $model->deleted_at?->toISOString(),
            ];
        }

        return [];
    }

    private function record(string $event, object $model, ?User $actor, array $properties = []): void
    {
        $this->auditLogService->record(
            new AuditEvent($event, $model::class, (string) $model->id, [
                'action' => $event,
                'sync_version' => $model->sync_version ?? null,
                ...$properties,
            ]),
            $actor,
        );
    }
}
