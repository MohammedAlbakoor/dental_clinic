<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\ConsentForms\RecordConsentSignatureRequest;
use App\Http\Requests\ConsentForms\RevokePatientConsentRequest;
use App\Http\Requests\ConsentForms\StoreConsentTemplateRequest;
use App\Http\Requests\ConsentForms\StorePatientConsentRequest;
use App\Http\Requests\ConsentForms\UpdateConsentTemplateRequest;
use App\Http\Requests\ConsentForms\UpdatePatientConsentRequest;
use App\Http\Resources\ConsentTemplateResource;
use App\Http\Resources\PatientConsentResource;
use App\Models\ConsentTemplate;
use App\Models\Patient;
use App\Models\PatientConsent;
use App\Models\User;
use App\Services\Documents\SimplePdfService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class ConsentFormController extends ApiController
{
    public function __construct(private readonly SimplePdfService $pdfService) {}

    public function templates(Request $request): JsonResponse
    {
        $templates = ConsentTemplate::query()
            ->when(! $request->boolean('include_inactive'), fn ($query) => $query->where('is_active', true))
            ->orderBy('title')
            ->get();

        return ApiResponse::success(ConsentTemplateResource::collection($templates));
    }

    public function storeTemplate(StoreConsentTemplateRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $template = ConsentTemplate::query()->create([
            ...$request->validated(),
            'version' => $request->validated('version') ?: '1.0',
            'is_active' => $request->boolean('is_active', true),
            'created_by' => $actor?->id,
            'updated_by' => $actor?->id,
        ]);

        return ApiResponse::created(new ConsentTemplateResource($template), 'Consent template created.');
    }

    public function updateTemplate(
        UpdateConsentTemplateRequest $request,
        ConsentTemplate $consentTemplate,
    ): JsonResponse {
        $data = $request->validated();
        $consentTemplate->update([
            ...$data,
            'version' => $data['version'] ?? $consentTemplate->version,
            'updated_by' => $request->user()?->id,
            'sync_version' => $consentTemplate->sync_version + 1,
        ]);

        return ApiResponse::success(
            new ConsentTemplateResource($consentTemplate->refresh()),
            'Consent template updated.',
        );
    }

    public function patientConsents(Patient $patient): JsonResponse
    {
        $consents = PatientConsent::query()
            ->with(['patient', 'template'])
            ->whereBelongsTo($patient)
            ->latest()
            ->get();

        return ApiResponse::success(PatientConsentResource::collection($consents));
    }

    public function storePatientConsent(StorePatientConsentRequest $request, Patient $patient): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $template = ConsentTemplate::query()
            ->where('uuid', $request->string('template_uuid')->toString())
            ->where('is_active', true)
            ->firstOrFail();

        $consent = PatientConsent::query()->create([
            'patient_id' => $patient->id,
            'consent_template_id' => $template->id,
            'template_code' => $template->code,
            'template_version' => $template->version,
            'title' => $template->title,
            'body' => $template->body,
            'status' => 'draft',
            'notes' => $request->validated('notes'),
            'created_by' => $actor?->id,
            'updated_by' => $actor?->id,
        ]);

        return ApiResponse::created(
            new PatientConsentResource($consent->load(['patient', 'template'])),
            'Patient consent created.',
        );
    }

    public function show(PatientConsent $patientConsent): JsonResponse
    {
        return ApiResponse::success(
            new PatientConsentResource($patientConsent->load(['patient', 'template'])),
        );
    }

    public function update(UpdatePatientConsentRequest $request, PatientConsent $patientConsent): JsonResponse
    {
        $patientConsent->update([
            'notes' => $request->validated('notes'),
            'updated_by' => $request->user()?->id,
            'sync_version' => $patientConsent->sync_version + 1,
        ]);

        return ApiResponse::success(
            new PatientConsentResource($patientConsent->refresh()->load(['patient', 'template'])),
            'Patient consent updated.',
        );
    }

    public function recordSignature(
        RecordConsentSignatureRequest $request,
        PatientConsent $patientConsent,
    ): JsonResponse {
        if ($patientConsent->status === 'revoked') {
            return ApiResponse::error('Revoked consent cannot be signed.', 422);
        }

        $patientConsent->update([
            'status' => 'signed',
            'signed_at' => $request->date('signed_at') ?? Carbon::now(),
            'signature_method' => 'drawn',
            'signer_name' => $request->validated('signer_name'),
            'signature_payload' => $request->validated('signature_payload'),
            'notes' => $request->validated('notes') ?? $patientConsent->notes,
            'signed_by' => $request->user()?->id,
            'updated_by' => $request->user()?->id,
            'sync_version' => $patientConsent->sync_version + 1,
        ]);

        return ApiResponse::success(
            new PatientConsentResource($patientConsent->refresh()->load(['patient', 'template'])),
            'Paper signature recorded.',
        );
    }

    public function revoke(
        RevokePatientConsentRequest $request,
        PatientConsent $patientConsent,
    ): JsonResponse {
        $patientConsent->update([
            'status' => 'revoked',
            'revoked_at' => $request->date('revoked_at') ?? Carbon::now(),
            'notes' => $request->validated('notes') ?? $patientConsent->notes,
            'revoked_by' => $request->user()?->id,
            'updated_by' => $request->user()?->id,
            'sync_version' => $patientConsent->sync_version + 1,
        ]);

        return ApiResponse::success(
            new PatientConsentResource($patientConsent->refresh()->load(['patient', 'template'])),
            'Patient consent revoked.',
        );
    }

    public function pdf(PatientConsent $patientConsent): JsonResponse
    {
        $patientConsent->load(['patient', 'template']);

        return ApiResponse::success([
            'filename' => 'patient-consent-'.$patientConsent->uuid.'.pdf',
            'mime_type' => 'application/pdf',
            'content_base64' => base64_encode(
                $this->pdfService->renderConsentForm($patientConsent),
            ),
        ], 'Patient consent PDF generated.');
    }
}
