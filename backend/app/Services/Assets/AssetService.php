<?php

namespace App\Services\Assets;

use App\Models\Asset;
use App\Models\AssetCategory;
use App\Models\AssetDepreciation;
use App\Models\AssetMaintenance;
use App\Models\Supplier;
use App\Models\User;
use App\Services\AuditLogService;
use App\Support\Audit\AuditEvent;
use Illuminate\Support\Arr;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

final class AssetService
{
    public function __construct(private readonly AuditLogService $auditLogService) {}

    public function createAsset(array $data, ?User $actor): Asset
    {
        return DB::transaction(function () use ($data, $actor): Asset {
            $asset = Asset::query()->create([
                ...Arr::except($data, ['category_code', 'supplier_uuid']),
                'category_id' => $this->categoryId($data),
                'supplier_id' => $this->supplierId($data),
                'purchase_date' => isset($data['purchase_date']) ? Carbon::parse($data['purchase_date']) : null,
                'purchase_price' => round((float) ($data['purchase_price'] ?? 0), 2),
                'warranty_until' => isset($data['warranty_until']) ? Carbon::parse($data['warranty_until']) : null,
                'status' => $data['status'] ?? 'active',
                'created_by' => $actor?->id,
                'updated_by' => $actor?->id,
                'sync_version' => 1,
            ]);

            $this->rebuildDepreciation($asset);
            $this->record('assets.created', $asset, $actor);

            return $asset->load(['category', 'supplier', 'maintenance']);
        });
    }

    public function updateAsset(Asset $asset, array $data, ?User $actor): Asset
    {
        return DB::transaction(function () use ($asset, $data, $actor): Asset {
            $payload = Arr::except($data, ['category_code', 'supplier_uuid', 'sync_version']);
            if (isset($data['category_id']) || isset($data['category_code'])) {
                $payload['category_id'] = $this->categoryId($data);
            }
            if (isset($data['supplier_id']) || isset($data['supplier_uuid'])) {
                $payload['supplier_id'] = $this->supplierId($data);
            }
            if (isset($payload['purchase_date'])) {
                $payload['purchase_date'] = Carbon::parse($payload['purchase_date']);
            }
            if (isset($payload['warranty_until'])) {
                $payload['warranty_until'] = Carbon::parse($payload['warranty_until']);
            }
            $payload['updated_by'] = $actor?->id;
            $payload['sync_version'] = $asset->sync_version + 1;
            $asset->fill($payload)->save();
            $this->rebuildDepreciation($asset->refresh());
            $this->record('assets.updated', $asset, $actor);

            return $asset->refresh()->load(['category', 'supplier', 'maintenance']);
        });
    }

    public function deleteAsset(Asset $asset, ?User $actor): void
    {
        DB::transaction(function () use ($asset, $actor): void {
            $asset->delete();
            $this->record('assets.deleted', $asset, $actor);
        });
    }

    public function scheduleMaintenance(Asset $asset, array $data, ?User $actor): AssetMaintenance
    {
        return DB::transaction(function () use ($asset, $data, $actor): AssetMaintenance {
            $maintenance = AssetMaintenance::query()->create([
                'asset_id' => $asset->id,
                'scheduled_date' => Carbon::parse($data['scheduled_date']),
                'completed_date' => isset($data['completed_date']) ? Carbon::parse($data['completed_date']) : null,
                'cost' => round((float) ($data['cost'] ?? 0), 2),
                'status' => $data['status'] ?? 'scheduled',
                'notes' => $data['notes'] ?? null,
                'created_by' => $actor?->id,
            ]);
            if ($maintenance->status === 'scheduled') {
                $asset->forceFill(['status' => 'maintenance'])->save();
            }
            $this->record('asset_maintenance.created', $maintenance, $actor);

            return $maintenance->load('asset');
        });
    }

    private function categoryId(array $data): ?int
    {
        if (isset($data['category_id'])) {
            return (int) $data['category_id'];
        }
        if (isset($data['category_code'])) {
            return AssetCategory::query()->where('code', $data['category_code'])->value('id');
        }

        return null;
    }

    private function supplierId(array $data): ?int
    {
        if (isset($data['supplier_id'])) {
            return (int) $data['supplier_id'];
        }
        if (isset($data['supplier_uuid'])) {
            return Supplier::query()->where('uuid', $data['supplier_uuid'])->value('id');
        }

        return null;
    }

    private function rebuildDepreciation(Asset $asset): void
    {
        AssetDepreciation::query()->where('asset_id', $asset->id)->delete();
        $price = round((float) $asset->purchase_price, 2);
        if ($price <= 0) {
            return;
        }
        $annual = round($price / 5, 2);
        $book = $price;
        $startYear = (int) ($asset->purchase_date?->format('Y') ?? now()->format('Y'));
        for ($i = 1; $i <= 5; $i++) {
            $book = max(0, round($book - $annual, 2));
            AssetDepreciation::query()->create([
                'asset_id' => $asset->id,
                'year' => $startYear + $i - 1,
                'amount' => $annual,
                'book_value' => $book,
            ]);
        }
    }

    private function record(string $event, object $model, ?User $actor): void
    {
        $this->auditLogService->record(
            new AuditEvent($event, $model::class, (string) $model->id),
            $actor,
        );
    }
}
