<?php

namespace Tests\Feature;

use App\Models\Branch;
use App\Models\BackupRun;
use App\Models\ClinicalAttachment;
use App\Models\Invoice;
use App\Models\InvoiceAttachment;
use App\Models\Patient;
use App\Models\Permission;
use App\Models\ReportExport;
use App\Models\Role;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AttachmentSecurityTest extends TestCase
{
    use RefreshDatabase;

    public function test_private_storage_is_not_publicly_linked(): void
    {
        $private = str_replace('\\', '/', storage_path('app/private'));

        foreach (config('filesystems.links', []) as $target) {
            $this->assertNotSame($private, str_replace('\\', '/', (string) $target));
        }

        $this->assertFalse(is_link(public_path('private')));
    }

    public function test_clinical_attachment_upload_rejects_dangerous_filename(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-UPLOAD-SEC-001',
            'full_name' => 'Upload Security Patient',
            'phone' => '+966500009201',
        ]);

        $this->post("/api/patients/{$patient->uuid}/clinical-attachments", [
            'type' => 'document',
            'title' => 'Dangerous attachment',
            'file' => UploadedFile::fake()->createWithContent('shell.php.png', base64_decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/p9sAAAAASUVORK5CYII='
            )),
        ], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['file']);

        $this->assertDatabaseMissing('clinical_attachments', [
            'title' => 'Dangerous attachment',
        ]);
    }

    public function test_invoice_attachment_upload_rejects_unsupported_extension(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-UPLOAD-SEC-002',
            'full_name' => 'Invoice Upload Security',
            'phone' => '+966500009202',
        ]);
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'invoice_number' => 'INV-UPLOAD-SEC-001',
            'invoice_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
        ]);

        $this->post("/api/invoices/{$invoice->uuid}/attachments", [
            'title' => 'Executable invoice attachment',
            'file' => UploadedFile::fake()->create('invoice.exe', 4, 'application/x-msdownload'),
        ], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['file']);

        $this->assertDatabaseMissing('invoice_attachments', [
            'title' => 'Executable invoice attachment',
        ]);
    }

    public function test_branch_scoped_user_cannot_download_other_branch_clinical_attachment(): void
    {
        Storage::fake('local');
        $this->seed();

        $north = Branch::query()->create(['name' => 'North Upload Scope', 'code' => 'NORTH-UP']);
        $south = Branch::query()->create(['name' => 'South Upload Scope', 'code' => 'SOUTH-UP']);
        $patient = Patient::query()->create([
            'file_number' => 'P-UPLOAD-SCOPE-001',
            'full_name' => 'Scoped Clinical Attachment',
            'phone' => '+966500009203',
            'branch_id' => $south->id,
        ]);

        Storage::disk('local')->put('clinical_attachments/security/xray.jpg', 'fake-image');
        $attachment = ClinicalAttachment::query()->create([
            'patient_id' => $patient->id,
            'type' => 'xray',
            'title' => 'Other branch xray',
            'original_filename' => 'xray.jpg',
            'stored_filename' => 'xray.jpg',
            'mime_type' => 'image/jpeg',
            'file_size' => 10,
            'storage_disk' => 'local',
            'storage_path' => 'clinical_attachments/security/xray.jpg',
        ]);

        $user = $this->userWithPermissions('Scoped Dental Viewer', [
            PermissionKey::DENTAL_CHART_VIEW,
        ]);
        $user->branches()->sync([$north->id]);
        Sanctum::actingAs($user);

        $this->get("/api/clinical-attachments/{$attachment->uuid}/download")
            ->assertNotFound();
    }

    public function test_branch_scoped_user_cannot_download_other_branch_invoice_attachment(): void
    {
        Storage::fake('local');
        $this->seed();

        $north = Branch::query()->create(['name' => 'North Invoice Scope', 'code' => 'NORTH-IN']);
        $south = Branch::query()->create(['name' => 'South Invoice Scope', 'code' => 'SOUTH-IN']);
        $patient = Patient::query()->create([
            'file_number' => 'P-UPLOAD-SCOPE-002',
            'full_name' => 'Scoped Invoice Attachment',
            'phone' => '+966500009204',
            'branch_id' => $south->id,
        ]);
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'branch_id' => $south->id,
            'invoice_number' => 'INV-UPLOAD-SCOPE-001',
            'invoice_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
        ]);

        Storage::disk('local')->put('invoice_attachments/security/invoice.pdf', '%PDF fake');
        $attachment = InvoiceAttachment::query()->create([
            'invoice_id' => $invoice->id,
            'title' => 'Other branch invoice attachment',
            'original_filename' => 'invoice.pdf',
            'stored_filename' => 'invoice.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 10,
            'storage_disk' => 'local',
            'storage_path' => 'invoice_attachments/security/invoice.pdf',
        ]);

        $user = $this->userWithPermissions('Scoped Invoice Exporter', [
            PermissionKey::FINANCE_INVOICES_EXPORT,
        ]);
        $user->branches()->sync([$north->id]);
        Sanctum::actingAs($user);

        $this->get("/api/invoice-attachments/{$attachment->uuid}/download")
            ->assertNotFound();
    }

    public function test_clinical_attachment_download_rejects_public_disk_and_path_traversal(): void
    {
        Storage::fake('local');
        Storage::fake('public');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-UPLOAD-PATH-001',
            'full_name' => 'Clinical Path Security',
            'phone' => '+966500009205',
        ]);

        $traversal = ClinicalAttachment::query()->create([
            'patient_id' => $patient->id,
            'type' => 'document',
            'title' => 'Traversal clinical attachment',
            'original_filename' => 'secret.txt',
            'stored_filename' => 'secret.txt',
            'mime_type' => 'text/plain',
            'file_size' => 10,
            'storage_disk' => 'local',
            'storage_path' => '../.env',
        ]);
        $public = ClinicalAttachment::query()->create([
            'patient_id' => $patient->id,
            'type' => 'document',
            'title' => 'Public disk clinical attachment',
            'original_filename' => 'xray.jpg',
            'stored_filename' => 'xray.jpg',
            'mime_type' => 'image/jpeg',
            'file_size' => 10,
            'storage_disk' => 'public',
            'storage_path' => 'clinical_attachments/security/xray.jpg',
        ]);

        $this->get("/api/clinical-attachments/{$traversal->uuid}/download")
            ->assertNotFound();
        $this->get("/api/clinical-attachments/{$public->uuid}/download")
            ->assertNotFound();
    }

    public function test_invoice_attachment_download_rejects_path_traversal(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-UPLOAD-PATH-002',
            'full_name' => 'Invoice Path Security',
            'phone' => '+966500009206',
        ]);
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'invoice_number' => 'INV-UPLOAD-PATH-001',
            'invoice_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
        ]);
        $attachment = InvoiceAttachment::query()->create([
            'invoice_id' => $invoice->id,
            'title' => 'Traversal invoice attachment',
            'original_filename' => 'secret.pdf',
            'stored_filename' => 'secret.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 10,
            'storage_disk' => 'local',
            'storage_path' => 'invoice_attachments/../secret.pdf',
        ]);

        $this->get("/api/invoice-attachments/{$attachment->uuid}/download")
            ->assertNotFound();
    }

    public function test_report_export_download_rejects_path_traversal(): void
    {
        Storage::fake('local');
        $this->seed();
        $admin = User::query()->where('email', 'admin@example.com')->firstOrFail();
        Sanctum::actingAs($admin);

        $export = ReportExport::query()->create([
            'report' => 'inventory',
            'format' => 'csv',
            'status' => 'completed',
            'storage_disk' => 'local',
            'storage_path' => '../.env',
            'filename' => 'inventory.csv',
            'mime_type' => 'text/csv',
            'requested_by' => $admin->id,
            'completed_at' => now(),
        ]);

        $this->get("/api/reports/exports/{$export->uuid}/download")
            ->assertNotFound();
    }

    public function test_backup_validation_rejects_path_traversal(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $backup = BackupRun::query()->create([
            'type' => 'manual',
            'status' => 'completed',
            'storage_disk' => 'local',
            'storage_path' => '../backup.json',
            'filename' => 'backup.json',
            'checksum' => hash('sha256', '{}'),
            'size_bytes' => 2,
            'requested_by' => User::query()->where('email', 'admin@example.com')->firstOrFail()->id,
        ]);

        $this->postJson("/api/backups/{$backup->uuid}/validate")
            ->assertOk()
            ->assertJsonPath('data.valid', false)
            ->assertJsonPath('data.error', 'Backup file path is invalid.');
    }

    public function test_backup_attachment_payload_skips_invalid_private_paths(): void
    {
        Storage::fake('local');
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-UPLOAD-BACKUP-001',
            'full_name' => 'Backup Attachment Path Security',
            'phone' => '+966500009207',
        ]);
        ClinicalAttachment::query()->create([
            'patient_id' => $patient->id,
            'type' => 'document',
            'title' => 'Invalid backup attachment',
            'original_filename' => 'secret.txt',
            'stored_filename' => 'secret.txt',
            'mime_type' => 'text/plain',
            'file_size' => 10,
            'storage_disk' => 'local',
            'storage_path' => '../secret.txt',
        ]);

        $backup = $this->postJson('/api/backups', [
            'storage_disk' => 'local',
            'include_attachments' => true,
            'cloud_enabled' => false,
        ])
            ->assertAccepted()
            ->assertJsonPath('data.status', 'completed')
            ->json('data');

        $payload = json_decode(Storage::disk('local')->get($backup['storage_path']), true, 512, JSON_THROW_ON_ERROR);

        $this->assertSame('Invalid private attachment path.', $payload['attachments'][0]['error'] ?? null);
        $this->assertArrayNotHasKey('contents_base64', $payload['attachments'][0]);
    }

    private function userWithPermissions(string $roleName, array $permissionKeys): User
    {
        $role = Role::query()->create(['name' => $roleName]);
        $role->permissions()->sync(
            Permission::query()->whereIn('key', $permissionKeys)->pluck('id')->all(),
        );

        return User::factory()->create(['role_id' => $role->id]);
    }
}
