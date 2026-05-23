<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Inventory\StoreBranchTransferRequest;
use App\Http\Requests\Inventory\StoreInventoryItemRequest;
use App\Http\Requests\Inventory\StoreStockAdjustmentRequest;
use App\Http\Requests\Inventory\UpdateInventoryItemRequest;
use App\Http\Resources\InventoryItemResource;
use App\Http\Resources\InventoryMovementResource;
use App\Models\InventoryItem;
use App\Models\User;
use App\Services\Inventory\InventoryService;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class InventoryItemController extends ApiController
{
    public function __construct(
        private readonly InventoryService $inventoryService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function dashboard(Request $request): JsonResponse
    {
        $expiryTo = now()->addDays((int) config('inventory.expiry_alert_days', 60));
        $branchScope = fn (Builder $query): Builder => $this->accessScope->applyInventory($query, $request->user())
            ->when($request->filled('branch_id'), fn (Builder $inner) => $inner->where('branch_id', $request->integer('branch_id')));

        return ApiResponse::success([
            'total_items' => $branchScope(InventoryItem::query())->count(),
            'low_stock_count' => $branchScope(InventoryItem::query())->whereColumn('quantity_on_hand', '<=', 'minimum_quantity')->count(),
            'expiring_soon_count' => $branchScope(InventoryItem::query())->whereBetween('expiry_date', [now(), $expiryTo])->count(),
            'stock_value' => round((float) $branchScope(InventoryItem::query())->selectRaw('sum(quantity_on_hand * purchase_price) as total')->value('total'), 2),
            'active_items' => $branchScope(InventoryItem::query())->where('status', 'active')->count(),
        ]);
    }

    public function index(Request $request): JsonResponse
    {
        $items = InventoryItem::query()
            ->with(['category', 'supplier'])
            ->tap(fn (Builder $query) => $this->accessScope->applyInventory($query, $request->user()))
            ->when($request->filled('search'), function (Builder $query) use ($request): void {
                $search = '%'.$request->string('search')->toString().'%';
                $query->where(fn (Builder $inner) => $inner
                    ->where('name', 'like', $search)
                    ->orWhere('sku', 'like', $search)
                    ->orWhere('barcode', 'like', $search));
            })
            ->when($request->filled('category'), fn (Builder $query) => $query->whereHas('category', fn (Builder $category) => $category->where('code', $request->string('category')->toString())))
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->when($request->boolean('low_stock'), fn (Builder $query) => $query->whereColumn('quantity_on_hand', '<=', 'minimum_quantity'))
            ->when($request->boolean('expiring'), fn (Builder $query) => $query->whereBetween('expiry_date', [now(), now()->addDays((int) config('inventory.expiry_alert_days', 60))]))
            ->orderBy('name');

        $paginated = $items
            ->paginate($this->perPage($request))
            ->through(fn (InventoryItem $item): InventoryItemResource => new InventoryItemResource($item));

        return ApiResponse::paginated($paginated, meta: [
            'statuses' => config('inventory.item_statuses'),
        ]);
    }

    public function store(StoreInventoryItemRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        $item = $this->inventoryService->createItem($data, $actor);

        return ApiResponse::created(new InventoryItemResource($item), 'Inventory item created.');
    }

    public function show(Request $request, InventoryItem $inventoryItem): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInventoryItem($inventoryItem, $request->user()), 404);

        return ApiResponse::success(new InventoryItemResource($inventoryItem->load(['category', 'supplier'])));
    }

    public function update(UpdateInventoryItemRequest $request, InventoryItem $inventoryItem): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInventoryItem($inventoryItem, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $inventoryItem->sync_version) {
            return ApiResponse::error(
                message: 'Inventory item has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new InventoryItemResource($inventoryItem->load(['category', 'supplier'])))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        $item = $this->inventoryService->updateItem($inventoryItem, $data, $actor);

        return ApiResponse::success(new InventoryItemResource($item), 'Inventory item updated.');
    }

    public function destroy(Request $request, InventoryItem $inventoryItem): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInventoryItem($inventoryItem, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->inventoryService->deleteItem($inventoryItem, $actor);

        return ApiResponse::success(message: 'Inventory item archived.');
    }

    public function movements(Request $request, InventoryItem $inventoryItem): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInventoryItem($inventoryItem, $request->user()), 404);

        $movements = $inventoryItem->movements()
            ->with('inventoryItem')
            ->latest('occurred_at')
            ->paginate($this->perPage($request, default: 50, max: 100))
            ->through(fn ($movement): InventoryMovementResource => new InventoryMovementResource($movement));

        return ApiResponse::paginated($movements);
    }

    public function adjust(StoreStockAdjustmentRequest $request, InventoryItem $inventoryItem): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInventoryItem($inventoryItem, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        $item = $this->inventoryService->adjustStock($inventoryItem, $data, $actor);

        return ApiResponse::success(new InventoryItemResource($item), 'Stock adjusted.');
    }

    public function transfer(StoreBranchTransferRequest $request, InventoryItem $inventoryItem): JsonResponse
    {
        abort_unless($this->accessScope->canAccessInventoryItem($inventoryItem, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['from_branch_id'] ?? null), 404);
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['to_branch_id'] ?? null), 404);
        $item = $this->inventoryService->transferStock($inventoryItem, $data, $actor);

        return ApiResponse::success(new InventoryItemResource($item), 'Stock transferred.');
    }
}
