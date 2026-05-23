<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Visits\StoreVisitStockUsageRequest;
use App\Http\Resources\TreatmentStockUsageResource;
use App\Models\InventoryItem;
use App\Models\TreatmentStockUsage;
use App\Models\User;
use App\Models\Visit;
use App\Services\Inventory\InventoryService;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class VisitStockUsageController extends ApiController
{
    public function __construct(
        private readonly InventoryService $inventoryService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function index(Request $request, Visit $visit): JsonResponse
    {
        abort_unless($this->accessScope->canAccessVisit($visit, $request->user()), 404);

        $usages = TreatmentStockUsage::query()
            ->with(['patient', 'visit', 'treatmentPlanItem', 'inventoryItem', 'inventoryMovement'])
            ->where('visit_id', $visit->id)
            ->whereHas('inventoryItem', fn (Builder $query) => $this->accessScope->applyInventory($query, $request->user()))
            ->latest('usage_date')
            ->get();

        return ApiResponse::success(TreatmentStockUsageResource::collection($usages));
    }

    public function store(StoreVisitStockUsageRequest $request, Visit $visit): JsonResponse
    {
        abort_unless($this->accessScope->canAccessVisit($visit, $request->user()), 404);

        $data = $request->validated();
        $item = $this->inventoryItem($data);
        abort_unless($this->accessScope->canAccessInventoryItem($item, $request->user()), 404);
        abort_unless($this->accessScope->isBranchAllowed($request->user(), $visit->branch_id), 404);
        abort_unless($this->accessScope->isDoctorAllowed($request->user(), $visit->doctor_id), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $usage = $this->inventoryService->recordTreatmentUsage($visit, $item, $data, $actor);

        return ApiResponse::created(new TreatmentStockUsageResource($usage), 'Treatment stock usage recorded.');
    }

    private function inventoryItem(array $data): InventoryItem
    {
        if (isset($data['inventory_item_id'])) {
            return InventoryItem::query()->whereKey($data['inventory_item_id'])->firstOrFail();
        }

        return InventoryItem::query()->where('uuid', $data['inventory_item_uuid'])->firstOrFail();
    }
}
