<?php

namespace App\Http\Resources;

use App\Models\Appointment;
use App\Models\Invoice;
use App\Models\PatientMedicalHistory;
use App\Models\Visit;
use App\Support\Permissions\PermissionKey;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Carbon;

class PatientResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $canViewMedicalHistory = $request->user()?->hasPermission(PermissionKey::PATIENTS_MEDICAL_HISTORY_VIEW) ?? false;
        $canViewFinancial = $request->user()?->hasPermission(PermissionKey::PATIENTS_FINANCIAL_VIEW) ?? false;

        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'clinic_id' => $this->clinic_id,
            'branch_id' => $this->branch_id,
            'file_number' => $this->file_number,
            'full_name' => $this->full_name,
            'phone' => $this->phone,
            'whatsapp' => $this->whatsapp,
            'email' => $this->email,
            'gender' => $this->gender,
            'birth_date' => $this->birth_date?->toDateString(),
            'age_cached' => $this->age_cached,
            'address' => $this->address,
            'city' => $this->city,
            'occupation' => $this->occupation,
            'marital_status' => $this->marital_status,
            'referral_source' => $this->referral_source,
            'avatar_file_id' => $this->avatar_file_id,
            'status' => $this->status,
            'notes' => $this->notes,
            'sync_version' => $this->sync_version,
            'last_visit_at' => $this->lastVisitAt()?->toISOString(),
            'next_appointment_at' => $this->nextAppointmentAt()?->toISOString(),
            'balance' => $canViewFinancial ? $this->balance() : null,
            'has_debt' => $canViewFinancial ? $this->balance() > 0 : false,
            'medical_history' => $canViewMedicalHistory
                ? new PatientMedicalHistoryResource($this->whenLoaded('medicalHistory'))
                : null,
            'medical_alerts' => $canViewMedicalHistory ? $this->medicalAlerts() : [],
            'tags' => PatientTagResource::collection($this->whenLoaded('tags')),
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }

    private function medicalAlerts(): array
    {
        $history = $this->medicalHistory;
        if (! $history instanceof PatientMedicalHistory) {
            return [];
        }

        $alerts = [];

        foreach ($history->allergies ?? [] as $allergy) {
            $alerts[] = ['type' => 'allergy', 'label' => $allergy];
        }

        if ($history->has_diabetes) {
            $alerts[] = ['type' => 'condition', 'label' => 'Diabetes'];
        }

        if ($history->has_hypertension) {
            $alerts[] = ['type' => 'condition', 'label' => 'Hypertension'];
        }

        if ($history->has_heart_disease) {
            $alerts[] = ['type' => 'condition', 'label' => 'Heart disease'];
        }

        if ($history->is_smoker) {
            $alerts[] = ['type' => 'lifestyle', 'label' => 'Smoker'];
        }

        return $alerts;
    }

    private function nextAppointmentAt(): ?Carbon
    {
        return Appointment::query()
            ->where('patient_id', $this->id)
            ->where('start_at', '>=', now())
            ->whereNotIn('status', ['cancelled', 'no_show', 'completed'])
            ->orderBy('start_at')
            ->first()
            ?->start_at;
    }

    private function lastVisitAt(): ?Carbon
    {
        return Visit::query()
            ->where('patient_id', $this->id)
            ->where('status', 'completed')
            ->latest('visit_date')
            ->first()
            ?->visit_date;
    }

    private function balance(): float
    {
        return round((float) Invoice::query()
            ->where('patient_id', $this->id)
            ->whereIn('status', ['unpaid', 'partially_paid'])
            ->sum('remaining_amount'), 2);
    }
}
