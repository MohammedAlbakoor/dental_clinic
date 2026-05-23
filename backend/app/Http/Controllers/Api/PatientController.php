<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Patients\StorePatientRequest;
use App\Http\Requests\Patients\UpdateMedicalHistoryRequest;
use App\Http\Requests\Patients\UpdatePatientRequest;
use App\Http\Resources\AppointmentResource;
use App\Http\Resources\PatientResource;
use App\Http\Resources\VisitResource;
use App\Models\Appointment;
use App\Models\AuditLog;
use App\Models\ClinicalAttachment;
use App\Models\ClinicalLabCase;
use App\Models\ClinicalNote;
use App\Models\ClinicalPrescription;
use App\Models\Invoice;
use App\Models\Patient;
use App\Models\PatientConsent;
use App\Models\Payment;
use App\Models\ToothEvent;
use App\Models\TreatmentPlan;
use App\Models\User;
use App\Models\Visit;
use App\Services\Documents\SimplePdfService;
use App\Services\Patients\PatientService;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use App\Support\Permissions\PermissionKey;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PatientController extends ApiController
{
    public function __construct(
        private readonly PatientService $patientService,
        private readonly SimplePdfService $pdfService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $patients = Patient::query()
            ->with(['tags', 'medicalHistory'])
            ->tap(fn (Builder $query) => $this->accessScope->applyPatient($query, $request->user()))
            ->when($request->filled('search'), function (Builder $query) use ($request): void {
                $search = $request->string('search')->toString();
                $query->where(function (Builder $nested) use ($search): void {
                    $nested->where('full_name', 'like', "%{$search}%")
                        ->orWhere('phone', 'like', "%{$search}%")
                        ->orWhere('whatsapp', 'like', "%{$search}%")
                        ->orWhere('file_number', 'like', "%{$search}%");
                });
            })
            ->when($request->filled('phone'), function (Builder $query) use ($request): void {
                $phone = $request->string('phone')->toString();
                $query->where(function (Builder $nested) use ($phone): void {
                    $nested->where('phone', 'like', "%{$phone}%")
                        ->orWhere('whatsapp', 'like', "%{$phone}%");
                });
            })
            ->when($request->filled('file_number'), fn (Builder $query) => $query->where('file_number', 'like', '%'.$request->string('file_number')->toString().'%'))
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->when($request->filled('doctor_id'), function (Builder $query) use ($request): void {
                $doctorId = $request->integer('doctor_id');
                $query->where(function (Builder $nested) use ($doctorId): void {
                    $nested->whereHas('appointments', fn (Builder $appointments) => $appointments->where('doctor_id', $doctorId))
                        ->orWhereHas('visits', fn (Builder $visits) => $visits->where('doctor_id', $doctorId));
                });
            })
            ->when($request->filled('doctor_uuid'), function (Builder $query) use ($request): void {
                $doctorUuid = $request->string('doctor_uuid')->toString();
                $query->where(function (Builder $nested) use ($doctorUuid): void {
                    $nested->whereHas('appointments.doctor', fn (Builder $doctor) => $doctor->where('uuid', $doctorUuid))
                        ->orWhereHas('visits.doctor', fn (Builder $doctor) => $doctor->where('uuid', $doctorUuid));
                });
            })
            ->when($request->filled('tag_ids'), function (Builder $query) use ($request): void {
                $tagIds = collect(explode(',', $request->string('tag_ids')->toString()))
                    ->map(fn (string $id): int => (int) trim($id))
                    ->filter()
                    ->all();

                if ($tagIds !== []) {
                    $query->whereHas('tags', fn (Builder $tags) => $tags->whereIn('patient_tags.id', $tagIds));
                }
            })
            ->when($request->boolean('has_debt'), function (Builder $query): void {
                $query->whereHas('invoices', fn (Builder $invoices) => $this->applyOpenInvoiceFilter($invoices));
            })
            ->when($request->filled('inactive_days'), function (Builder $query) use ($request): void {
                $query->where('updated_at', '<=', now()->subDays(max($request->integer('inactive_days'), 0)));
            });

        $this->applySort($patients, $request->string('sort', 'newest')->toString());

        $paginated = $patients
            ->paginate($this->perPage($request))
            ->through(fn (Patient $patient): PatientResource => new PatientResource($patient));

        return ApiResponse::paginated($paginated);
    }

    public function store(StorePatientRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        $patient = $this->patientService->create($data, $actor);

        return ApiResponse::created(new PatientResource($patient), 'Patient created.');
    }

    public function show(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        return ApiResponse::success(new PatientResource($patient->load(['tags', 'medicalHistory'])));
    }

    public function update(UpdatePatientRequest $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);

        if (array_key_exists('medical_history', $data) &&
            ! $request->user()?->hasPermission(PermissionKey::PATIENTS_MEDICAL_HISTORY_UPDATE)) {
            return ApiResponse::error('Forbidden.', 403);
        }

        $patient = $this->patientService->update($patient, $data, $actor);

        return ApiResponse::success(new PatientResource($patient), 'Patient updated.');
    }

    public function destroy(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->patientService->delete($patient, $actor);

        return ApiResponse::success(message: 'Patient archived.');
    }

    public function summary(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $patient->load(['tags', 'medicalHistory']);
        $canViewFinancial = $request->user()?->hasPermission(PermissionKey::PATIENTS_FINANCIAL_VIEW) ?? false;

        $openInvoices = Invoice::query()
            ->whereBelongsTo($patient)
            ->tap(fn (Builder $query) => $this->accessScope->applyInvoice($query, $request->user()))
            ->tap(fn (Builder $query) => $this->applyOpenInvoiceFilter($query));
        $payments = Payment::query()
            ->whereBelongsTo($patient)
            ->tap(fn (Builder $query) => $this->accessScope->applyPayment($query, $request->user()));
        $lastVisit = Visit::query()
            ->with(['patient', 'doctor', 'appointment'])
            ->whereBelongsTo($patient)
            ->tap(fn (Builder $query) => $this->accessScope->applyVisit($query, $request->user()))
            ->latest('visit_date')
            ->first();
        $nextAppointment = Appointment::query()
            ->with(['patient', 'doctor'])
            ->whereBelongsTo($patient)
            ->tap(fn (Builder $query) => $this->accessScope->applyAppointment($query, $request->user()))
            ->where('start_at', '>=', now())
            ->whereNotIn('status', ['cancelled', 'no_show', 'completed'])
            ->orderBy('start_at')
            ->first();
        $currentTreatmentPlan = TreatmentPlan::query()
            ->with(['items'])
            ->whereBelongsTo($patient)
            ->whereIn('status', ['approved', 'in_progress'])
            ->latest('updated_at')
            ->first();

        return ApiResponse::success([
            'patient' => new PatientResource($patient),
            'medical_alerts' => (new PatientResource($patient))->resolve($request)['medical_alerts'] ?? [],
            'current_treatment_plan' => $currentTreatmentPlan ? [
                'uuid' => $currentTreatmentPlan->uuid,
                'plan_number' => $currentTreatmentPlan->plan_number,
                'title' => $currentTreatmentPlan->title,
                'status' => $currentTreatmentPlan->status,
                'approval_status' => $currentTreatmentPlan->approval_status,
                'progress_percent' => $currentTreatmentPlan->progress_percent,
                'estimated_total' => (float) $currentTreatmentPlan->estimated_total,
            ] : null,
            'financial_summary' => $canViewFinancial
                ? [
                    'balance' => $this->moneyValue((clone $openInvoices)->sum('remaining_amount')),
                    'paid_total' => $this->moneyValue((clone $payments)->sum('amount')),
                    'outstanding_invoices' => (clone $openInvoices)->count(),
                    'open_invoice_count' => (clone $openInvoices)->count(),
                ]
                : null,
            'last_visit' => $lastVisit ? new VisitResource($lastVisit) : null,
            'next_appointment' => $nextAppointment ? new AppointmentResource($nextAppointment) : null,
            'recent_images' => ClinicalAttachment::query()
                ->whereBelongsTo($patient)
                ->whereIn('type', ['image', 'xray'])
                ->latest()
                ->limit(5)
                ->get()
                ->map(fn (ClinicalAttachment $attachment): array => [
                    'uuid' => $attachment->uuid,
                    'type' => $attachment->type,
                    'title' => $attachment->title,
                    'tooth_number' => $attachment->tooth_number,
                    'taken_at' => $attachment->taken_at?->toISOString(),
                ])
                ->values(),
        ]);
    }

    public function summaryPdf(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $patient->load(['tags', 'medicalHistory']);
        $canViewFinancial = $request->user()?->hasPermission(PermissionKey::PATIENTS_FINANCIAL_VIEW) ?? false;
        $canViewMedicalHistory = $request->user()?->hasPermission(PermissionKey::PATIENTS_MEDICAL_HISTORY_VIEW) ?? false;

        $lastVisit = Visit::query()
            ->whereBelongsTo($patient)
            ->latest('visit_date')
            ->first();
        $nextAppointment = Appointment::query()
            ->whereBelongsTo($patient)
            ->where('start_at', '>=', now())
            ->whereNotIn('status', ['cancelled', 'no_show', 'completed'])
            ->orderBy('start_at')
            ->first();
        $currentTreatmentPlan = TreatmentPlan::query()
            ->whereBelongsTo($patient)
            ->whereIn('status', ['approved', 'in_progress'])
            ->latest('updated_at')
            ->first();

        $lines = [
            'Patient Summary',
            'Name: '.$patient->full_name,
            'File number: '.$patient->file_number,
            'Phone: '.$patient->phone,
            'WhatsApp: '.($patient->whatsapp ?: '-'),
            'Status: '.$patient->status,
            'Birth date: '.($patient->birth_date?->toDateString() ?: '-'),
            '',
            'Clinical',
            'Last visit: '.($lastVisit?->visit_date?->toDateString() ?: '-'),
            'Next appointment: '.($nextAppointment?->start_at?->toDateString() ?: '-'),
            'Current treatment plan: '.($currentTreatmentPlan?->plan_number ?: '-'),
        ];

        if ($canViewMedicalHistory) {
            $alerts = (new PatientResource($patient))->resolve($request)['medical_alerts'] ?? [];
            $lines[] = 'Medical alerts: '.(count($alerts) === 0
                ? '-'
                : collect($alerts)->pluck('label')->implode(', '));
        }

        if ($canViewFinancial) {
            $balance = Invoice::query()
                ->whereBelongsTo($patient)
                ->whereIn('status', ['unpaid', 'partially_paid'])
                ->sum('remaining_amount');
            $paid = Payment::query()
                ->whereBelongsTo($patient)
                ->sum('amount');

            $lines = [
                ...$lines,
                '',
                'Financial',
                'Outstanding balance: '.$this->money($balance),
                'Paid total: '.$this->money($paid),
            ];
        }

        return ApiResponse::success([
            'filename' => 'patient-summary-'.$patient->uuid.'.pdf',
            'mime_type' => 'application/pdf',
            'content_base64' => base64_encode($this->pdfService->renderLines($lines)),
        ], 'Patient summary PDF generated.');
    }

    public function timeline(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $auditEvents = AuditLog::query()
            ->where('auditable_type', Patient::class)
            ->where('auditable_id', (string) $patient->id)
            ->latest()
            ->limit(100)
            ->get()
            ->map(fn (AuditLog $log): array => [
                'id' => $log->id,
                'event' => $log->event,
                'title' => str($log->event)->replace('.', ' ')->title()->toString(),
                'description' => $log->properties,
                'occurred_at' => $log->created_at?->toISOString(),
                'actor_id' => $log->actor_id,
            ]);

        $toothEvents = ToothEvent::query()
            ->whereBelongsTo($patient)
            ->latest('created_at')
            ->limit(100)
            ->get()
            ->map(fn (ToothEvent $event): array => [
                'id' => 'tooth-'.$event->id,
                'event' => 'dental_chart.'.$event->event_type,
                'title' => str($event->event_type)->replace('_', ' ')->title()->toString().' - Tooth '.$event->tooth_number,
                'description' => [
                    'tooth_number' => $event->tooth_number,
                    'old_value' => $event->old_value,
                    'new_value' => $event->new_value,
                    'notes' => $event->notes,
                    'amount' => $event->amount,
                ],
                'occurred_at' => $event->created_at?->toISOString(),
                'actor_id' => $event->created_by,
            ]);

        $attachmentEvents = ClinicalAttachment::query()
            ->whereBelongsTo($patient)
            ->latest('created_at')
            ->limit(100)
            ->get()
            ->map(fn (ClinicalAttachment $attachment): array => [
                'id' => 'attachment-'.$attachment->id,
                'event' => 'dental_chart.'.$attachment->type,
                'title' => str($attachment->type)->title()->toString().' - '.$attachment->title,
                'description' => [
                    'attachment_uuid' => $attachment->uuid,
                    'tooth_number' => $attachment->tooth_number,
                    'surface' => $attachment->surface,
                    'category' => $attachment->category,
                    'notes' => $attachment->notes,
                ],
                'occurred_at' => ($attachment->taken_at ?? $attachment->created_at)?->toISOString(),
                'actor_id' => $attachment->created_by,
            ]);

        $labEvents = ClinicalLabCase::query()
            ->whereBelongsTo($patient)
            ->latest('updated_at')
            ->limit(100)
            ->get()
            ->map(fn (ClinicalLabCase $case): array => [
                'id' => 'lab-'.$case->id,
                'event' => 'dental_chart.lab',
                'title' => 'Lab - '.$case->work_type,
                'description' => [
                    'lab_case_uuid' => $case->uuid,
                    'tooth_number' => $case->tooth_number,
                    'surface' => $case->surface,
                    'status' => $case->status,
                    'cost' => (float) $case->cost,
                ],
                'occurred_at' => $case->updated_at?->toISOString(),
                'actor_id' => $case->updated_by,
            ]);

        $prescriptionEvents = ClinicalPrescription::query()
            ->whereBelongsTo($patient)
            ->latest('issued_at')
            ->limit(100)
            ->get()
            ->map(fn (ClinicalPrescription $prescription): array => [
                'id' => 'prescription-'.$prescription->id,
                'event' => 'dental_chart.prescription',
                'title' => 'Prescription - '.$prescription->prescription_number,
                'description' => [
                    'prescription_uuid' => $prescription->uuid,
                    'tooth_number' => $prescription->tooth_number,
                    'surface' => $prescription->surface,
                    'status' => $prescription->status,
                    'diagnosis' => $prescription->diagnosis,
                ],
                'occurred_at' => $prescription->issued_at?->toISOString(),
                'actor_id' => $prescription->created_by,
            ]);

        $clinicalNoteEvents = ClinicalNote::query()
            ->whereBelongsTo($patient)
            ->latest('created_at')
            ->limit(100)
            ->get()
            ->map(fn (ClinicalNote $note): array => [
                'id' => 'clinical-note-'.$note->id,
                'event' => 'dental_chart.clinical_note',
                'title' => $note->title ?? str($note->note_type)->replace('_', ' ')->title()->toString(),
                'description' => [
                    'note_uuid' => $note->uuid,
                    'tooth_number' => $note->tooth_number,
                    'surface' => $note->surface,
                    'body' => $note->body,
                ],
                'occurred_at' => $note->created_at?->toISOString(),
                'actor_id' => $note->created_by,
            ]);

        $consentEvents = PatientConsent::query()
            ->whereBelongsTo($patient)
            ->latest('updated_at')
            ->limit(100)
            ->get()
            ->map(fn (PatientConsent $consent): array => [
                'id' => 'consent-'.$consent->id,
                'event' => 'consent_forms.'.$consent->status,
                'title' => 'Consent - '.$consent->title,
                'description' => [
                    'consent_uuid' => $consent->uuid,
                    'template_code' => $consent->template_code,
                    'template_version' => $consent->template_version,
                    'status' => $consent->status,
                    'signed_at' => $consent->signed_at?->toISOString(),
                    'revoked_at' => $consent->revoked_at?->toISOString(),
                ],
                'occurred_at' => ($consent->revoked_at ?? $consent->signed_at ?? $consent->updated_at)?->toISOString(),
                'actor_id' => $consent->updated_by,
            ]);

        $appointmentEvents = Appointment::query()
            ->whereBelongsTo($patient)
            ->latest('updated_at')
            ->limit(100)
            ->get()
            ->map(fn (Appointment $appointment): array => [
                'id' => 'appointment-'.$appointment->id,
                'event' => 'appointments.'.$appointment->status,
                'title' => $appointment->title,
                'description' => [
                    'start_at' => $appointment->start_at?->toISOString(),
                    'end_at' => $appointment->end_at?->toISOString(),
                    'doctor_id' => $appointment->doctor_id,
                    'chair_id' => $appointment->chair_id,
                    'status' => $appointment->status,
                ],
                'occurred_at' => $appointment->updated_at?->toISOString(),
                'actor_id' => $appointment->updated_by,
            ]);

        $visitEvents = Visit::query()
            ->whereBelongsTo($patient)
            ->latest('visit_date')
            ->limit(100)
            ->get()
            ->map(fn (Visit $visit): array => [
                'id' => 'visit-'.$visit->id,
                'event' => 'visits.'.$visit->status,
                'title' => 'Visit - '.str($visit->status)->replace('_', ' ')->title()->toString(),
                'description' => [
                    'visit_uuid' => $visit->uuid,
                    'doctor_id' => $visit->doctor_id,
                    'chief_complaint' => $visit->chief_complaint,
                    'diagnosis' => $visit->diagnosis,
                    'treatment_done' => $visit->treatment_done,
                    'status' => $visit->status,
                ],
                'occurred_at' => $visit->visit_date?->toISOString(),
                'actor_id' => $visit->updated_by,
            ]);

        $treatmentPlanEvents = TreatmentPlan::query()
            ->whereBelongsTo($patient)
            ->latest('updated_at')
            ->limit(100)
            ->get()
            ->map(fn (TreatmentPlan $plan): array => [
                'id' => $plan->id,
                'event' => 'treatment_plans.'.$plan->status,
                'title' => $plan->plan_number.' - '.$plan->title,
                'description' => [
                    'treatment_plan_uuid' => $plan->uuid,
                    'status' => $plan->status,
                    'approval_status' => $plan->approval_status,
                    'progress_percent' => $plan->progress_percent,
                    'estimated_total' => (float) $plan->estimated_total,
                ],
                'occurred_at' => $plan->updated_at?->toISOString(),
                'actor_id' => $plan->updated_by,
            ]);

        $events = $auditEvents
            ->concat($toothEvents)
            ->concat($attachmentEvents)
            ->concat($labEvents)
            ->concat($prescriptionEvents)
            ->concat($clinicalNoteEvents)
            ->concat($consentEvents)
            ->concat($appointmentEvents)
            ->concat($visitEvents)
            ->concat($treatmentPlanEvents)
            ->sortByDesc('occurred_at')
            ->values()
            ->take(100);

        return ApiResponse::success($events);
    }

    public function updateMedicalHistory(UpdateMedicalHistoryRequest $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $patient = $this->patientService->updateMedicalHistory($patient, $request->validated(), $actor);

        return ApiResponse::success(new PatientResource($patient), 'Medical history updated.');
    }

    private function applySort(Builder $query, string $sort): void
    {
        match ($sort) {
            'name' => $query->orderBy('full_name'),
            'last_visit', 'debt_amount' => $query->latest('updated_at'),
            default => $query->latest(),
        };
    }

    private function money(mixed $value): string
    {
        return number_format((float) $value, 2);
    }

    private function moneyValue(mixed $value): float
    {
        return round((float) $value, 2);
    }

    private function applyOpenInvoiceFilter(Builder $query): Builder
    {
        return $query->where(function (Builder $openInvoices): void {
            $openInvoices->whereIn('status', ['unpaid', 'partially_paid', 'overdue'])
                ->orWhere('remaining_amount', '>', 0);
        });
    }
}
