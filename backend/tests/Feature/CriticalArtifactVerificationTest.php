<?php

namespace Tests\Feature;

use App\Models\ConsentTemplate;
use App\Models\DentalChartItem;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\PatientConsent;
use App\Models\ReportExport;
use App\Models\TreatmentPlan;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CriticalArtifactVerificationTest extends TestCase
{
    use RefreshDatabase;

    public function test_patient_invoice_chart_treatment_and_consent_artifacts_are_non_empty_with_expected_metadata(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'ART-001',
            'full_name' => 'Artifact Patient',
            'phone' => '+966500007001',
            'status' => 'active',
        ]);
        DentalChartItem::query()->create([
            'patient_id' => $patient->id,
            'tooth_number' => '16',
            'dentition_type' => 'permanent',
            'surface' => 'occlusal',
            'condition_code' => 'caries',
            'status' => 'active',
            'severity' => 'medium',
            'color' => '#f97316',
        ]);
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'invoice_number' => 'INV-ART-001',
            'invoice_date' => now(),
            'subtotal' => 250,
            'total' => 250,
            'remaining_amount' => 250,
            'status' => 'unpaid',
        ]);
        $plan = TreatmentPlan::query()->create([
            'patient_id' => $patient->id,
            'plan_number' => 'TP-ART-001',
            'title' => 'Artifact treatment',
            'summary' => 'Artifact summary',
            'status' => 'draft',
            'approval_status' => 'draft',
            'estimated_total' => 250,
        ]);
        $template = ConsentTemplate::query()->create([
            'code' => 'ART-CONSENT',
            'title' => 'Artifact consent',
            'body' => 'Consent body',
            'version' => '1.0',
            'is_active' => true,
        ]);
        $consent = PatientConsent::query()->create([
            'patient_id' => $patient->id,
            'consent_template_id' => $template->id,
            'template_code' => $template->code,
            'template_version' => $template->version,
            'title' => $template->title,
            'body' => $template->body,
            'status' => 'signed',
            'signed_at' => now(),
            'signature_method' => 'typed',
            'signer_name' => 'Artifact Patient',
        ]);

        $this->assertBase64Artifact(
            $this->getJson("/api/invoices/{$invoice->uuid}/pdf")->assertOk()->json('data'),
            'application/pdf',
            'INV-ART-001.pdf',
            '%PDF-',
            ['Tax Invoice', 'فاتورة ضريبية', 'INV-ART-001', 'Artifact Patient', 'SAR'],
        );

        $chart = $this->getJson("/api/patients/{$patient->uuid}/dental-chart/export?format=csv")
            ->assertOk()
            ->assertJsonPath('data.mime_type', 'text/csv')
            ->assertJsonPath('data.filename', "dental-chart-{$patient->uuid}.csv")
            ->json('data');
        $chartContents = base64_decode($chart['content_base64'], true);
        $this->assertIsString($chartContents);
        $this->assertStringContainsString('tooth_number', $chartContents);
        $this->assertStringContainsString('16', $chartContents);

        $this->assertBase64Artifact(
            $this->getJson("/api/treatment-plans/{$plan->uuid}/pdf")->assertOk()->json('data'),
            'application/pdf',
            'TP-ART-001.pdf',
            '%PDF-',
        );

        $this->assertBase64Artifact(
            $this->getJson("/api/patient-consents/{$consent->uuid}/pdf")->assertOk()->json('data'),
            'application/pdf',
            "patient-consent-{$consent->uuid}.pdf",
            '%PDF-',
        );
    }

    public function test_report_xlsx_export_download_has_expected_headers_and_content(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $response = $this->postJson('/api/reports/export', [
            'report' => 'financial',
            'format' => 'xlsx',
            'filters' => ['from' => now()->startOfMonth()->toDateString()],
        ])->assertAccepted();

        $export = ReportExport::query()->where('uuid', $response->json('data.uuid'))->firstOrFail();
        $this->assertSame('completed', $export->status);
        $this->assertNotEmpty($export->storage_path);
        $this->assertGreaterThan(100, $export->size_bytes);
        $this->assertStringEndsWith('.xlsx', $export->filename);

        $download = $this->get("/api/reports/exports/{$export->uuid}/download")
            ->assertOk()
            ->assertHeader('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');

        $this->assertStringContainsString(
            'attachment; filename='.$export->filename,
            $download->headers->get('Content-Disposition') ?? '',
        );
        $contents = $download->streamedContent();
        $this->assertIsString($contents);
        $this->assertStringStartsWith('PK', $contents);
        $this->assertStringContainsString('[Content_Types].xml', $contents);
    }

    /**
     * @param  array<int, string>  $expectedText
     */
    private function assertBase64Artifact(array $artifact, string $mimeType, string $filename, string $prefix, array $expectedText = []): void
    {
        $this->assertSame($mimeType, $artifact['mime_type']);
        $this->assertSame($filename, $artifact['filename']);
        $contents = base64_decode((string) $artifact['content_base64'], true);
        $this->assertIsString($contents);
        $this->assertGreaterThan(100, strlen($contents));
        $this->assertStringStartsWith($prefix, $contents);
        foreach ($expectedText as $text) {
            $this->assertStringContainsString($text, $contents);
        }
    }
}
