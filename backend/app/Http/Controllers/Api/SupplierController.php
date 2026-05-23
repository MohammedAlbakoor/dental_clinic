<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Inventory\StoreSupplierRequest;
use App\Http\Requests\Inventory\UpdateSupplierRequest;
use App\Http\Resources\SupplierResource;
use App\Models\Supplier;
use App\Models\User;
use App\Services\Inventory\InventoryService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SupplierController extends ApiController
{
    public function __construct(private readonly InventoryService $inventoryService) {}

    public function index(Request $request): JsonResponse
    {
        $suppliers = Supplier::query()
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('search'), function (Builder $query) use ($request): void {
                $search = '%'.$request->string('search')->toString().'%';
                $query->where(fn (Builder $inner) => $inner
                    ->where('name', 'like', $search)
                    ->orWhere('phone', 'like', $search)
                    ->orWhere('email', 'like', $search));
            })
            ->orderBy('name');

        $paginated = $suppliers
            ->paginate($this->perPage($request))
            ->through(fn (Supplier $supplier): SupplierResource => new SupplierResource($supplier));

        return ApiResponse::paginated($paginated, meta: [
            'statuses' => config('inventory.supplier_statuses'),
        ]);
    }

    public function store(StoreSupplierRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $supplier = $this->inventoryService->createSupplier($request->validated(), $actor);

        return ApiResponse::created(new SupplierResource($supplier), 'Supplier created.');
    }

    public function show(Supplier $supplier): JsonResponse
    {
        return ApiResponse::success(new SupplierResource($supplier));
    }

    public function statement(Supplier $supplier): JsonResponse
    {
        return ApiResponse::success($this->inventoryService->supplierStatement($supplier));
    }

    public function update(UpdateSupplierRequest $request, Supplier $supplier): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $supplier = $this->inventoryService->updateSupplier($supplier, $request->validated(), $actor);

        return ApiResponse::success(new SupplierResource($supplier), 'Supplier updated.');
    }

    public function destroy(Request $request, Supplier $supplier): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $this->inventoryService->deleteSupplier($supplier, $actor);

        return ApiResponse::success(message: 'Supplier archived.');
    }
}
