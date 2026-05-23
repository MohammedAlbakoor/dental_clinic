<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\PortalTokenResource;
use App\Models\Appointment;
use App\Models\Branch;
use App\Models\ClinicalPrescription;
use App\Models\Doctor;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\Payment;
use App\Models\PortalAccessLog;
use App\Models\PortalToken;
use App\Models\TreatmentPlan;
use App\Models\Visit;
use App\Services\Appointments\AppointmentService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class PatientPortalController extends ApiController
{
    public function __construct(private readonly AppointmentService $appointmentService) {}

    public function serviceStatus(): JsonResponse
    {
        return ApiResponse::success([
            'status' => 'available',
            'token_required' => true,
            'capabilities' => [
                'read_summary' => true,
                'appointment_request' => true,
                'appointment_confirmation' => true,
                'otp_verification' => [
                    'supported' => false,
                    'decision' => 'deferred',
                    'reason' => 'Portal tokens are currently protected with expiry, revoke, visibility, audit logging, and throttling. OTP needs a verified delivery channel and challenge storage before it can be enforced safely.',
                ],
            ],
            'security_model' => [
                'token_based_links' => true,
                'token_storage' => 'sha256_hash_only',
                'controls' => [
                    'expires_at_required_by_default' => true,
                    'manual_revoke_supported' => true,
                    'visibility_sections_enforced' => true,
                    'access_logging_enabled' => true,
                    'rate_limited' => true,
                    'internal_notes_excluded' => true,
                    'cross_patient_appointment_actions_denied' => true,
                ],
                'production_recommendation' => 'Enable OTP after configuring a trusted SMS/email delivery channel, OTP challenge storage, retry limits, and recovery support.',
            ],
            'public_routes' => [
                'GET /api/portal/status',
                'GET /api/portal/{token}',
                'GET /api/portal/{token}/status',
                'POST /api/portal/{token}/appointments/request',
                'POST /api/portal/{token}/appointments/{appointment}/confirm',
                'POST /api/portal/{token}/appointments/{appointment}/cancel',
            ],
            'management_routes' => [
                'GET /api/patients/{patient}/portal-token',
                'POST /api/patients/{patient}/portal-token/regenerate',
                'PUT /api/patients/{patient}/portal-token/settings',
                'POST /api/patients/{patient}/portal-token/revoke',
            ],
        ]);
    }

    public function tokenStatus(Request $request, string $token): JsonResponse
    {
        $portalToken = $this->usableToken($token, $request, logFailures: false, event: 'status');
        if (! $portalToken) {
            return ApiResponse::error('Portal token is invalid, expired, or revoked.', 401);
        }

        return ApiResponse::success([
            'status' => 'active',
            'expires_at' => $portalToken->expires_at?->toISOString(),
            'visibility' => $portalToken->effectiveVisibility(),
        ]);
    }

    public function show(Request $request, string $token): JsonResponse
    {
        $portalToken = $this->usableToken($token, $request);
        if (! $portalToken) {
            return ApiResponse::error('Portal token is invalid, expired, or revoked.', 401);
        }

        $portalToken->forceFill(['last_used_at' => now()])->save();
        $patient = $portalToken->patient;
        $visibility = $portalToken->effectiveVisibility();

        return ApiResponse::success([
            'portal' => [
                'status' => 'active',
                'expires_at' => $portalToken->expires_at?->toISOString(),
                'visibility' => $visibility,
            ],
            'patient' => $this->patientOverview($patient),
            'appointments' => $visibility['appointments'] ? $this->appointments($patient) : [],
            'appointment_request_options' => $visibility['appointments'] ? $this->appointmentRequestOptions() : [
                'branches' => [],
                'doctors' => [],
            ],
            'visits' => $visibility['visits'] ? $this->visits($patient) : [],
            'treatment_plans' => $visibility['treatment_plans'] ? $this->treatmentPlans($patient) : [],
            'invoices' => $visibility['invoices'] ? $this->invoices($patient) : [],
            'payments' => $visibility['payments'] ? $this->payments($patient) : [],
            'prescriptions' => $visibility['prescriptions'] ? $this->prescriptions($patient) : [],
        ]);
    }

    public function requestAppointment(Request $request, string $token): JsonResponse
    {
        $portalToken = $this->usableToken($token, $request, event: 'appointment_request');
        if (! $portalToken) {
            return ApiResponse::error('Portal token is invalid, expired, or revoked.', 401);
        }

        $visibility = $portalToken->effectiveVisibility();
        if (! ($visibility['appointments'] ?? false)) {
            return ApiResponse::error('Appointment actions are not enabled for this portal token.', 403);
        }

        $patient = $portalToken->patient;
        $data = $request->validate([
            'branch_id' => [
                'required',
                'integer',
                Rule::exists('branches', 'id')->where(fn ($query) => $query->where('status', 'active')),
            ],
            'doctor_id' => [
                'required',
                'integer',
                Rule::exists('doctors', 'id')->where(fn ($query) => $query->where('status', 'active')),
            ],
            'chair_id' => ['nullable', 'integer', 'min:1'],
            'appointment_type' => ['sometimes', Rule::in(config('appointments.appointment_types'))],
            'start_at' => ['required', 'date', 'after:now'],
            'end_at' => ['required', 'date', 'after:start_at'],
            'notes' => ['nullable', 'string', 'max:1000'],
        ]);

        $appointment = $this->appointmentService->create([
            ...$data,
            'patient_id' => $patient->id,
            'title' => 'Patient portal appointment request',
            'appointment_type' => $data['appointment_type'] ?? 'consultation',
            'status' => 'new',
            'confirmation_status' => 'pending',
            'is_waiting_list' => true,
            'notes' => $data['notes'] ?? null,
        ], null);

        return ApiResponse::created([
            'appointment' => $this->appointmentSummary($appointment),
        ], 'Appointment request submitted.');
    }

    public function confirmAppointment(Request $request, string $token, Appointment $appointment): JsonResponse
    {
        $portalToken = $this->usableToken($token, $request, event: 'appointment_confirm');
        if (! $portalToken) {
            return ApiResponse::error('Portal token is invalid, expired, or revoked.', 401);
        }

        $this->assertAppointmentActionAllowed($portalToken, $appointment, 'confirm');

        $appointment = $this->appointmentService->confirm($appointment, null);

        return ApiResponse::success([
            'appointment' => $this->appointmentSummary($appointment),
        ], 'Appointment confirmed.');
    }

    public function cancelAppointment(Request $request, string $token, Appointment $appointment): JsonResponse
    {
        $portalToken = $this->usableToken($token, $request, event: 'appointment_cancel');
        if (! $portalToken) {
            return ApiResponse::error('Portal token is invalid, expired, or revoked.', 401);
        }

        $this->assertAppointmentActionAllowed($portalToken, $appointment, 'cancel');

        $data = $request->validate([
            'notes' => ['nullable', 'string', 'max:1000'],
        ]);
        $appointment = $this->appointmentService->cancel($appointment, null, $data['notes'] ?? null);

        return ApiResponse::success([
            'appointment' => $this->appointmentSummary($appointment),
        ], 'Appointment cancelled.');
    }

    public function patientToken(Patient $patient): JsonResponse
    {
        $token = PortalToken::query()
            ->whereBelongsTo($patient)
            ->latest()
            ->first();

        return ApiResponse::success([
            'token' => $token ? new PortalTokenResource($token->load('patient')) : null,
        ]);
    }

    public function regenerateToken(Request $request, Patient $patient): JsonResponse
    {
        PortalToken::query()
            ->whereBelongsTo($patient)
            ->whereNull('revoked_at')
            ->update([
                'revoked_at' => now(),
                'updated_by' => $request->user()?->id,
                'updated_at' => now(),
            ]);

        $visibility = $request->has('visibility')
            ? $this->validatedVisibility($request)
            : PortalToken::DEFAULT_VISIBILITY;
        $expiresAt = $request->date('expires_at') ?? now()->addDays(30);

        [$token, $plainToken] = PortalToken::issueForPatient(
            patient: $patient,
            actor: $request->user(),
            expiresAt: $expiresAt,
            visibility: $visibility,
        );

        return ApiResponse::created([
            'token' => new PortalTokenResource($token->load('patient')),
            'plain_token' => $plainToken,
            'portal_url' => url('/portal/'.$plainToken),
        ], 'Patient portal token generated.');
    }

    public function updateSettings(Request $request, Patient $patient): JsonResponse
    {
        $token = PortalToken::query()
            ->whereBelongsTo($patient)
            ->latest()
            ->firstOrFail();

        $token->update([
            'visibility' => $this->validatedVisibility($request),
            'expires_at' => $request->date('expires_at') ?? $token->expires_at,
            'updated_by' => $request->user()?->id,
        ]);

        return ApiResponse::success([
            'token' => new PortalTokenResource($token->refresh()->load('patient')),
        ], 'Patient portal settings updated.');
    }

    public function revokeToken(Request $request, Patient $patient): JsonResponse
    {
        $token = PortalToken::query()
            ->whereBelongsTo($patient)
            ->whereNull('revoked_at')
            ->latest()
            ->first();

        if ($token) {
            $token->update([
                'revoked_at' => now(),
                'updated_by' => $request->user()?->id,
            ]);
        }

        return ApiResponse::success(message: 'Patient portal token revoked.');
    }

    private function usableToken(
        string $plainToken,
        Request $request,
        bool $logFailures = true,
        string $event = 'viewed',
    ): ?PortalToken {
        $portalToken = PortalToken::query()
            ->with('patient')
            ->where('token_hash', PortalToken::hashToken($plainToken))
            ->first();

        if (! $portalToken || ! $portalToken->isUsable() || ! $portalToken->patient) {
            if ($logFailures) {
                $this->logAccess($request, $portalToken, 'denied');
            }

            return null;
        }

        $this->logAccess($request, $portalToken, $event);

        return $portalToken;
    }

    private function logAccess(Request $request, ?PortalToken $portalToken, string $event): void
    {
        PortalAccessLog::query()->create([
            'portal_token_id' => $portalToken?->id,
            'patient_id' => $portalToken?->patient_id,
            'event' => $event,
            'ip_address' => $request->ip(),
            'user_agent' => str($request->userAgent() ?? '')->limit(500)->toString(),
        ]);
    }

    private function validatedVisibility(Request $request): array
    {
        $validated = $request->validate([
            'visibility' => ['sometimes', 'array'],
            'visibility.overview' => ['sometimes', 'boolean'],
            'visibility.appointments' => ['sometimes', 'boolean'],
            'visibility.visits' => ['sometimes', 'boolean'],
            'visibility.treatment_plans' => ['sometimes', 'boolean'],
            'visibility.invoices' => ['sometimes', 'boolean'],
            'visibility.payments' => ['sometimes', 'boolean'],
            'visibility.prescriptions' => ['sometimes', 'boolean'],
            'expires_at' => ['sometimes', 'nullable', 'date', 'after:now'],
        ]);

        return array_replace(PortalToken::DEFAULT_VISIBILITY, $validated['visibility'] ?? []);
    }

    private function assertAppointmentActionAllowed(PortalToken $portalToken, Appointment $appointment, string $action): void
    {
        if (! ($portalToken->effectiveVisibility()['appointments'] ?? false)) {
            throw ValidationException::withMessages([
                'appointments' => ['Appointment actions are not enabled for this portal token.'],
            ]);
        }

        if ($appointment->patient_id !== $portalToken->patient_id) {
            throw ValidationException::withMessages([
                'appointment' => ['Appointment does not belong to this portal token.'],
            ]);
        }

        if ($appointment->end_at && $appointment->end_at->isPast()) {
            throw ValidationException::withMessages([
                'appointment' => ['Past appointments cannot be changed from the portal.'],
            ]);
        }

        if (in_array($appointment->status, ['cancelled', 'no_show', 'completed'], true)) {
            throw ValidationException::withMessages([
                'appointment' => ['This appointment can no longer be changed from the portal.'],
            ]);
        }

        if ($action === 'confirm' && $appointment->confirmation_status === 'confirmed') {
            throw ValidationException::withMessages([
                'appointment' => ['Appointment is already confirmed.'],
            ]);
        }
    }

    private function patientOverview(Patient $patient): array
    {
        return [
            'uuid' => $patient->uuid,
            'file_number' => $patient->file_number,
            'full_name' => $patient->full_name,
            'phone' => $patient->phone,
            'whatsapp' => $patient->whatsapp,
            'email' => $patient->email,
            'birth_date' => $patient->birth_date?->toDateString(),
            'status' => $patient->status,
        ];
    }

    private function appointments(Patient $patient): array
    {
        return Appointment::query()
            ->whereBelongsTo($patient)
            ->where('start_at', '>=', now())
            ->whereNotIn('status', ['cancelled', 'no_show'])
            ->orderBy('start_at')
            ->limit(10)
            ->get()
            ->map(fn (Appointment $appointment): array => $this->appointmentSummary($appointment))
            ->values()
            ->all();
    }

    private function appointmentSummary(Appointment $appointment): array
    {
        $appointment->loadMissing(['doctor', 'branch']);

        return [
            'uuid' => $appointment->uuid,
            'title' => $appointment->title,
            'appointment_type' => $appointment->appointment_type,
            'start_at' => $appointment->start_at?->toISOString(),
            'end_at' => $appointment->end_at?->toISOString(),
            'doctor_name' => $appointment->doctor?->name,
            'branch_name' => $appointment->branch?->name,
            'chair_name' => $appointment->chair_id ? 'Chair '.$appointment->chair_id : null,
            'status' => $appointment->status,
            'confirmation_status' => $appointment->confirmation_status,
            'can_confirm' => $this->canPatientActOnAppointment($appointment, 'confirm'),
            'can_cancel' => $this->canPatientActOnAppointment($appointment, 'cancel'),
        ];
    }

    private function appointmentRequestOptions(): array
    {
        return [
            'branches' => Branch::query()
                ->where('status', 'active')
                ->orderBy('name')
                ->get(['id', 'name'])
                ->map(fn (Branch $branch): array => [
                    'id' => $branch->id,
                    'name' => $branch->name,
                ])
                ->values()
                ->all(),
            'doctors' => Doctor::query()
                ->where('status', 'active')
                ->orderBy('name')
                ->get(['id', 'name', 'specialty'])
                ->map(fn (Doctor $doctor): array => [
                    'id' => $doctor->id,
                    'name' => $doctor->name,
                    'specialty' => $doctor->specialty,
                ])
                ->values()
                ->all(),
        ];
    }

    private function canPatientActOnAppointment(Appointment $appointment, string $action): bool
    {
        if ($appointment->end_at && $appointment->end_at->isPast()) {
            return false;
        }

        if (in_array($appointment->status, ['cancelled', 'no_show', 'completed'], true)) {
            return false;
        }

        return $action !== 'confirm' || $appointment->confirmation_status !== 'confirmed';
    }

    private function visits(Patient $patient): array
    {
        return Visit::query()
            ->whereBelongsTo($patient)
            ->latest('visit_date')
            ->limit(10)
            ->get()
            ->map(fn (Visit $visit): array => [
                'uuid' => $visit->uuid,
                'visit_date' => $visit->visit_date?->toISOString(),
                'chief_complaint' => $visit->chief_complaint,
                'diagnosis' => $visit->diagnosis,
                'treatment_done' => $visit->treatment_done,
                'status' => $visit->status,
            ])
            ->values()
            ->all();
    }

    private function treatmentPlans(Patient $patient): array
    {
        return TreatmentPlan::query()
            ->whereBelongsTo($patient)
            ->latest('updated_at')
            ->limit(10)
            ->get()
            ->map(fn (TreatmentPlan $plan): array => [
                'uuid' => $plan->uuid,
                'plan_number' => $plan->plan_number,
                'title' => $plan->title,
                'summary' => $plan->summary,
                'status' => $plan->status,
                'approval_status' => $plan->approval_status,
                'estimated_total' => (float) $plan->estimated_total,
                'progress_percent' => $plan->progress_percent,
            ])
            ->values()
            ->all();
    }

    private function invoices(Patient $patient): array
    {
        return Invoice::query()
            ->whereBelongsTo($patient)
            ->latest('invoice_date')
            ->limit(10)
            ->get()
            ->map(fn (Invoice $invoice): array => [
                'uuid' => $invoice->uuid,
                'invoice_number' => $invoice->invoice_number,
                'invoice_date' => $invoice->invoice_date?->toDateString(),
                'due_date' => $invoice->due_date?->toDateString(),
                'total' => (float) $invoice->total,
                'paid_amount' => (float) $invoice->paid_amount,
                'remaining_amount' => (float) $invoice->remaining_amount,
                'status' => $invoice->status,
            ])
            ->values()
            ->all();
    }

    private function payments(Patient $patient): array
    {
        return Payment::query()
            ->whereBelongsTo($patient)
            ->latest('payment_date')
            ->limit(10)
            ->get()
            ->map(fn (Payment $payment): array => [
                'uuid' => $payment->uuid,
                'amount' => (float) $payment->amount,
                'payment_method' => $payment->payment_method,
                'payment_date' => $payment->payment_date?->toDateString(),
                'is_refund' => (bool) $payment->is_refund,
                'reference_number' => $payment->reference_number,
            ])
            ->values()
            ->all();
    }

    private function prescriptions(Patient $patient): array
    {
        return ClinicalPrescription::query()
            ->with('items')
            ->whereBelongsTo($patient)
            ->latest('issued_at')
            ->limit(10)
            ->get()
            ->map(fn (ClinicalPrescription $prescription): array => [
                'uuid' => $prescription->uuid,
                'prescription_number' => $prescription->prescription_number,
                'diagnosis' => $prescription->diagnosis,
                'instructions' => $prescription->instructions,
                'status' => $prescription->status,
                'issued_at' => $prescription->issued_at?->toDateString(),
                'expires_at' => $prescription->expires_at?->toDateString(),
                'items' => $prescription->items->map(fn ($item): array => [
                    'medication_name' => $item->medication_name,
                    'dosage' => $item->dosage,
                    'frequency' => $item->frequency,
                    'duration' => $item->duration,
                    'quantity' => $item->quantity,
                    'instructions' => $item->instructions,
                ])->values(),
            ])
            ->values()
            ->all();
    }
}
