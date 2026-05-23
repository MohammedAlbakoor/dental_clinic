<?php

namespace Tests\Feature;

use App\Models\Patient;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use App\Support\Permissions\PermissionKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ConsentFormsModuleTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_create_template_record_patient_consent_sign_revoke_and_export_pdf(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = Patient::query()->create([
            'file_number' => 'P-CONSENT-001',
            'full_name' => 'Consent Patient',
            'phone' => '+966500001001',
        ]);

        $template = $this->postJson('/api/consent-templates', [
            'code' => 'ROOT_CANAL_CONSENT',
            'title' => 'Root canal consent',
            'description' => 'Consent before endodontic treatment.',
            'body' => 'Patient accepts the proposed treatment risks and alternatives.',
            'version' => '1.0',
        ])
            ->assertCreated()
            ->assertJsonPath('data.code', 'ROOT_CANAL_CONSENT')
            ->json('data');

        $this->putJson("/api/consent-templates/{$template['uuid']}", [
            'title' => 'Root canal consent updated',
            'version' => '1.1',
            'is_active' => true,
        ])
            ->assertOk()
            ->assertJsonPath('data.version', '1.1');

        $this->getJson('/api/consent-templates')
            ->assertOk()
            ->assertJsonPath('data.0.uuid', $template['uuid']);

        $consent = $this->postJson("/api/patients/{$patient->uuid}/consents", [
            'template_uuid' => $template['uuid'],
            'notes' => 'Explain risks in Arabic before paper signing.',
        ])
            ->assertCreated()
            ->assertJsonPath('data.patient_uuid', $patient->uuid)
            ->assertJsonPath('data.status', 'draft')
            ->assertJsonPath('data.template_code', 'ROOT_CANAL_CONSENT')
            ->json('data');

        $this->postJson("/api/patient-consents/{$consent['uuid']}/record-signature", [
            'signed_at' => '2026-05-17T09:00:00Z',
            'signer_name' => 'Consent Patient',
            'signature_payload' => [
                'strokes' => [
                    [
                        ['x' => 0.1, 'y' => 0.5],
                        ['x' => 0.4, 'y' => 0.3],
                        ['x' => 0.8, 'y' => 0.6],
                    ],
                ],
            ],
            'notes' => 'Paper form signed and stored.',
        ])
            ->assertOk()
            ->assertJsonPath('data.status', 'signed')
            ->assertJsonPath('data.signature_method', 'drawn')
            ->assertJsonPath('data.signer_name', 'Consent Patient');

        $this->getJson("/api/patients/{$patient->uuid}/timeline")
            ->assertOk()
            ->assertJsonFragment(['event' => 'consent_forms.signed']);

        $this->getJson("/api/patient-consents/{$consent['uuid']}/pdf")
            ->assertOk()
            ->assertJsonPath('data.mime_type', 'application/pdf')
            ->assertJsonPath('data.content_base64', fn (string $content): bool => str_starts_with($content, 'JVBER'));

        $this->postJson("/api/patient-consents/{$consent['uuid']}/revoke", [
            'revoked_at' => '2026-05-18T09:00:00Z',
            'notes' => 'Patient revoked consent.',
        ])
            ->assertOk()
            ->assertJsonPath('data.status', 'revoked');
    }

    public function test_consent_forms_require_consent_permissions(): void
    {
        $this->seed();

        $role = Role::query()->create(['name' => 'Clinical Viewer']);
        $viewPermission = Permission::query()
            ->where('key', PermissionKey::CLINICAL_CONSENT_FORMS_VIEW)
            ->firstOrFail();
        $role->permissions()->sync([$viewPermission->id]);

        $user = User::factory()->create(['role_id' => $role->id]);
        Sanctum::actingAs($user);

        $this->getJson('/api/consent-templates')
            ->assertOk();

        $this->postJson('/api/consent-templates', [
            'code' => 'NO_WRITE',
            'title' => 'No write',
            'body' => 'No write access.',
        ])
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }
}
