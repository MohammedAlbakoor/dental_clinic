<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Inventory\StoreSupplierPaymentRequest;
use App\Http\Requests\Inventory\UpdateSupplierPaymentRequest;
use App\Http\Resources\SupplierPaymentResource;
use App\Models\SupplierPayment;
use App\Models\User;
use App\Services\Inventory\InventoryService;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class SupplierPaymentController extends ApiController
{
    public function __construct(
        private readonly InventoryService $inventoryService,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $payments = SupplierPayment::query()
            ->with(['supplier', 'purchase', 'cashbox', 'bankAccount'])
            ->tap(fn (Builder $query) => $this->accessScope->applySupplierPayment($query, $request->user()))
            ->when($request->filled('supplier_uuid'), fn (Builder $query) => $query->whereHas('supplier', fn (Builder $supplier) => $supplier->where('uuid', $request->string('supplier_uuid')->toString())))
            ->when($request->filled('purchase_uuid'), fn (Builder $query) => $query->whereHas('purchase', fn (Builder $purchase) => $purchase->where('uuid', $request->string('purchase_uuid')->toString())))
            ->when($request->filled('payment_method'), fn (Builder $query) => $query->where('payment_method', $request->string('payment_method')->toString()))
            ->when($request->filled('from'), fn (Builder $query) => $query->where('payment_date', '>=', $request->date('from')))
            ->when($request->filled('to'), fn (Builder $query) => $query->where('payment_date', '<=', $request->date('to')))
            ->latest('payment_date');

        $paginated = $payments
            ->paginate($this->perPage($request))
            ->through(fn (SupplierPayment $payment): SupplierPaymentResource => new SupplierPaymentResource($payment));

        return ApiResponse::paginated($paginated, meta: [
            'payment_methods' => config('accounting.payment_methods'),
        ]);
    }

    public function store(StoreSupplierPaymentRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        $payment = $this->inventoryService->createSupplierPayment($data, $actor);

        return ApiResponse::created(new SupplierPaymentResource($payment), 'Supplier payment created.');
    }

    public function show(Request $request, SupplierPayment $supplierPayment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessSupplierPayment($supplierPayment, $request->user()), 404);

        return ApiResponse::success(new SupplierPaymentResource($supplierPayment->load(['supplier', 'purchase', 'cashbox', 'bankAccount'])));
    }

    public function update(UpdateSupplierPaymentRequest $request, SupplierPayment $supplierPayment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessSupplierPayment($supplierPayment, $request->user()), 404);

        if ($request->filled('sync_version') && $request->integer('sync_version') !== $supplierPayment->sync_version) {
            return ApiResponse::error(
                message: 'Supplier payment has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new SupplierPaymentResource($supplierPayment->load(['supplier', 'purchase', 'cashbox', 'bankAccount'])))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $data = $request->validated();
        abort_unless($this->accessScope->isBranchAllowed($actor, $data['branch_id'] ?? null), 404);
        $payment = $this->inventoryService->updateSupplierPayment($supplierPayment, $data, $actor);

        return ApiResponse::success(new SupplierPaymentResource($payment), 'Supplier payment updated.');
    }

    public function destroy(Request $request, SupplierPayment $supplierPayment): JsonResponse
    {
        abort_unless($this->accessScope->canAccessSupplierPayment($supplierPayment, $request->user()), 404);

        /** @var User|null $actor */
        $actor = $request->user();
        $this->inventoryService->deleteSupplierPayment($supplierPayment, $actor, $request->string('reason')->toString() ?: null);

        return ApiResponse::success(message: 'Supplier payment voided.');
    }
}
