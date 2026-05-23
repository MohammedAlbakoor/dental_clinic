<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\DentalChart\StoreDentalChartItemRequest;
use App\Http\Requests\DentalChart\StoreToothEventRequest;
use App\Http\Requests\DentalChart\UpdateDentalChartItemRequest;
use App\Http\Resources\ClinicalAttachmentResource;
use App\Http\Resources\ClinicalLabCaseResource;
use App\Http\Resources\ClinicalNoteResource;
use App\Http\Resources\ClinicalPrescriptionResource;
use App\Http\Resources\DentalChartItemResource;
use App\Http\Resources\AppointmentResource;
use App\Http\Resources\TreatmentPlanItemResource;
use App\Http\Resources\ToothEventResource;
use App\Http\Resources\VisitResource;
use App\Models\Appointment;
use App\Models\ClinicalAttachment;
use App\Models\ClinicalLabCase;
use App\Models\ClinicalNote;
use App\Models\ClinicalPrescription;
use App\Models\DentalChartItem;
use App\Models\Patient;
use App\Models\ToothEvent;
use App\Models\TreatmentPlanItem;
use App\Models\User;
use App\Models\Visit;
use App\Rules\SafeAttachmentFile;
use App\Services\DentalChart\DentalChartService;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use App\Support\SafeStoragePath;
use App\Support\Permissions\PermissionKey;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\Response;

