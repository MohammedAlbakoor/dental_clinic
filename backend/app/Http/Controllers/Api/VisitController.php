<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Visits\CompleteVisitRequest;
use App\Http\Requests\Visits\StoreVisitRequest;
use App\Http\Requests\Visits\UpdateVisitRequest;
use App\Http\Resources\VisitResource;
use App\Models\User;
use App\Models\Visit;
use App\Services\Security\DataAccessScope;
use App\Services\Visits\VisitService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class VisitController extends ApiController
{
    public function __construct(
        private readonly VisitService $visitService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $visits = Visit::query()
            ->with(['patient', 'doctor', 'branch', 'appointment', 'teeth.service', 'teeth.treatmentPlanItem', 'teeth.dentalChartItem'])
            ->tap(fn (Builder $query) => $this->accessScope->applyVisit($query, $request->user()))
            ->when($request->filled('patient_id'), fn (Builder $query) => $query->where('patient_id', $request->integer('patient_id')))
            ->when($request->filled('patient_uuid'), fn (Builder $query) => $query->whereHas('patient', fn (Builder $patientQuery) => $patientQuery->where('uuid', $request->string('patient_uuid')->toString())))
            ->when($request->filled('doctor_id'), fn (Builder $query) => $query->where('doctor_id', $request->integer('doctor_id')))
            ->when($request->filled('doctor_uuid'), fn (Builder $query) => $query->whereHas('doctor', fn (Builder $doctorQuery) => $doctorQuery->where('uuid', $request->string('doctor_uuid')->toString())))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->when($request->filled('from'), fn (Builder $query) => $query->where('visit_date', '>=', $request->date('from')))
            ->when($request->filled('to'), fn (Builder $query) => $query->where('visit_date', '<=', $request->date('to')))
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->latest('visit_date');

        $paginated = $visits
            ->paginate($this->perPage($request))
            ->through(fn (Visit $visit): VisitResource => new VisitResource($visit));

        return ApiResponse::paginated($paginated, meta: [
            'statuses' => config('visits.statuses'),
            'treatment_codes' => config('visits.treatment_codes'),
            'surfaces' => config('dental_chart.surfaces'),
        ]);
    }

    public function store(StoreVisitRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $visit = $this->visitService->create($data, $actor);

        return ApiResponse::created(new VisitResource($visit), 'Visit created.');
    }

    public function show(Request $request, Visit $visit): JsonResponse
    {
        abort_unless($this->accessScope->canAccessVisit($visit, $request->user()), 404);

        return ApiResponse::success(new VisitResource($visit->load(['patient', 'doctor', 'branch', 'appointment', 'teeth.service', 'teeth.treatmentPlanItem', 'teeth.dentalChartItem'])));
    }

    public function update(UpdateVisitRequest $request, Visit $visit): JsonResponse
    {
        abort_unless($this->accessScope->canAccessVisit($visit, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $visit->sync_version) {
            return ApiResponse::error(
                message: 'Visit has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new VisitResource($visit->load(['patient', 'doctor', 'branch', 'appointment', 'teeth.service', 'teeth.treatmentPlanItem', 'teeth.dentalChartItem'])))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $visit = $this->visitService->update($visit, $data, $actor);

        return ApiResponse::success(new VisitResource($visit), 'Visit updated.');
    }

    public function destroy(Request $request, Visit $visit): JsonResponse
    {
        abort_unless($this->accessScope->canAccessVisit($visit, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->visitService->delete($visit, $actor);

        return ApiResponse::success(message: 'Visit deleted.');
    }

    public function complete(CompleteVisitRequest $request, Visit $visit): JsonResponse
    {
        abort_unless($this->accessScope->canAccessVisit($visit, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $visit->sync_version) {
            return ApiResponse::error(
                message: 'Visit has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new VisitResource($visit->load(['patient', 'doctor', 'branch', 'appointment', 'teeth.service', 'teeth.treatmentPlanItem', 'teeth.dentalChartItem'])))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $visit = $this->visitService->complete($visit, $request->validated(), $actor);

        return ApiResponse::success(new VisitResource($visit), 'Visit completed.');
    }
}
