<?php

namespace Tests\Feature;

use App\Models\Invoice;
use App\Models\Patient;
use App\Models\ServiceCatalogItem;
use App\Models\TreatmentPlan;
use App\Models\User;
use App\Models\Visit;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LegacyTreatmentCodeMigrationTest extends TestCase
{
    use RefreshDatabase;

    public function test_legacy_treatment_code_migration_links_exact_catalog_matches_only_when_applied(): void
    {
        $patient = Patient::query()->create([
            'file_number' => 'LEGACY-P-001',
            'full_name' => 'Legacy Patient',
            'phone' => '+966500009901',
        ]);

        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 7,
            'branch_id' => 1,
            'visit_date' => now(),
            'status' => 'draft',
            'sync_version' => 1,
        ]);

        $plan = TreatmentPlan::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 7,
            'branch_id' => 1,
            'title' => 'Legacy plan',
            'status' => 'draft',
            'approval_status' => 'draft',
            'sync_version' => 1,
        ]);

        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'visit_id' => $visit->id,
            'doctor_id' => 7,
            'branch_id' => 1,
            'invoice_number' => 'LEGACY-INV-001',
            'invoice_date' => now(),
            'subtotal' => 75,
            'discount_value' => 0,
            'tax_value' => 0,
            'total' => 75,
            'paid_amount' => 0,
            'remaining_amount' => 75,
            'status' => 'unpaid',
            'sync_version' => 1,
        ]);

        $rootCanal = ServiceCatalogItem::query()->create([
            'code' => 'root_canal',
            'name' => 'Root canal',
            'category' => 'endodontics',
            'default_unit_price' => 350,
            'currency' => 'SAR',
        ]);
        $filling = ServiceCatalogItem::query()->create([
            'code' => 'filling',
            'name' => 'Filling',
            'category' => 'restorative',
            'default_unit_price' => 120,
            'currency' => 'SAR',
        ]);

        DB::table('visit_teeth')->insert([
            [
                'visit_id' => $visit->id,
                'tooth_number' => '16',
                'surface' => 'occlusal',
                'treatment_code' => 'root_canal',
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'visit_id' => $visit->id,
                'tooth_number' => '17',
                'surface' => 'occlusal',
                'treatment_code' => 'unknown_legacy_code',
                'created_at' => now(),
                'updated_at' => now(),
            ],
        ]);

        DB::table('treatment_plan_items')->insert([
            'uuid' => (string) str()->uuid(),
            'treatment_plan_id' => $plan->id,
            'patient_id' => $patient->id,
            'tooth_number' => '24',
            'treatment_code' => 'filling',
            'description' => 'Legacy filling',
            'quantity' => 1,
            'unit_price' => 0,
            'discount_value' => 0,
            'tax_value' => 0,
            'estimated_total' => 0,
            'sync_version' => 1,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        DB::table('invoice_items')->insert([
            'uuid' => (string) str()->uuid(),
            'invoice_id' => $invoice->id,
            'description' => 'Root canal',
            'quantity' => 1,
            'unit_price' => 75,
            'discount_value' => 0,
            'tax_value' => 0,
            'total' => 75,
            'sync_version' => 1,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $dryRunExit = Artisan::call('services:migrate-legacy-treatment-codes');

        $this->assertSame(0, $dryRunExit);
        $this->assertStringContainsString('DRY_RUN_NO_CHANGES', Artisan::output());
        $this->assertDatabaseHas('visit_teeth', [
            'visit_id' => $visit->id,
            'tooth_number' => '16',
            'service_id' => null,
            'treatment_code' => 'root_canal',
        ]);

        $applyExit = Artisan::call('services:migrate-legacy-treatment-codes', ['--apply' => true]);

        $this->assertSame(0, $applyExit);
        $this->assertStringContainsString('APPLIED', Artisan::output());
        $this->assertDatabaseHas('visit_teeth', [
            'visit_id' => $visit->id,
            'tooth_number' => '16',
            'service_id' => $rootCanal->id,
            'treatment_code' => 'root_canal',
        ]);
        $this->assertDatabaseHas('visit_teeth', [
            'visit_id' => $visit->id,
            'tooth_number' => '17',
            'service_id' => null,
            'treatment_code' => 'unknown_legacy_code',
        ]);
        $this->assertDatabaseHas('treatment_plan_items', [
            'treatment_plan_id' => $plan->id,
            'service_id' => $filling->id,
            'treatment_code' => 'filling',
        ]);
        $this->assertDatabaseHas('invoice_items', [
            'invoice_id' => $invoice->id,
            'description' => 'Root canal',
            'service_id' => $rootCanal->id,
        ]);
    }

    public function test_legacy_visit_tooth_keeps_code_and_returns_readable_label_without_catalog_match(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'LEGACY-P-002',
            'full_name' => 'Legacy Label Patient',
            'phone' => '+966500009902',
        ]);

        $visit = Visit::query()->create([
            'patient_id' => $patient->id,
            'doctor_id' => 7,
            'branch_id' => 1,
            'visit_date' => now(),
            'status' => 'draft',
            'sync_version' => 1,
        ]);

        DB::table('visit_teeth')->insert([
            'visit_id' => $visit->id,
            'tooth_number' => '11',
            'surface' => 'mesial',
            'treatment_code' => 'root_canal',
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        $this->getJson("/api/visits/{$visit->uuid}")
            ->assertOk()
            ->assertJsonPath('data.teeth.0.treatment_code', 'root_canal')
            ->assertJsonPath('data.teeth.0.treatment_label', 'Root canal')
            ->assertJsonPath('data.teeth.0.service_id', null);
    }
}
