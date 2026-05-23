<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Appointments\CalendarAvailabilityRequest;
use App\Http\Requests\Appointments\CancelAppointmentRequest;
use App\Http\Requests\Appointments\RescheduleAppointmentRequest;
use App\Http\Requests\Appointments\StoreAppointmentRequest;
use App\Http\Requests\Appointments\UpdateAppointmentRequest;
use App\Http\Resources\AppointmentResource;
use App\Models\Appointment;
use App\Models\Invoice;
use App\Models\User;
use App\Models\Visit;
use App\Services\Appointments\AppointmentService;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class AppointmentController extends ApiController
{
    public function __construct(
        private readonly AppointmentService $appointmentService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $appointments = Appointment::query()
            ->with(['patient', 'doctor', 'branch'])
            ->tap(fn (Builder $query) => $this->accessScope->applyAppointment($query, $request->user()))
            ->when($request->filled('from'), fn (Builder $query) => $query->where('end_at', '>=', $request->date('from')))
            ->when($request->filled('to'), fn (Builder $query) => $query->where('start_at', '<=', $request->date('to')))
            ->when($request->filled('doctor_id'), fn (Builder $query) => $query->where('doctor_id', $request->integer('doctor_id')))
            ->when($request->filled('doctor_uuid'), fn (Builder $query) => $query->whereHas('doctor', fn (Builder $doctorQuery) => $doctorQuery->where('uuid', $request->string('doctor_uuid')->toString())))
            ->when($request->filled('chair_id'), fn (Builder $query) => $query->where('chair_id', $request->integer('chair_id')))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->when($request->filled('patient_uuid'), fn (Builder $query) => $query->whereHas('patient', fn (Builder $patientQuery) => $patientQuery->where('uuid', $request->string('patient_uuid')->toString())))
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->boolean('waiting_list'), fn (Builder $query) => $query->where('is_waiting_list', true))
            ->orderBy('start_at');

        $paginated = $appointments
            ->paginate($this->perPage($request))
            ->through(fn (Appointment $appointment): AppointmentResource => new AppointmentResource($appointment));

        return ApiResponse::paginated($paginated, meta: [
            'statuses' => config('appointments.statuses'),
            'confirmation_statuses' => config('appointments.confirmation_statuses'),
            'appointment_types' => config('appointments.appointment_types'),
            'status_colors' => config('appointments.status_colors'),
            'working_hours' => config('appointments.working_hours'),
        ]);
    }

    public function store(StoreAppointmentRequest $request): JsonResponse
    {
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($request->user(), $data['branch_id'] ?? null), 404);
        abort_unless($this->accessScope->isDoctorAllowed($request->user(), $data['doctor_id'] ?? null), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $appointment = $this->appointmentService->create($data, $actor);

        return ApiResponse::created(new AppointmentResource($appointment), 'Appointment created.');
    }

    public function show(Request $request, Appointment $appointment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessAppointment($appointment, $request->user()), 404);

        return ApiResponse::success(new AppointmentResource($appointment->load('patient', 'doctor', 'branch', 'statusLogs')));
    }

    public function financialSummary(Request $request, Appointment $appointment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessAppointment($appointment, $request->user()), 404);

        $visits = Visit::query()
            ->where(function (Builder $query) use ($appointment): void {
                $query->where('appointment_id', $appointment->id);

                if ($appointment->visit_id !== null) {
                    $query->orWhere('id', $appointment->visit_id);
                }
            })
            ->tap(fn (Builder $query) => $this->accessScope->applyVisit($query, $request->user()))
            ->orderByDesc('visit_date')
            ->get();

        $visitIds = $visits->pluck('id')->all();

        $invoices = $visitIds === []
            ? collect()
            : Invoice::query()
                ->whereIn('visit_id', $visitIds)
                ->whereNotIn('status', ['cancelled', 'voided'])
                ->tap(fn (Builder $query) => $this->accessScope->applyInvoice($query, $request->user()))
                ->orderByDesc('invoice_date')
                ->get();

        $visitUuidById = $visits->pluck('uuid', 'id');

        return ApiResponse::success([
            'appointment_uuid' => $appointment->uuid,
            'invoice_total' => round((float) $invoices->sum('total'), 2),
            'paid_amount' => round((float) $invoices->sum('paid_amount'), 2),
            'remaining_amount' => round((float) $invoices->sum('remaining_amount'), 2),
            'visit_count' => $visits->count(),
            'invoice_count' => $invoices->count(),
            'visits' => $visits->map(fn (Visit $visit): array => [
                'id' => $visit->id,
                'uuid' => $visit->uuid,
                'visit_date' => $visit->visit_date?->toISOString(),
                'status' => $visit->status,
            ])->values(),
            'invoices' => $invoices->map(fn (Invoice $invoice): array => [
                'id' => $invoice->id,
                'uuid' => $invoice->uuid,
                'invoice_number' => $invoice->invoice_number,
                'visit_id' => $invoice->visit_id,
                'visit_uuid' => $invoice->visit_id ? $visitUuidById->get($invoice->visit_id) : null,
                'invoice_date' => $invoice->invoice_date?->toISOString(),
                'total' => (float) $invoice->total,
                'paid_amount' => (float) $invoice->paid_amount,
                'remaining_amount' => (float) $invoice->remaining_amount,
                'status' => $invoice->status,
            ])->values(),
        ]);
    }

    public function update(UpdateAppointmentRequest $request, Appointment $appointment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessAppointment($appointment, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $appointment->sync_version) {
            return ApiResponse::error(
                message: 'Appointment has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new AppointmentResource($appointment->load('patient', 'doctor', 'branch')))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($request->user(), $data['branch_id'] ?? null), 404);
        abort_unless($this->accessScope->isDoctorAllowed($request->user(), $data['doctor_id'] ?? null), 404);
        $appointment = $this->appointmentService->update($appointment, $data, $actor);

        return ApiResponse::success(new AppointmentResource($appointment), 'Appointment updated.');
    }

    public function destroy(Request $request, Appointment $appointment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessAppointment($appointment, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->appointmentService->delete($appointment, $actor);

        return ApiResponse::success(message: 'Appointment archived.');
    }

    public function confirm(Request $request, Appointment $appointment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessAppointment($appointment, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $appointment = $this->appointmentService->confirm($appointment, $actor);

        return ApiResponse::success(new AppointmentResource($appointment), 'Appointment confirmed.');
    }

    public function cancel(CancelAppointmentRequest $request, Appointment $appointment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessAppointment($appointment, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $appointment = $this->appointmentService->cancel(
            $appointment,
            $actor,
            $request->validated('notes'),
        );

        return ApiResponse::success(new AppointmentResource($appointment), 'Appointment cancelled.');
    }

    public function reschedule(RescheduleAppointmentRequest $request, Appointment $appointment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessAppointment($appointment, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $appointment->sync_version) {
            return ApiResponse::error(
                message: 'Appointment has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new AppointmentResource($appointment->load('patient', 'doctor', 'branch')))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($request->user(), $data['branch_id'] ?? null), 404);
        abort_unless($this->accessScope->isDoctorAllowed($request->user(), $data['doctor_id'] ?? null), 404);
        $appointment = $this->appointmentService->reschedule($appointment, $data, $actor);

        return ApiResponse::success(new AppointmentResource($appointment), 'Appointment rescheduled.');
    }

    public function availability(CalendarAvailabilityRequest $request): JsonResponse
    {
        abort_unless($this->accessScope->isBranchAllowed($request->user(), $request->integer('branch_id') ?: null), 404);
        abort_unless($this->accessScope->isDoctorAllowed($request->user(), $request->integer('doctor_id') ?: null), 404);
        $filters = $request->validated();
        $filters['_allowed_branch_ids'] = $this->accessScope->branchIds($request->user());
        $filters['_allowed_doctor_ids'] = $this->accessScope->doctorIds($request->user());

        return ApiResponse::success(
            $this->appointmentService->availability($filters),
            'Availability loaded.',
        );
    }
}
