<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\InventoryItemResource;
use App\Models\InventoryItem;
use App\Models\Purchase;
use App\Models\Supplier;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class InventoryReportController extends ApiController
{
    public function __construct(private readonly DataAccessScope $accessScope) {}

    public function lowStock(Request $request): JsonResponse
    {
        $items = InventoryItem::query()
            ->with(['category', 'supplier'])
            ->tap(fn ($query) => $this->accessScope->applyInventory($query, $request->user()))
            ->whereColumn('quantity_on_hand', '<=', 'minimum_quantity')
            ->orderBy('quantity_on_hand')
            ->get();

        return ApiResponse::success(InventoryItemResource::collection($items));
    }

    public function expiringSoon(Request $request): JsonResponse
    {
        $items = InventoryItem::query()
            ->with(['category', 'supplier'])
            ->tap(fn ($query) => $this->accessScope->applyInventory($query, $request->user()))
            ->whereBetween('expiry_date', [now(), now()->addDays((int) config('inventory.expiry_alert_days', 60))])
            ->orderBy('expiry_date')
            ->get();

        return ApiResponse::success(InventoryItemResource::collection($items));
    }

    public function purchaseSummary(Request $request): JsonResponse
    {
        [$from, $to] = $this->range($request);
        $purchases = Purchase::query()
            ->tap(fn ($query) => $this->accessScope->applyPurchase($query, $request->user()))
            ->whereBetween('purchase_date', [$from, $to]);

        return ApiResponse::success([
            'from' => $from->toISOString(),
            'to' => $to->toISOString(),
            'purchase_count' => (clone $purchases)->count(),
            'subtotal' => round((float) (clone $purchases)->sum('subtotal'), 2),
            'tax' => round((float) (clone $purchases)->sum('tax_value'), 2),
            'total' => round((float) (clone $purchases)->sum('total'), 2),
            'remaining' => round((float) (clone $purchases)->sum('remaining_amount'), 2),
        ]);
    }

    public function supplierBalances(): JsonResponse
    {
        return ApiResponse::success(
            Supplier::query()
                ->orderByDesc('current_balance')
                ->get()
                ->map(fn (Supplier $supplier): array => [
                    'supplier_uuid' => $supplier->uuid,
                    'supplier_name' => $supplier->name,
                    'balance' => round((float) $supplier->current_balance, 2),
                ])
                ->values(),
        );
    }

    public function stockValuation(Request $request): JsonResponse
    {
        $items = InventoryItem::query()
            ->with('category')
            ->tap(fn ($query) => $this->accessScope->applyInventory($query, $request->user()))
            ->get();
        $total = $items->sum(fn (InventoryItem $item): float => (float) $item->quantity_on_hand * (float) $item->purchase_price);

        return ApiResponse::success([
            'total_value' => round($total, 2),
            'items' => $items->map(fn (InventoryItem $item): array => [
                'item_uuid' => $item->uuid,
                'item_name' => $item->name,
                'category' => $item->category?->name,
                'quantity_on_hand' => (float) $item->quantity_on_hand,
                'purchase_price' => (float) $item->purchase_price,
                'stock_value' => round((float) $item->quantity_on_hand * (float) $item->purchase_price, 2),
            ])->values(),
        ]);
    }

    private function range(Request $request): array
    {
        $from = $request->filled('from')
            ? Carbon::parse($request->string('from')->toString())->startOfDay()
            : now()->startOfMonth();
        $to = $request->filled('to')
            ? Carbon::parse($request->string('to')->toString())->endOfDay()
            : now()->endOfDay();

        return [$from, $to];
    }
}
