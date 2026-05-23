<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Assets\StoreAssetMaintenanceRequest;
use App\Http\Requests\Assets\StoreAssetRequest;
use App\Http\Requests\Assets\UpdateAssetRequest;
use App\Http\Resources\AssetMaintenanceResource;
use App\Http\Resources\AssetResource;
use App\Models\Asset;
use App\Models\AssetMaintenance;
use App\Models\User;
use App\Services\Assets\AssetService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class AssetController extends ApiController
{
    public function __construct(private readonly AssetService $assetService) {}

    public function dashboard(Request $request): JsonResponse
    {
        $branchScope = fn (Builder $query): Builder => $query
            ->when($request->filled('branch_id'), fn (Builder $inner) => $inner->where('branch_id', $request->integer('branch_id')));

        return ApiResponse::success([
            'total_assets' => $branchScope(Asset::query())->count(),
            'active_assets' => $branchScope(Asset::query())->where('status', 'active')->count(),
            'maintenance_assets' => $branchScope(Asset::query())->where('status', 'maintenance')->count(),
            'broken_assets' => $branchScope(Asset::query())->where('status', 'broken')->count(),
            'total_value' => round((float) $branchScope(Asset::query())->sum('purchase_price'), 2),
            'maintenance_due' => AssetMaintenance::query()
                ->where('status', 'scheduled')
                ->where('scheduled_date', '<=', now()->addDays(30))
                ->count(),
        ]);
    }

    public function index(Request $request): JsonResponse
    {
        $assets = Asset::query()
            ->with(['category', 'supplier', 'maintenance'])
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->when($request->filled('category'), fn (Builder $query) => $query->whereHas('category', fn (Builder $category) => $category->where('code', $request->string('category')->toString())))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->when($request->filled('search'), function (Builder $query) use ($request): void {
                $search = '%'.$request->string('search')->toString().'%';
                $query->where(fn (Builder $inner) => $inner
                    ->where('name', 'like', $search)
                    ->orWhere('serial_number', 'like', $search)
                    ->orWhere('location', 'like', $search));
            })
            ->orderBy('name');

        $paginated = $assets
            ->paginate($this->perPage($request))
            ->through(fn (Asset $asset): AssetResource => new AssetResource($asset));

        return ApiResponse::paginated($paginated, meta: [
            'statuses' => config('assets.statuses'),
        ]);
    }

    public function store(StoreAssetRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $asset = $this->assetService->createAsset($request->validated(), $actor);

        return ApiResponse::created(new AssetResource($asset), 'Asset created.');
    }

    public function show(Asset $asset): JsonResponse
    {
        return ApiResponse::success(new AssetResource($asset->load(['category', 'supplier', 'maintenance'])));
    }

    public function update(UpdateAssetRequest $request, Asset $asset): JsonResponse
    {
        if ($request->filled('sync_version') && $request->integer('sync_version') !== $asset->sync_version) {
            return ApiResponse::error(
                message: 'Asset has changed on the server.',
                status: Response::HTTP_CONFLICT,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new AssetResource($asset->load(['category', 'supplier', 'maintenance'])))->resolve($request),
                ],
            );
        }

        /** @var User|null $actor */
        $actor = $request->user();
        $asset = $this->assetService->updateAsset($asset, $request->validated(), $actor);

        return ApiResponse::success(new AssetResource($asset), 'Asset updated.');
    }

    public function destroy(Request $request, Asset $asset): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $this->assetService->deleteAsset($asset, $actor);

        return ApiResponse::success(message: 'Asset archived.');
    }

    public function maintenance(Asset $asset): JsonResponse
    {
        return ApiResponse::success(
            AssetMaintenanceResource::collection($asset->maintenance()->with('asset')->latest('scheduled_date')->get()),
        );
    }

    public function scheduleMaintenance(StoreAssetMaintenanceRequest $request, Asset $asset): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $maintenance = $this->assetService->scheduleMaintenance($asset, $request->validated(), $actor);

        return ApiResponse::created(new AssetMaintenanceResource($maintenance), 'Maintenance scheduled.');
    }
}
