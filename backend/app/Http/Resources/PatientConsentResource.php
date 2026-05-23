<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PatientConsentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'patient_id' => $this->patient_id,
            'patient_uuid' => $this->patient?->uuid,
            'consent_template_id' => $this->consent_template_id,
            'consent_template_uuid' => $this->template?->uuid,
            'template_code' => $this->template_code,
            'template_version' => $this->template_version,
            'title' => $this->title,
            'body' => $this->body,
            'status' => $this->status,
            'signed_at' => $this->signed_at?->toISOString(),
            'revoked_at' => $this->revoked_at?->toISOString(),
            'signature_method' => $this->signature_method,
            'signer_name' => $this->signer_name,
            'signature_payload' => $this->signature_payload,
            'notes' => $this->notes,
            'pdf_ready' => true,
            'sync_version' => $this->sync_version,
            'created_by' => $this->created_by,
            'updated_by' => $this->updated_by,
            'signed_by' => $this->signed_by,
            'revoked_by' => $this->revoked_by,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
