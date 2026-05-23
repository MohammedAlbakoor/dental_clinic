<?php

namespace Tests\Feature;

use App\Models\AccountingPeriod;
use App\Models\AuditLog;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\User;
use App\Services\Accounting\AccountingPeriodService;
use App\Services\Accounting\AccountingService;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class AccountingPeriodPolicyTest extends TestCase
{
    use RefreshDatabase;

    protected function tearDown(): void
    {
        Carbon::setTestNow();

        parent::tearDown();
    }

    public function test_admin_seed_has_accounting_period_management_permission(): void
    {
        $this->seed();

        $this->assertTrue($this->admin()->hasPermission(PermissionKey::ACCOUNTING_PERIODS_MANAGE));
    }

    public function test_closed_period_prevents_invoice_updates(): void
    {
        Carbon::setTestNow('2026-02-15 09:00:00');
        $this->seed();

        $accounting = app(AccountingService::class);
        $admin = $this->admin();
        $patient = $this->patient('PERIOD-INV-001');
        $invoice = $accounting->createInvoice([
            'patient_id' => $patient->id,
            'invoice_date' => '2026-01-10',
            'items' => [['description' => 'Closed period filling', 'quantity' => 1, 'unit_price' => 120]],
        ], $admin);
        $this->closedPeriod('January 2026', '2026-01-01', '2026-01-31');

        try {
            $accounting->updateInvoice($invoice, ['notes' => 'Should be blocked'], $admin);
            $this->fail('Invoice updates inside a closed accounting period should be rejected.');
        } catch (ValidationException $exception) {
            $this->assertArrayHasKey('accounting_period', $exception->errors());
        }

        $this->assertSame('', (string) Invoice::query()->findOrFail($invoice->id)->notes);
    }

    public function test_closed_period_prevents_payment_deletion(): void
    {
        Carbon::setTestNow('2026-02-15 09:00:00');
        $this->seed();

        $accounting = app(AccountingService::class);
        $admin = $this->admin();
        $patient = $this->patient('PERIOD-PAY-001');
        $invoice = $accounting->createInvoice([
            'patient_id' => $patient->id,
            'invoice_date' => '2026-01-10',
            'items' => [['description' => 'Closed period crown', 'quantity' => 1, 'unit_price' => 100]],
        ], $admin);
        $payment = $accounting->createPayment([
            'invoice_id' => $invoice->id,
            'patient_id' => $patient->id,
            'payment_date' => '2026-01-12',
            'amount' => 40,
            'payment_method' => 'cash',
        ], $admin);
        $this->closedPeriod('January 2026', '2026-01-01', '2026-01-31');

        try {
            $accounting->deletePayment($payment, $admin, 'Closed period guard');
            $this->fail('Payment deletion inside a closed accounting period should be rejected.');
        } catch (ValidationException $exception) {
            $this->assertArrayHasKey('accounting_period', $exception->errors());
        }

        $this->assertSame(1, Payment::query()->whereKey($payment->id)->count());
    }

    public function test_adjustment_journal_is_allowed_when_dated_in_open_period(): void
    {
        Carbon::setTestNow('2026-02-15 09:00:00');
        $this->seed();
        $this->closedPeriod('January 2026', '2026-01-01', '2026-01-31');

        $entry = app(AccountingService::class)->createAdjustmentJournal([
            'entry_date' => '2026-02-05',
            'description' => 'Open period adjustment',
            'lines' => [
                ['account_code' => '1100', 'account_name' => 'Accounts receivable', 'debit' => 25, 'credit' => 0],
                ['account_code' => '4100', 'account_name' => 'Clinical revenue', 'debit' => 0, 'credit' => 25],
            ],
        ], $this->admin());

        $this->assertSame('adjustment', $entry->type);
        $this->assertSame(25.0, (float) $entry->lines->sum('debit'));
        $this->assertSame(25.0, (float) $entry->lines->sum('credit'));
    }

    public function test_closing_and_reopening_period_records_audit_log(): void
    {
        $this->seed();

        $admin = $this->admin();
        $period = AccountingPeriod::query()->create([
            'name' => 'Audit period',
            'starts_on' => '2026-03-01',
            'ends_on' => '2026-03-31',
            'status' => AccountingPeriod::STATUS_OPEN,
        ]);

        $service = app(AccountingPeriodService::class);
        $service->close($period, $admin, 'Month closed');
        $service->reopen($period->refresh(), $admin, 'Correction needed');

        $this->assertDatabaseHas('audit_logs', [
            'event' => 'accounting_periods.closed',
            'auditable_type' => AccountingPeriod::class,
            'auditable_id' => (string) $period->id,
            'actor_id' => $admin->id,
        ]);
        $this->assertDatabaseHas('audit_logs', [
            'event' => 'accounting_periods.reopened',
            'auditable_type' => AccountingPeriod::class,
            'auditable_id' => (string) $period->id,
            'actor_id' => $admin->id,
        ]);
        $this->assertSame(2, AuditLog::query()
            ->where('auditable_type', AccountingPeriod::class)
            ->where('auditable_id', (string) $period->id)
            ->whereIn('event', ['accounting_periods.closed', 'accounting_periods.reopened'])
            ->count());
    }

    private function admin(): User
    {
        return User::query()->where('email', 'admin@example.com')->firstOrFail();
    }

    private function patient(string $fileNumber): Patient
    {
        return Patient::query()->create([
            'file_number' => $fileNumber,
            'full_name' => 'Period Patient '.$fileNumber,
            'phone' => '+9665'.substr(preg_replace('/\D/', '', $fileNumber), -8),
            'status' => 'active',
        ]);
    }

    private function closedPeriod(string $name, string $startsOn, string $endsOn): AccountingPeriod
    {
        return AccountingPeriod::query()->create([
            'name' => $name,
            'starts_on' => $startsOn,
            'ends_on' => $endsOn,
            'status' => AccountingPeriod::STATUS_CLOSED,
            'closed_at' => now(),
        ]);
    }
}