class DentalChartController extends ApiController
{
    public function __construct(
        private readonly DentalChartService $dentalChartService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function show(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $items = DentalChartItem::query()
            ->with(['patient', 'doctor', 'surfaces'])
            ->withCount(['attachments', 'labCases', 'prescriptions', 'clinicalNotes'])
            ->whereBelongsTo($patient)
            ->when(
                ! $request->boolean('show_history'),
                fn (Builder $query) => $query->where('status', '!=', 'historical'),
            )
            ->when(
                $request->filled('dentition_type') && $request->string('dentition_type')->toString() !== 'mixed',
                fn (Builder $query) => $query->where('dentition_type', $request->string('dentition_type')->toString()),
            )
            ->when(
                $request->filled('tooth_number'),
                fn (Builder $query) => $query->where('tooth_number', $request->string('tooth_number')->toString()),
            )
            ->when(
                $request->filled('surface'),
                function (Builder $query) use ($request): void {
                    $surface = $request->string('surface')->toString();
                    $query->where(fn (Builder $nested) => $nested
                        ->where('surface', $surface)
                        ->orWhereHas('surfaces', fn (Builder $surfaces) => $surfaces->where('surface', $surface)));
                },
            )
            ->when(
                $request->filled('condition_code'),
                fn (Builder $query) => $query->where('condition_code', $request->string('condition_code')->toString()),
            )
            ->when(
                $request->filled('status'),
                fn (Builder $query) => $query->where('status', $request->string('status')->toString()),
            )
            ->when(
                $request->filled('severity'),
                fn (Builder $query) => $query->where('severity', $request->string('severity')->toString()),
            )
            ->when(
                $request->filled('doctor_id'),
                fn (Builder $query) => $query->where('doctor_id', $request->integer('doctor_id')),
            )
            ->when(
                $request->filled('from'),
                fn (Builder $query) => $query->where('updated_at', '>=', $request->date('from')),
            )
            ->when(
                $request->filled('to'),
                fn (Builder $query) => $query->where('updated_at', '<=', $request->date('to')),
            )
            ->when($request->boolean('has_attachments'), fn (Builder $query) => $query->has('attachments'))
            ->when($request->boolean('has_lab_cases'), fn (Builder $query) => $query->has('labCases'))
            ->when($request->boolean('has_prescriptions'), fn (Builder $query) => $query->has('prescriptions'))
            ->when($request->boolean('has_notes'), fn (Builder $query) => $query->has('clinicalNotes'))
            ->orderBy('tooth_number')
            ->latest()
            ->get();

        return ApiResponse::success([
            'patient_uuid' => $patient->uuid,
            'items' => DentalChartItemResource::collection($items),
            'conditions' => $this->dentalChartService->conditionDefinitions(),
            'surfaces' => config('dental_chart.surfaces'),
            'statuses' => config('dental_chart.statuses'),
            'severities' => config('dental_chart.severities'),
            'status_colors' => config('dental_chart.status_colors'),
            'linked_counts' => [
                'attachments' => ClinicalAttachment::query()->whereBelongsTo($patient)->count(),
                'lab_cases' => ClinicalLabCase::query()->whereBelongsTo($patient)->count(),
                'prescriptions' => ClinicalPrescription::query()->whereBelongsTo($patient)->count(),
                'notes' => ClinicalNote::query()->whereBelongsTo($patient)->count(),
            ],
        ]);
    }

    public function storeItem(StoreDentalChartItemRequest $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $item = $this->dentalChartService->createItem($patient, $data, $actor);

        return ApiResponse::created(new DentalChartItemResource($item), 'Dental chart item created.');
    }

    public function updateItem(UpdateDentalChartItemRequest $request, DentalChartItem $dentalChartItem): JsonResponse
    {
        $dentalChartItem->loadMissing('patient');
        abort_unless($dentalChartItem->patient && $this->accessScope->canAccessPatient($dentalChartItem->patient, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $dentalChartItem->sync_version) {
            return ApiResponse::error(
                message: 'Dental chart item has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new DentalChartItemResource($dentalChartItem->load('patient', 'doctor')))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $item = $this->dentalChartService->updateItem($dentalChartItem, $data, $actor);

        return ApiResponse::success(new DentalChartItemResource($item), 'Dental chart item updated.');
    }

    public function destroyItem(Request $request, DentalChartItem $dentalChartItem): JsonResponse
    {
        $dentalChartItem->loadMissing('patient');
        abort_unless($dentalChartItem->patient && $this->accessScope->canAccessPatient($dentalChartItem->patient, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->dentalChartService->deleteItem($dentalChartItem, $actor);

        return ApiResponse::success(message: 'Dental chart item archived.');
    }

    public function toothTimeline(Request $request, Patient $patient, string $toothNumber): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $events = ToothEvent::query()
            ->whereBelongsTo($patient)
            ->where('tooth_number', $toothNumber)
            ->latest('created_at')
            ->limit(100)
            ->get();

        return ApiResponse::success(ToothEventResource::collection($events));
    }

    public function storeToothEvent(
        StoreToothEventRequest $request,
        Patient $patient,
        string $toothNumber,
    ): JsonResponse {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $event = $this->dentalChartService->createEvent(
            patient: $patient,
            toothNumber: $toothNumber,
            data: $data,
            actor: $actor,
        );

        return ApiResponse::created(new ToothEventResource($event), 'Tooth event created.');
    }

    public function toothContext(Request $request, Patient $patient, string $toothNumber): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $user = $request->user();
        $canViewFinancial = $user?->hasPermission(PermissionKey::PATIENTS_FINANCIAL_VIEW) ?? false;
        $canViewVisits = $user?->hasPermission(PermissionKey::VISITS_VIEW) ?? false;
        $canViewAppointments = $user?->hasPermission(PermissionKey::APPOINTMENTS_VIEW) ?? false;
        $canViewTreatmentPlans = $user?->hasPermission(PermissionKey::TREATMENT_PLANS_VIEW) ?? false;
        $context = $this->dentalChartService->toothContext($patient, $toothNumber, $user);

        $visits = $canViewVisits
            ? Visit::query()
                ->with(['patient', 'doctor', 'appointment', 'teeth'])
                ->whereBelongsTo($patient)
                ->whereHas('teeth', fn (Builder $query) => $query->where('tooth_number', $toothNumber))
                ->tap(fn (Builder $query) => $this->accessScope->applyVisit($query, $user))
                ->latest('visit_date')
                ->limit(25)
                ->get()
            : collect();

        $appointmentIds = $visits
            ->pluck('appointment_id')
            ->filter()
            ->unique()
            ->values();
        $appointments = $canViewAppointments
            ? Appointment::query()
                ->with(['patient', 'doctor'])
                ->whereBelongsTo($patient)
                ->where(function (Builder $query) use ($toothNumber, $appointmentIds): void {
                    $query->whereHas('visits.teeth', fn (Builder $teeth) => $teeth->where('tooth_number', $toothNumber));
                    if ($appointmentIds->isNotEmpty()) {
                        $query->orWhereIn('id', $appointmentIds);
                    }
                })
                ->tap(fn (Builder $query) => $this->accessScope->applyAppointment($query, $user))
                ->latest('start_at')
                ->limit(25)
                ->get()
            : collect();

        $treatmentPlanItems = $canViewTreatmentPlans
            ? TreatmentPlanItem::query()
                ->with(['plan', 'stage', 'patient', 'dentalChartItem', 'visit', 'invoiceItems', 'service'])
                ->whereBelongsTo($patient)
                ->where('tooth_number', $toothNumber)
                ->whereHas('plan', fn (Builder $query) => $this->accessScope->applyTreatmentPlan($query, $user))
                ->latest()
                ->limit(25)
                ->get()
            : collect();

        return ApiResponse::success([
            'financial_summary' => $canViewFinancial ? $context['financial_summary'] : null,
            'diagnoses' => $context['diagnoses'],
            'procedures' => $canViewVisits ? $context['procedures'] : [],
            'attachments' => ClinicalAttachmentResource::collection($context['attachments']),
            'lab_cases' => ClinicalLabCaseResource::collection($context['lab_cases']),
            'prescriptions' => ClinicalPrescriptionResource::collection($context['prescriptions']),
            'notes' => ClinicalNoteResource::collection($context['notes']),
            'visits' => VisitResource::collection($visits),
            'appointments' => AppointmentResource::collection($appointments),
            'treatment_plan_items' => TreatmentPlanItemResource::collection($treatmentPlanItems),
            'history' => $context['history'],
        ]);
    }

    public function export(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $data = $request->validate([
            'format' => ['nullable', 'in:json,csv'],
            'tooth_number' => ['nullable', 'string', 'max:16'],
        ]);
        $format = $data['format'] ?? 'json';
        $payload = $this->dentalChartService->exportPayload($patient, $data);
        $content = $format === 'csv'
            ? $this->chartCsv($payload)
            : json_encode($payload, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES);

        return ApiResponse::success([
            'filename' => "dental-chart-{$patient->uuid}.{$format}",
            'mime_type' => $format === 'csv' ? 'text/csv' : 'application/json',
            'content_base64' => base64_encode((string) $content),
        ]);
    }

    public function attachments(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $rows = ClinicalAttachment::query()
            ->with(['patient', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem'])
            ->whereBelongsTo($patient)
            ->when($request->filled('tooth_number'), fn (Builder $query) => $query->where('tooth_number', $request->string('tooth_number')->toString()))
            ->when($request->filled('type'), fn (Builder $query) => $query->where('type', $request->string('type')->toString()))
            ->when($request->filled('visit_id'), fn (Builder $query) => $query->where('visit_id', $request->integer('visit_id')))
            ->when($request->filled('visit_uuid'), fn (Builder $query) => $query->whereHas('visit', fn (Builder $visit) => $visit->where('uuid', $request->string('visit_uuid')->toString())))
            ->latest()
            ->get();

        return ApiResponse::success(ClinicalAttachmentResource::collection($rows));
    }

    public function storeAttachment(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $data = $request->validate($this->attachmentRules(requireFile: true));
        /** @var User|null $actor */
        $actor = $request->user();
        $attachment = $this->dentalChartService->createAttachment($patient, $data, $request->file('file'), $actor);

        return ApiResponse::created(new ClinicalAttachmentResource($attachment), 'Clinical attachment created.');
    }

    public function updateAttachment(Request $request, ClinicalAttachment $clinicalAttachment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessClinicalAttachment($clinicalAttachment, $request->user()), 404);

        $data = $request->validate($this->attachmentRules(requireFile: false));
        if ($request->filled('sync_version') && $request->integer('sync_version') !== $clinicalAttachment->sync_version) {
            return ApiResponse::error(
                message: 'Clinical attachment has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new ClinicalAttachmentResource($clinicalAttachment->load([
                        'patient',
                        'dentalChartItem',
                        'visit',
                        'treatmentPlan',
                        'treatmentPlanItem',
                    ])))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $attachment = $this->dentalChartService->updateAttachment($clinicalAttachment, $data, $request->file('file'), $actor);

        return ApiResponse::success(new ClinicalAttachmentResource($attachment), 'Clinical attachment updated.');
    }

    public function destroyAttachment(Request $request, ClinicalAttachment $clinicalAttachment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessClinicalAttachment($clinicalAttachment, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->dentalChartService->deleteAttachment($clinicalAttachment, $actor);

        return ApiResponse::success(message: 'Clinical attachment archived.');
    }

    public function downloadAttachment(ClinicalAttachment $clinicalAttachment)
    {
        abort_unless($this->accessScope->canAccessClinicalAttachment($clinicalAttachment, request()->user()), 404);
        abort_unless(SafeStoragePath::isPrivateArtifactPath(
            $clinicalAttachment->storage_disk,
            $clinicalAttachment->storage_path,
            ['clinical_attachments/'],
        ), 404);
        abort_unless(Storage::disk($clinicalAttachment->storage_disk)->exists($clinicalAttachment->storage_path), 404);

        return Storage::disk($clinicalAttachment->storage_disk)
            ->download($clinicalAttachment->storage_path, SafeAttachmentFile::cleanDownloadName($clinicalAttachment->original_filename));
    }

    public function labCases(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $rows = $this->labCaseQuery($request)
            ->whereBelongsTo($patient)
            ->latest()
            ->get();

        return ApiResponse::success(ClinicalLabCaseResource::collection($rows));
    }

    public function allLabCases(Request $request): JsonResponse
    {
        $rows = $this->labCaseQuery($request)
            ->whereHas('patient', fn (Builder $patient): Builder => $this->accessScope->applyPatient($patient, $request->user()))
            ->latest()
            ->limit(min(max($request->integer('limit', 100), 1), 200))
            ->get();

        return ApiResponse::success(ClinicalLabCaseResource::collection($rows));
    }

    public function labCaseSummary(Request $request): JsonResponse
    {
        $base = fn (): Builder => $this->labCaseQuery($request)
            ->whereHas('patient', fn (Builder $patient): Builder => $this->accessScope->applyPatient($patient, $request->user()));

        $unreceived = $base()
            ->whereNotIn('status', ['cancelled', 'fitted'])
            ->whereNull('received_at')
            ->whereNull('delivered_at');
        $receivedUnfitted = $base()
            ->whereNotIn('status', ['cancelled', 'fitted'])
            ->where(fn (Builder $query): Builder => $query->whereNotNull('received_at')->orWhereNotNull('delivered_at'))
            ->whereNull('fitted_at');
        $fittedUninvoiced = $base()
            ->where(fn (Builder $query): Builder => $query->where('status', 'fitted')->orWhereNotNull('fitted_at'))
            ->whereDoesntHave('invoiceItems');

        $limit = min(max($request->integer('limit', 20), 1), 50);

        return ApiResponse::success([
            'unreceived' => [
                'count' => (clone $unreceived)->count(),
                'items' => ClinicalLabCaseResource::collection((clone $unreceived)->latest()->limit($limit)->get()),
            ],
            'received_unfitted' => [
                'count' => (clone $receivedUnfitted)->count(),
                'items' => ClinicalLabCaseResource::collection((clone $receivedUnfitted)->latest()->limit($limit)->get()),
            ],
            'fitted_uninvoiced' => [
                'count' => (clone $fittedUninvoiced)->count(),
                'items' => ClinicalLabCaseResource::collection((clone $fittedUninvoiced)->latest()->limit($limit)->get()),
            ],
        ]);
    }

    public function storeLabCase(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $data = $request->validate($this->labCaseRules());
        /** @var User|null $actor */
        $actor = $request->user();
        $case = $this->dentalChartService->createLabCase($patient, $data, $actor);

        return ApiResponse::created(new ClinicalLabCaseResource($case), 'Clinical lab case created.');
    }

    public function updateLabCase(Request $request, ClinicalLabCase $clinicalLabCase): JsonResponse
    {
        $clinicalLabCase->loadMissing('patient');
        abort_unless($clinicalLabCase->patient && $this->accessScope->canAccessPatient($clinicalLabCase->patient, $request->user()), 404);

        $data = $request->validate($this->labCaseRules(required: false));
        /** @var User|null $actor */
        $actor = $request->user();
        $case = $this->dentalChartService->updateLabCase($clinicalLabCase, $data, $actor);

        return ApiResponse::success(new ClinicalLabCaseResource($case), 'Clinical lab case updated.');
    }

    public function destroyLabCase(Request $request, ClinicalLabCase $clinicalLabCase): JsonResponse
    {
        $clinicalLabCase->loadMissing('patient');
        abort_unless($clinicalLabCase->patient && $this->accessScope->canAccessPatient($clinicalLabCase->patient, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->dentalChartService->deleteLabCase($clinicalLabCase, $actor);

        return ApiResponse::success(message: 'Clinical lab case archived.');
    }

    public function prescriptions(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $rows = ClinicalPrescription::query()
            ->with(['patient', 'doctor', 'items', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem'])
            ->whereBelongsTo($patient)
            ->when($request->filled('tooth_number'), fn (Builder $query) => $query->where('tooth_number', $request->string('tooth_number')->toString()))
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('visit_id'), fn (Builder $query) => $query->where('visit_id', $request->integer('visit_id')))
            ->when($request->filled('visit_uuid'), fn (Builder $query) => $query->whereHas('visit', fn (Builder $visit) => $visit->where('uuid', $request->string('visit_uuid')->toString())))
            ->latest('issued_at')
            ->get();

        return ApiResponse::success(ClinicalPrescriptionResource::collection($rows));
    }

    public function storePrescription(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $data = $request->validate($this->prescriptionRules());
        /** @var User|null $actor */
        $actor = $request->user();
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $prescription = $this->dentalChartService->createPrescription($patient, $data, $actor);

        return ApiResponse::created(new ClinicalPrescriptionResource($prescription), 'Clinical prescription created.');
    }

    public function updatePrescription(Request $request, ClinicalPrescription $clinicalPrescription): JsonResponse
    {
        $clinicalPrescription->loadMissing('patient');
        abort_unless($clinicalPrescription->patient && $this->accessScope->canAccessPatient($clinicalPrescription->patient, $request->user()), 404);

        $data = $request->validate($this->prescriptionRules(required: false));
        /** @var User|null $actor */
        $actor = $request->user();
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $prescription = $this->dentalChartService->updatePrescription($clinicalPrescription, $data, $actor);

        return ApiResponse::success(new ClinicalPrescriptionResource($prescription), 'Clinical prescription updated.');
    }

    public function destroyPrescription(Request $request, ClinicalPrescription $clinicalPrescription): JsonResponse
    {
        $clinicalPrescription->loadMissing('patient');
        abort_unless($clinicalPrescription->patient && $this->accessScope->canAccessPatient($clinicalPrescription->patient, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->dentalChartService->deletePrescription($clinicalPrescription, $actor);

        return ApiResponse::success(message: 'Clinical prescription archived.');
    }

    public function clinicalNotes(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $rows = ClinicalNote::query()
            ->with(['patient', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem'])
            ->whereBelongsTo($patient)
            ->when($request->filled('tooth_number'), fn (Builder $query) => $query->where('tooth_number', $request->string('tooth_number')->toString()))
            ->when($request->filled('note_type'), fn (Builder $query) => $query->where('note_type', $request->string('note_type')->toString()))
            ->when($request->filled('visit_id'), fn (Builder $query) => $query->where('visit_id', $request->integer('visit_id')))
            ->when($request->filled('visit_uuid'), fn (Builder $query) => $query->whereHas('visit', fn (Builder $visit) => $visit->where('uuid', $request->string('visit_uuid')->toString())))
            ->latest()
            ->get();

        return ApiResponse::success(ClinicalNoteResource::collection($rows));
    }

    public function storeClinicalNote(Request $request, Patient $patient): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPatient($patient, $request->user()), 404);

        $data = $request->validate($this->clinicalNoteRules());
        /** @var User|null $actor */
        $actor = $request->user();
        $note = $this->dentalChartService->createClinicalNote($patient, $data, $actor);

        return ApiResponse::created(new ClinicalNoteResource($note), 'Clinical note created.');
    }

    public function updateClinicalNote(Request $request, ClinicalNote $clinicalNote): JsonResponse
    {
        $clinicalNote->loadMissing('patient');
        abort_unless($clinicalNote->patient && $this->accessScope->canAccessPatient($clinicalNote->patient, $request->user()), 404);

        $data = $request->validate($this->clinicalNoteRules(required: false));
        /** @var User|null $actor */
        $actor = $request->user();
        $note = $this->dentalChartService->updateClinicalNote($clinicalNote, $data, $actor);

        return ApiResponse::success(new ClinicalNoteResource($note), 'Clinical note updated.');
    }

    public function destroyClinicalNote(Request $request, ClinicalNote $clinicalNote): JsonResponse
    {
        $clinicalNote->loadMissing('patient');
        abort_unless($clinicalNote->patient && $this->accessScope->canAccessPatient($clinicalNote->patient, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->dentalChartService->deleteClinicalNote($clinicalNote, $actor);

        return ApiResponse::success(message: 'Clinical note archived.');
    }

    public function conditions(): JsonResponse
    {
        return ApiResponse::success([
            'conditions' => $this->dentalChartService->conditionDefinitions(),
            'surfaces' => config('dental_chart.surfaces'),
            'statuses' => config('dental_chart.statuses'),
            'severities' => config('dental_chart.severities'),
            'dentitions' => config('dental_chart.dentitions'),
            'event_types' => config('dental_chart.event_types'),
            'status_colors' => config('dental_chart.status_colors'),
        ]);
    }

    private function chartCsv(array $payload): string
    {
        $handle = fopen('php://temp', 'r+');
        fputcsv($handle, ['tooth_number', 'dentition_type', 'surface', 'condition', 'status', 'severity', 'notes', 'updated_at']);
        foreach ($payload['items'] as $item) {
            fputcsv($handle, [
                $item['tooth_number'] ?? '',
                $item['dentition_type'] ?? '',
                $item['surface'] ?? '',
                $item['condition_code'] ?? '',
                $item['status'] ?? '',
                $item['severity'] ?? '',
                $item['notes'] ?? '',
                $item['updated_at'] ?? '',
            ]);
        }
        rewind($handle);

        return stream_get_contents($handle) ?: '';
    }

    private function attachmentRules(bool $requireFile): array
    {
        return [
            'file' => [$requireFile ? 'required' : 'nullable', 'file', 'max:51200', new SafeAttachmentFile],
            'uuid' => ['nullable', 'uuid'],
            ...$this->clinicalLinkRules(),
            'type' => ['required', Rule::in(['image', 'xray', 'document'])],
            'category' => ['nullable', 'string', 'max:120'],
            'title' => ['nullable', 'string', 'max:255'],
            'notes' => ['nullable', 'string', 'max:5000'],
            'taken_at' => ['nullable', 'date'],
            'sync_version' => ['nullable', 'integer', 'min:1'],
        ];
    }

    private function labCaseRules(bool $required = true): array
    {
        $workType = $required ? 'required' : 'sometimes';

        return [
            ...$this->clinicalLinkRules(),
            'doctor_id' => ['nullable', 'integer', 'exists:doctors,id'],
            'service_id' => ['nullable', 'integer', 'exists:services,id'],
            'lab_supplier_id' => ['nullable', 'integer', 'exists:suppliers,id'],
            'lab_supplier_uuid' => ['nullable', 'uuid', 'exists:suppliers,uuid'],
            'lab_supplier_invoice_number' => ['nullable', 'string', 'max:120'],
            'expected_lab_cost' => ['nullable', 'numeric', 'min:0'],
            'actual_lab_cost' => ['nullable', 'numeric', 'min:0'],
            'lab_invoice_paid_amount' => ['nullable', 'numeric', 'min:0'],
            'lab_invoice_payment_method' => ['nullable', Rule::in(config('accounting.payment_methods'))],
            'cashbox_id' => ['nullable', 'integer', 'exists:cashboxes,id'],
            'cashbox_uuid' => ['nullable', 'string', 'exists:cashboxes,uuid'],
            'bank_account_id' => ['nullable', 'integer', 'exists:bank_accounts,id'],
            'bank_account_uuid' => ['nullable', 'string', 'exists:bank_accounts,uuid'],
            'tooth_numbers' => ['nullable', 'array'],
            'tooth_numbers.*' => ['string', 'max:16'],
            'lab_name' => ['nullable', 'string', 'max:255'],
            'work_type' => [$workType, 'string', 'max:160'],
            'shade' => ['nullable', 'string', 'max:80'],
            'measurements' => ['nullable', 'string', 'max:10000'],
            'sent_at' => ['nullable', 'date'],
            'due_at' => ['nullable', 'date'],
            'delivered_at' => ['nullable', 'date'],
            'received_at' => ['nullable', 'date'],
            'fitted_at' => ['nullable', 'date'],
            'status' => ['nullable', Rule::in(['draft', 'sent', 'received', 'fitted', 'cancelled', 'requested', 'in_progress', 'delivered'])],
            'cost' => ['nullable', 'numeric', 'min:0'],
            'doctor_notes' => ['nullable', 'string', 'max:10000'],
            'lab_notes' => ['nullable', 'string', 'max:10000'],
            'notes' => ['nullable', 'string', 'max:5000'],
        ];
    }

    private function labCaseQuery(Request $request): Builder
    {
        return ClinicalLabCase::query()
            ->with(['patient', 'doctor', 'service', 'labSupplier', 'labPurchase', 'dentalChartItem', 'visit', 'treatmentPlan', 'treatmentPlanItem'])
            ->when($request->filled('patient_uuid'), fn (Builder $query) => $query->whereHas('patient', fn (Builder $patient) => $patient->where('uuid', $request->string('patient_uuid')->toString())))
            ->when($request->filled('tooth_number'), function (Builder $query) use ($request): void {
                $toothNumber = $request->string('tooth_number')->toString();
                $query->where(function (Builder $nested) use ($toothNumber): void {
                    $nested->where('tooth_number', $toothNumber)
                        ->orWhereJsonContains('tooth_numbers', $toothNumber);
                });
            })
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('lab_name'), fn (Builder $query) => $query->where('lab_name', 'like', '%'.$request->string('lab_name')->toString().'%'))
            ->when($request->filled('lab_supplier_id'), fn (Builder $query) => $query->where('lab_supplier_id', $request->integer('lab_supplier_id')))
            ->when($request->filled('doctor_id'), fn (Builder $query) => $query->where('doctor_id', $request->integer('doctor_id')))
            ->when($request->filled('service_id'), fn (Builder $query) => $query->where('service_id', $request->integer('service_id')))
            ->when($request->filled('from_date'), fn (Builder $query) => $query->whereDate('due_at', '>=', $request->date('from_date')))
            ->when($request->filled('to_date'), fn (Builder $query) => $query->whereDate('due_at', '<=', $request->date('to_date')))
            ->when($request->filled('visit_id'), fn (Builder $query) => $query->where('visit_id', $request->integer('visit_id')))
            ->when($request->filled('visit_uuid'), fn (Builder $query) => $query->whereHas('visit', fn (Builder $visit) => $visit->where('uuid', $request->string('visit_uuid')->toString())));
    }

    private function prescriptionRules(bool $required = true): array
    {
        $itemsRule = $required ? ['required', 'array', 'min:1'] : ['nullable', 'array'];

        return [
            ...$this->clinicalLinkRules(),
            'doctor_id' => ['nullable', 'integer', 'min:1'],
            'prescription_number' => ['nullable', 'string', 'max:80'],
            'diagnosis' => ['nullable', 'string', 'max:2000'],
            'instructions' => ['nullable', 'string', 'max:5000'],
            'status' => ['nullable', Rule::in(['draft', 'active', 'dispensed', 'cancelled', 'expired'])],
            'issued_at' => ['nullable', 'date'],
            'expires_at' => ['nullable', 'date'],
            'notes' => ['nullable', 'string', 'max:5000'],
            'items' => $itemsRule,
            'items.*.uuid' => ['nullable', 'uuid'],
            'items.*.medication_name' => ['required_with:items', 'string', 'max:255'],
            'items.*.dosage' => ['nullable', 'string', 'max:120'],
            'items.*.frequency' => ['nullable', 'string', 'max:120'],
            'items.*.duration' => ['nullable', 'string', 'max:120'],
            'items.*.quantity' => ['nullable', 'string', 'max:120'],
            'items.*.instructions' => ['nullable', 'string', 'max:1000'],
            'items.*.sync_version' => ['nullable', 'integer', 'min:1'],
        ];
    }

    private function clinicalNoteRules(bool $required = true): array
    {
        return [
            ...$this->clinicalLinkRules(),
            'note_type' => ['nullable', Rule::in(['clinical', 'private', 'billing', 'follow_up'])],
            'title' => ['nullable', 'string', 'max:255'],
            'body' => [$required ? 'required' : 'sometimes', 'string', 'max:10000'],
            'visibility' => ['nullable', Rule::in(['clinical', 'private'])],
        ];
    }

    private function clinicalLinkRules(): array
    {
        return [
            'tooth_number' => ['nullable', 'string', 'max:16'],
            'dentition_type' => ['nullable', Rule::in(config('dental_chart.dentitions'))],
            'surface' => ['nullable', Rule::in(config('dental_chart.surfaces'))],
            'dental_chart_item_id' => ['nullable', 'integer', 'exists:dental_chart_items,id'],
            'dental_chart_item_uuid' => ['nullable', 'uuid', 'exists:dental_chart_items,uuid'],
            'visit_id' => ['nullable', 'integer', 'exists:visits,id'],
            'visit_uuid' => ['nullable', 'uuid', 'exists:visits,uuid'],
            'treatment_plan_id' => ['nullable', 'integer', 'exists:treatment_plans,id'],
            'treatment_plan_uuid' => ['nullable', 'uuid', 'exists:treatment_plans,uuid'],
            'treatment_plan_item_id' => ['nullable', 'integer', 'exists:treatment_plan_items,id'],
            'treatment_plan_item_uuid' => ['nullable', 'uuid', 'exists:treatment_plan_items,uuid'],
        ];
    }
}
