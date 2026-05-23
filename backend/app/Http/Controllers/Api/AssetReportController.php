<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\AssetResource;
use App\Models\Asset;
use App\Models\AssetMaintenance;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class AssetReportController extends ApiController
{
    public function assetsList(): JsonResponse
    {
        return ApiResponse::success(AssetResource::collection(Asset::query()->with(['category', 'supplier'])->orderBy('name')->get()));
    }

    public function maintenanceDue(): JsonResponse
    {
        return ApiResponse::success(
            AssetMaintenance::query()
                ->with('asset')
                ->where('status', 'scheduled')
                ->where('scheduled_date', '<=', now()->addDays(30))
                ->orderBy('scheduled_date')
                ->get()
                ->map(fn (AssetMaintenance $row): array => [
                    'asset_uuid' => $row->asset?->uuid,
                    'asset_name' => $row->asset?->name,
                    'scheduled_date' => $row->scheduled_date?->toISOString(),
                    'cost' => (float) $row->cost,
                    'status' => $row->status,
                ])
                ->values(),
        );
    }

    public function maintenanceCosts(): JsonResponse
    {
        return ApiResponse::success([
            'total_cost' => round((float) AssetMaintenance::query()->sum('cost'), 2),
            'completed_cost' => round((float) AssetMaintenance::query()->where('status', 'completed')->sum('cost'), 2),
            'scheduled_cost' => round((float) AssetMaintenance::query()->where('status', 'scheduled')->sum('cost'), 2),
        ]);
    }

    public function depreciation(): JsonResponse
    {
        return ApiResponse::success(
            Asset::query()
                ->with('category')
                ->get()
                ->map(fn (Asset $asset): array => [
                    'asset_uuid' => $asset->uuid,
                    'asset_name' => $asset->name,
                    'category' => $asset->category?->name,
                    'purchase_price' => (float) $asset->purchase_price,
                    'annual_depreciation' => round((float) $asset->purchase_price / 5, 2),
                ])
                ->values(),
        );
    }
}
