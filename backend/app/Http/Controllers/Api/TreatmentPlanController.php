<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\TreatmentPlans\CompleteTreatmentPlanItemRequest;
use App\Http\Requests\TreatmentPlans\StoreTreatmentPlanRequest;
use App\Http\Requests\TreatmentPlans\TreatmentPlanApprovalRequest;
use App\Http\Requests\TreatmentPlans\UpdateTreatmentPlanRequest;
use App\Http\Resources\InvoiceResource;
use App\Http\Resources\TreatmentPlanResource;
use App\Models\TreatmentPlan;
use App\Models\TreatmentPlanItem;
use App\Models\User;
use App\Services\Security\DataAccessScope;
use App\Services\TreatmentPlans\TreatmentPlanPdfService;
use App\Services\TreatmentPlans\TreatmentPlanService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class TreatmentPlanController extends ApiController
{
    public function __construct(
        private readonly TreatmentPlanService $treatmentPlanService,
        private readonly TreatmentPlanPdfService $pdfService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $plans = TreatmentPlan::query()
            ->with(['patient', 'doctor', 'stages', 'items.stage', 'items.visit', 'items.service', 'items.dentalChartItem', 'items.invoiceItems.invoice.payments'])
            ->tap(fn (Builder $query) => $this->accessScope->applyTreatmentPlan($query, $request->user()))
            ->when($request->filled('patient_id'), fn (Builder $query) => $query->where('patient_id', $request->integer('patient_id')))
            ->when($request->filled('patient_uuid'), fn (Builder $query) => $query->whereHas('patient', fn (Builder $patientQuery) => $patientQuery->where('uuid', $request->string('patient_uuid')->toString())))
            ->when($request->filled('doctor_id'), fn (Builder $query) => $query->where('doctor_id', $request->integer('doctor_id')))
            ->when($request->filled('doctor_uuid'), fn (Builder $query) => $query->whereHas('doctor', fn (Builder $doctorQuery) => $doctorQuery->where('uuid', $request->string('doctor_uuid')->toString())))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('approval_status'), fn (Builder $query) => $query->where('approval_status', $request->string('approval_status')->toString()))
            ->latest();

        $paginated = $plans
            ->paginate($this->perPage($request))
            ->through(fn (TreatmentPlan $plan): TreatmentPlanResource => new TreatmentPlanResource($plan));

        return ApiResponse::paginated($paginated, meta: [
            'statuses' => ['draft', 'proposed', 'approved', 'in_progress', 'completed', 'cancelled'],
            'approval_statuses' => ['draft', 'pending', 'approved', 'rejected', 'patient_approved'],
            'item_statuses' => ['planned', 'accepted', 'in_progress', 'completed', 'cancelled'],
            'priorities' => ['low', 'normal', 'high', 'urgent'],
        ]);
    }

    public function store(StoreTreatmentPlanRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $plan = $this->treatmentPlanService->create($data, $actor);

        return ApiResponse::created(new TreatmentPlanResource($plan), 'Treatment plan created.');
    }

    public function show(Request $request, TreatmentPlan $treatmentPlan): JsonResponse
    {
        abort_unless($this->accessScope->canAccessTreatmentPlan($treatmentPlan, $request->user()), 404);

        return ApiResponse::success(new TreatmentPlanResource($this->treatmentPlanService->load($treatmentPlan)));
    }

    public function update(UpdateTreatmentPlanRequest $request, TreatmentPlan $treatmentPlan): JsonResponse
    {
        abort_unless($this->accessScope->canAccessTreatmentPlan($treatmentPlan, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $treatmentPlan->sync_version) {
            return ApiResponse::error(
                message: 'Treatment plan has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new TreatmentPlanResource($this->treatmentPlanService->load($treatmentPlan)))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        abort_unless($this->accessScope->isDoctorAllowed($actor, $data['doctor_id'] ?? null), 404);
        $plan = $this->treatmentPlanService->update($treatmentPlan, $data, $actor);

        return ApiResponse::success(new TreatmentPlanResource($plan), 'Treatment plan updated.');
    }

    public function destroy(Request $request, TreatmentPlan $treatmentPlan): JsonResponse
    {
        abort_unless($this->accessScope->canAccessTreatmentPlan($treatmentPlan, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->treatmentPlanService->delete($treatmentPlan, $actor);

        return ApiResponse::success(message: 'Treatment plan deleted.');
    }

    public function submit(TreatmentPlanApprovalRequest $request, TreatmentPlan $treatmentPlan): JsonResponse
    {
        abort_unless($this->accessScope->canAccessTreatmentPlan($treatmentPlan, $request->user()), 404);

        return ApiResponse::success(
            new TreatmentPlanResource($this->treatmentPlanService->submit($treatmentPlan, $request->validated(), $request->user())),
            'Treatment plan submitted for approval.',
        );
    }

    public function approve(TreatmentPlanApprovalRequest $request, TreatmentPlan $treatmentPlan): JsonResponse
    {
        abort_unless($this->accessScope->canAccessTreatmentPlan($treatmentPlan, $request->user()), 404);

        return ApiResponse::success(
            new TreatmentPlanResource($this->treatmentPlanService->approve($treatmentPlan, $request->validated(), $request->user())),
            'Treatment plan approved.',
        );
    }

    public function reject(TreatmentPlanApprovalRequest $request, TreatmentPlan $treatmentPlan): JsonResponse
    {
        abort_unless($this->accessScope->canAccessTreatmentPlan($treatmentPlan, $request->user()), 404);

        return ApiResponse::success(
            new TreatmentPlanResource($this->treatmentPlanService->reject($treatmentPlan, $request->validated(), $request->user())),
            'Treatment plan rejected.',
        );
    }

    public function patientAccept(TreatmentPlanApprovalRequest $request, TreatmentPlan $treatmentPlan): JsonResponse
    {
        abort_unless($this->accessScope->canAccessTreatmentPlan($treatmentPlan, $request->user()), 404);

        return ApiResponse::success(
            new TreatmentPlanResource($this->treatmentPlanService->patientAccept($treatmentPlan, $request->validated(), $request->user())),
            'Treatment plan accepted by patient.',
        );
    }

    public function completeItem(CompleteTreatmentPlanItemRequest $request, TreatmentPlan $treatmentPlan, TreatmentPlanItem $item): JsonResponse
    {
        abort_unless($this->accessScope->canAccessTreatmentPlan($treatmentPlan, $request->user()), 404);

        return ApiResponse::success(
            new TreatmentPlanResource($this->treatmentPlanService->completeItem($treatmentPlan, $item, $request->validated(), $request->user())),
            'Treatment plan item completed.',
        );
    }

    public function invoice(Request $request, TreatmentPlan $treatmentPlan): JsonResponse
    {
        abort_unless($this->accessScope->canAccessTreatmentPlan($treatmentPlan, $request->user()), 404);

        return ApiResponse::created(
            new InvoiceResource($this->treatmentPlanService->createInvoice($treatmentPlan, $request->user())),
            'Invoice created from treatment plan.',
        );
    }

    public function pdf(Request $request, TreatmentPlan $treatmentPlan): JsonResponse
    {
        abort_unless($this->accessScope->canAccessTreatmentPlan($treatmentPlan, $request->user()), 404);

        $plan = $this->treatmentPlanService->load($treatmentPlan);
        $filename = $plan->plan_number.'.pdf';

        return ApiResponse::success([
            'filename' => $filename,
            'mime_type' => 'application/pdf',
            'content_base64' => base64_encode($this->pdfService->generate($plan)),
        ], 'Treatment plan PDF generated.');
    }
}
