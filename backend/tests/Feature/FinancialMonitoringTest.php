<?php

namespace Tests\Feature;

use App\Models\FinancialMonitorRun;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Tests\TestCase;

class FinancialMonitoringTest extends TestCase
{
    use RefreshDatabase;

    public function test_financial_monitor_returns_zero_issues_for_clean_seeded_database(): void
    {
        $this->seed();

        $exitCode = Artisan::call('finance:monitor');
        $run = FinancialMonitorRun::query()->latest('id')->firstOrFail();

        $this->assertSame(0, $exitCode);
        $this->assertSame('ok', $run->status);
        $this->assertSame(0, $run->total_issues);
        $this->assertStringContainsString('Financial monitor found no issues.', Artisan::output());
    }

    public function test_financial_monitor_detects_mismatches_and_logs_them_without_fixing_data(): void
    {
        $this->seed();
        Log::spy();
        $now = now();

        $patientId = DB::table('patients')->insertGetId([
            'uuid' => (string) Str::uuid(),
            'file_number' => 'MON-P-001',
            'full_name' => 'Monitor Patient',
            'phone' => '500000111',
            'status' => 'active',
            'sync_version' => 1,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        $invoiceId = DB::table('invoices')->insertGetId([
            'uuid' => (string) Str::uuid(),
            'patient_id' => $patientId,
            'invoice_number' => 'MON-INV-001',
            'invoice_date' => $now,
            'subtotal' => 90,
            'discount_value' => 0,
            'tax_value' => 0,
            'total' => 90,
            'paid_amount' => 40,
            'remaining_amount' => 90,
            'status' => 'unpaid',
            'sync_version' => 1,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        DB::table('invoice_items')->insert([
            'invoice_id' => $invoiceId,
            'description' => 'Monitor mismatch item',
            'quantity' => 1,
            'unit_price' => 100,
            'discount_value' => 0,
            'tax_value' => 0,
            'total' => 100,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        DB::table('payments')->insert([
            'uuid' => (string) Str::uuid(),
            'patient_id' => $patientId,
            'invoice_id' => $invoiceId,
            'amount' => 40,
            'is_refund' => false,
            'payment_method' => 'cash',
            'payment_date' => $now,
            'reference_number' => 'MON-PAY-001',
            'sync_version' => 1,
            'created_at' => $now,
            'updated_at' => $now,
        ]);

        $exitCode = Artisan::call('finance:monitor');
        $run = FinancialMonitorRun::query()->latest('id')->firstOrFail();
        $checks = collect($run->checks)->keyBy('name');

        $this->assertSame(0, $exitCode);
        $this->assertSame('degraded', $run->status);
        $this->assertGreaterThanOrEqual(3, $run->total_issues);
        $this->assertSame(1, $checks->get('invoice_total_mismatch')['count']);
        $this->assertSame(1, $checks->get('invoice_remaining_mismatch')['count']);
        $this->assertSame(1, $checks->get('payment_status_mismatch')['count']);
        $this->assertDatabaseHas('invoices', [
            'id' => $invoiceId,
            'total' => 90,
            'paid_amount' => 40,
            'remaining_amount' => 90,
            'status' => 'unpaid',
        ]);
        Log::shouldHaveReceived('warning')->with('financial.monitor.issue_detected', \Mockery::on(
            fn (array $context): bool => ($context['check'] ?? null) === 'invoice_total_mismatch' && ($context['count'] ?? 0) === 1,
        ));
    }

    public function test_latest_financial_monitor_report_endpoint_returns_last_run(): void
    {
        $this->seed();
        Artisan::call('finance:monitor');
        $run = FinancialMonitorRun::query()->latest('id')->firstOrFail();

        Sanctum::actingAs($this->admin());

        $this->getJson('/api/reports/financial-monitor/latest')
            ->assertOk()
            ->assertJsonPath('data.uuid', $run->uuid)
            ->assertJsonPath('data.status', 'ok')
            ->assertJsonPath('data.total_issues', 0);
    }

    private function admin(): User
    {
        return User::query()->where('email', 'admin@example.com')->firstOrFail();
    }
}
