<?php

namespace Tests\Feature;

use App\Models\BackupRun;
use App\Models\Cashbox;
use App\Models\ClinicalAttachment;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\Permission;
use App\Models\PortalToken;
use App\Models\Purchase;
use App\Models\Role;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CriticalPermissionNegativeTest extends TestCase
{
    use RefreshDatabase;

    public function test_patient_update_and_delete_are_denied_without_write_permissions(): void
    {
        $this->seed();
        $patient = $this->patient('SEC-PAT-001');
        Sanctum::actingAs($this->userWithPermissions('Patient Viewer', [PermissionKey::PATIENTS_VIEW]));

        $this->putJson("/api/patients/{$patient->uuid}", ['full_name' => 'Tampered'])
            ->assertForbidden()
            ->assertJsonPath('success', false);

        $this->deleteJson("/api/patients/{$patient->uuid}")
            ->assertForbidden()
            ->assertJsonPath('success', false);

        $this->assertDatabaseHas('patients', [
            'uuid' => $patient->uuid,
            'full_name' => 'Security Patient SEC-PAT-001',
            'deleted_at' => null,
        ]);
    }

    public function test_finance_write_refund_and_delete_routes_are_denied_for_read_only_user(): void
    {
        $this->seed();
        $patient = $this->patient('SEC-FIN-001');
        $cashbox = Cashbox::query()->where('name', 'Main Cashbox')->firstOrFail();
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'invoice_number' => 'INV-SEC-001',
            'invoice_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 40,
            'remaining_amount' => 60,
            'status' => 'partially_paid',
        ]);
        $payment = Payment::query()->create([
            'patient_id' => $patient->id,
            'invoice_id' => $invoice->id,
            'cashbox_id' => $cashbox->id,
            'amount' => 40,
            'payment_method' => 'cash',
            'payment_date' => now(),
            'reference_number' => 'RCT-SEC-001',
        ]);
        Sanctum::actingAs($this->userWithPermissions('Finance Viewer', [PermissionKey::FINANCE_VIEW]));

        $this->putJson("/api/invoices/{$invoice->uuid}", [
            'notes' => 'forbidden',
            'sync_version' => $invoice->sync_version,
        ])->assertForbidden();

        $this->deleteJson("/api/invoices/{$invoice->uuid}")->assertForbidden();

        $this->postJson("/api/invoices/{$invoice->uuid}/payments", [
            'amount' => 10,
            'payment_method' => 'cash',
        ])->assertForbidden();

        $this->postJson("/api/payments/{$payment->uuid}/refund", [
            'amount' => 10,
        ])->assertForbidden();

        $this->assertDatabaseHas('invoices', [
            'uuid' => $invoice->uuid,
            'paid_amount' => 40,
            'remaining_amount' => 60,
            'deleted_at' => null,
        ]);
        $this->assertDatabaseMissing('payments', [
            'refunded_payment_id' => $payment->id,
            'is_refund' => true,
        ]);
    }

    public function test_file_backup_settings_and_user_admin_routes_require_dedicated_permissions(): void
    {
        $this->seed();
        Storage::fake('local');
        Storage::disk('local')->put('clinical_attachments/security/xray.jpg', 'fake-image');

        $patient = $this->patient('SEC-FILE-001');
        $attachment = ClinicalAttachment::query()->create([
            'patient_id' => $patient->id,
            'type' => 'xray',
            'title' => 'Protected xray',
            'original_filename' => 'xray.jpg',
            'stored_filename' => 'xray.jpg',
            'mime_type' => 'image/jpeg',
            'file_size' => 10,
            'storage_disk' => 'local',
            'storage_path' => 'clinical_attachments/security/xray.jpg',
        ]);
        $backup = BackupRun::query()->create([
            'type' => 'manual',
            'status' => 'completed',
            'storage_disk' => 'local',
            'storage_path' => 'backups/security.json',
            'filename' => 'security.json',
            'checksum' => hash('sha256', '{}'),
            'size_bytes' => 2,
            'validation_status' => 'valid',
            'validation_report' => ['valid' => true],
            'requested_by' => User::query()->where('email', 'admin@example.com')->firstOrFail()->id,
        ]);

        Sanctum::actingAs($this->userWithPermissions('Limited Admin Reader', [
            PermissionKey::PATIENTS_VIEW,
            PermissionKey::BACKUPS_VIEW,
            PermissionKey::SETTINGS_VIEW,
        ]));

        $this->get("/api/clinical-attachments/{$attachment->uuid}/download")
            ->assertForbidden();

        $this->postJson('/api/backups')->assertForbidden();
        $this->postJson("/api/backups/{$backup->uuid}/restore", [
            'backup_uuid' => $backup->uuid,
            'confirm_backup_uuid' => $backup->uuid,
            'mode' => 'merge',
        ])->assertForbidden();

        $this->putJson('/api/settings', [
            'settings' => [
                ['category' => 'clinic', 'key' => 'name', 'value' => 'Tampered'],
            ],
        ])->assertForbidden();

        $this->getJson('/api/permissions')->assertForbidden();
        $this->postJson('/api/roles', ['name' => 'Forbidden Role'])->assertForbidden();
        $this->postJson('/api/users', [
            'name' => 'Forbidden User',
            'email' => 'forbidden@example.com',
            'password' => 'password',
        ])->assertForbidden();
    }

    public function test_granular_financial_permissions_block_direct_api_calls(): void
    {
        $this->seed();
        $patient = $this->patient('SEC-GRAN-001');
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'invoice_number' => 'INV-GRAN-001',
            'invoice_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 40,
            'remaining_amount' => 60,
            'status' => 'partially_paid',
        ]);
        $payment = Payment::query()->create([
            'patient_id' => $patient->id,
            'invoice_id' => $invoice->id,
            'amount' => 40,
            'payment_method' => 'cash',
            'payment_date' => now(),
            'reference_number' => 'RCT-GRAN-001',
        ]);
        $supplier = Supplier::query()->create([
            'name' => 'Granular Supplier',
            'current_balance' => 50,
        ]);
        $purchase = Purchase::query()->create([
            'supplier_id' => $supplier->id,
            'purchase_number' => 'PUR-GRAN-001',
            'purchase_date' => now(),
            'subtotal' => 50,
            'total' => 50,
            'remaining_amount' => 50,
            'status' => 'unpaid',
        ]);
        SupplierPayment::query()->create([
            'supplier_id' => $supplier->id,
            'purchase_id' => $purchase->id,
            'payment_date' => now(),
            'payment_method' => 'cash',
            'reference_number' => 'SP-GRAN-001',
            'amount' => 10,
        ]);

        Sanctum::actingAs($this->userWithPermissions('Granular Finance Reader', [
            PermissionKey::FINANCE_VIEW,
            PermissionKey::SUPPLIERS_VIEW,
            PermissionKey::PURCHASES_VIEW,
            PermissionKey::SUPPLIER_PAYMENTS_VIEW,
        ]));

        $this->postJson('/api/invoices', [
            'patient_uuid' => $patient->uuid,
            'items' => [
                ['description' => 'Forbidden invoice', 'quantity' => 1, 'unit_price' => 10],
            ],
        ])->assertForbidden();

        $this->deleteJson("/api/payments/{$payment->uuid}")->assertForbidden();
        $this->getJson('/api/reports/financial-summary')->assertForbidden();
        $this->getJson('/api/reports/financial')->assertForbidden();
        $this->postJson('/api/supplier-payments', [
            'supplier_uuid' => $supplier->uuid,
            'purchase_uuid' => $purchase->uuid,
            'payment_date' => now()->toISOString(),
            'payment_method' => 'cash',
            'reference_number' => 'SP-GRAN-FORBIDDEN',
            'amount' => 5,
        ])->assertForbidden();
        $this->getJson("/api/suppliers/{$supplier->uuid}/statement")->assertForbidden();
        $this->deleteJson("/api/supplier-payments/{$supplier->payments()->firstOrFail()->uuid}")->assertForbidden();
    }

    public function test_invalid_expired_and_revoked_portal_tokens_are_denied(): void
    {
        $this->seed();
        $patient = $this->patient('SEC-PORTAL-001');

        $this->getJson('/api/portal/not-a-real-token')
            ->assertUnauthorized()
            ->assertJsonPath('success', false);

        PortalToken::query()->create([
            'patient_id' => $patient->id,
            'token_hash' => PortalToken::hashToken('expired-token'),
            'visibility' => PortalToken::DEFAULT_VISIBILITY,
            'expires_at' => now()->subMinute(),
        ]);
        $this->getJson('/api/portal/expired-token')->assertUnauthorized();

        [$token, $plainToken] = PortalToken::issueForPatient($patient);
        $token->forceFill(['revoked_at' => now()])->save();

        $this->getJson("/api/portal/{$plainToken}")
            ->assertUnauthorized()
            ->assertJsonPath('message', 'Portal token is invalid, expired, or revoked.');
    }

    private function userWithPermissions(string $roleName, array $permissionKeys): User
    {
        $role = Role::query()->create(['name' => $roleName]);
        $role->permissions()->sync(
            Permission::query()->whereIn('key', $permissionKeys)->pluck('id')->all(),
        );

        return User::factory()->create(['role_id' => $role->id]);
    }

    private function patient(string $fileNumber): Patient
    {
        return Patient::query()->create([
            'file_number' => $fileNumber,
            'full_name' => 'Security Patient '.$fileNumber,
            'phone' => '+9665'.substr(preg_replace('/\D/', '', $fileNumber), -8),
            'status' => 'active',
        ]);
    }
}
