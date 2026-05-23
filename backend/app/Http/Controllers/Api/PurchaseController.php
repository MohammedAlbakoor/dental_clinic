<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Inventory\StorePurchaseRequest;
use App\Http\Requests\Inventory\UpdatePurchaseRequest;
use App\Http\Resources\PurchaseResource;
use App\Models\Purchase;
use App\Models\User;
use App\Services\Inventory\InventoryService;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class PurchaseController extends ApiController
{
    public function __construct(
        private readonly InventoryService $inventoryService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $purchases = Purchase::query()
            ->with(['supplier', 'items.inventoryItem', 'supplierPayments'])
            ->tap(fn (Builder $query) => $this->accessScope->applyPurchase($query, $request->user()))
            ->when($request->filled('search'), function (Builder $query) use ($request): void {
                $search = '%'.$request->string('search')->toString().'%';
                $query->where(function (Builder $inner) use ($search): void {
                    $inner->where('purchase_number', 'like', $search)
                        ->orWhere('supplier_invoice_number', 'like', $search)
                        ->orWhereHas('supplier', function (Builder $supplier) use ($search): void {
                            $supplier->where('name', 'like', $search)
                                ->orWhere('contact_name', 'like', $search)
                                ->orWhere('phone', 'like', $search)
                                ->orWhere('email', 'like', $search)
                                ->orWhere('uuid', 'like', $search);
                        });
                });
            })
            ->when($request->filled('supplier_uuid'), fn (Builder $query) => $query->whereHas('supplier', fn (Builder $supplier) => $supplier->where('uuid', $request->string('supplier_uuid')->toString())))
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->when($request->filled('from'), fn (Builder $query) => $query->where('purchase_date', '>=', $request->date('from')))
            ->when($request->filled('to'), fn (Builder $query) => $query->where('purchase_date', '<=', $request->date('to')))
            ->latest('purchase_date');

        $paginated = $purchases
            ->paginate($this->perPage($request))
            ->through(fn (Purchase $purchase): PurchaseResource => new PurchaseResource($purchase));

        return ApiResponse::paginated($paginated, meta: [
            'statuses' => config('inventory.purchase_statuses'),
        ]);
    }

    public function store(StorePurchaseRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        $purchase = $this->inventoryService->createPurchase($data, $actor);

        return ApiResponse::created(new PurchaseResource($purchase), 'Purchase created.');
    }

    public function show(Request $request, Purchase $purchase): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPurchase($purchase, $request->user()), 404);

        return ApiResponse::success(new PurchaseResource($purchase->load(['supplier', 'items.inventoryItem', 'supplierPayments'])));
    }

    public function update(UpdatePurchaseRequest $request, Purchase $purchase): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPurchase($purchase, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $purchase->sync_version) {
            return ApiResponse::error(
                message: 'Purchase has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new PurchaseResource($purchase->load(['supplier', 'items.inventoryItem', 'supplierPayments'])))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        $purchase = $this->inventoryService->updatePurchase($purchase, $data, $actor);

        return ApiResponse::success(new PurchaseResource($purchase), 'Purchase updated.');
    }

    public function destroy(Request $request, Purchase $purchase): JsonResponse
    {
        abort_unless($this->accessScope->canAccessPurchase($purchase, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->inventoryService->deletePurchase($purchase, $actor, $request->string('reason')->toString() ?: null);

        return ApiResponse::success(message: 'Purchase cancelled.');
    }
}
