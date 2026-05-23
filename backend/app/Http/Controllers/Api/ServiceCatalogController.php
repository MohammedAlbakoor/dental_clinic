<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\ServiceCatalogItemResource;
use App\Models\ServiceCatalogItem;
use App\Services\Settings\EnterpriseSettingsService;
use App\Support\ApiResponse;
use App\Support\Permissions\PermissionKey;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class ServiceCatalogController extends ApiController
{
    public function __construct(private readonly EnterpriseSettingsService $settingsService) {}

    public function index(Request $request): JsonResponse
    {
        abort_unless($request->user()?->hasPermission(PermissionKey::FINANCE_VIEW), 403);

        $data = $request->validate([
            'search' => ['nullable', 'string', 'max:120'],
            'category' => ['nullable', 'string', 'max:80'],
            'active' => ['nullable', Rule::in(['true', 'false', '1', '0', 1, 0, true, false])],
        ]);
        $active = array_key_exists('active', $data)
            ? filter_var($data['active'], FILTER_VALIDATE_BOOL, FILTER_NULL_ON_FAILURE)
            : null;

        $services = ServiceCatalogItem::query()
            ->with('pricingRules')
            ->when(($data['search'] ?? null), function (Builder $query, string $search): void {
                $like = '%'.$search.'%';
                $query->where(function (Builder $nested) use ($like): void {
                    $nested->where('name', 'like', $like)
                        ->orWhere('code', 'like', $like)
                        ->orWhere('category', 'like', $like)
                        ->orWhere('uuid', 'like', $like);
                });
            })
            ->when(($data['category'] ?? null), fn (Builder $query, string $category) => $query->where('category', $category))
            ->when($active !== null, fn (Builder $query) => $query->where('is_active', $active))
            ->orderBy('sort_order')
            ->orderBy('name');

        $paginated = $services
            ->paginate($this->perPage($request, default: 50, max: 100))
            ->through(fn (ServiceCatalogItem $service): ServiceCatalogItemResource => new ServiceCatalogItemResource($service));

        return ApiResponse::paginated($paginated);
    }

    public function store(Request $request): JsonResponse
    {
        abort_unless($request->user()?->hasPermission(PermissionKey::FINANCE_CREATE), 403);

        $data = $this->validated($request);
        $data['currency'] = mb_strtoupper($data['currency'] ?? (string) $this->settingsService->value('billing', 'default_currency', 'SAR'));
        $this->assertUniqueNameInCategory($data);
        $rules = $data['pricing_rules'] ?? null;
        unset($data['pricing_rules']);
        $service = ServiceCatalogItem::query()->create($data);
        if (is_array($rules)) {
            $this->syncPricingRules($service, $rules);
        }

        return ApiResponse::created(new ServiceCatalogItemResource($service->refresh()->load('pricingRules')), 'Service created.');
    }

    public function update(Request $request, ServiceCatalogItem $service): JsonResponse
    {
        abort_unless($request->user()?->hasPermission(PermissionKey::FINANCE_UPDATE), 403);

        if ($request->filled('sync_version') && (int) $request->input('sync_version') !== (int) $service->sync_version) {
            return ApiResponse::error(
                message: 'Service has changed on the server.',
                status: 409,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new ServiceCatalogItemResource($service))->resolve($request),
                ],
            );
        }

        $data = $this->validated($request, updating: true);
        if (array_key_exists('currency', $data)) {
            $data['currency'] = mb_strtoupper($data['currency'] ?: (string) $this->settingsService->value('billing', 'default_currency', 'SAR'));
        }
        $this->assertUniqueNameInCategory($data, $service);
        $rules = $data['pricing_rules'] ?? null;
        unset($data['pricing_rules']);

        $service->fill([
            ...$data,
            'sync_version' => $service->sync_version + 1,
        ])->save();
        if (is_array($rules)) {
            $this->syncPricingRules($service, $rules);
        }

        return ApiResponse::success(new ServiceCatalogItemResource($service->refresh()->load('pricingRules')), 'Service updated.');
    }

    public function destroy(Request $request, ServiceCatalogItem $service): JsonResponse
    {
        abort_unless($request->user()?->hasPermission(PermissionKey::FINANCE_DELETE), 403);

        $service->delete();

        return ApiResponse::success(message: 'Service archived.');
    }

    private function validated(Request $request, bool $updating = false): array
    {
        $service = $request->route('service');

        return $request->validate([
            'code' => [
                $updating ? 'sometimes' : 'required',
                'string',
                'max:80',
                Rule::unique('services', 'code')->ignore($service?->id),
            ],
            'name' => [$updating ? 'sometimes' : 'required', 'string', 'max:255'],
            'category' => ['nullable', 'string', 'max:80'],
            'description' => ['nullable', 'string', 'max:5000'],
            'default_unit_price' => ['nullable', 'numeric', 'min:0'],
            'currency' => ['nullable', 'string', 'size:3'],
            'default_duration_minutes' => ['nullable', 'integer', 'min:1', 'max:1440'],
            'tooth_type' => ['nullable', Rule::in(['general', 'anterior', 'premolar', 'molar'])],
            'surface_count' => ['nullable', 'integer', 'min:1', 'max:6'],
            'severity' => ['nullable', Rule::in(['low', 'medium', 'high', 'urgent'])],
            'price_editable' => ['nullable', 'boolean'],
            'requires_lab_work' => ['nullable', 'boolean'],
            'taxable' => ['nullable', 'boolean'],
            'is_active' => ['nullable', 'boolean'],
            'sort_order' => ['nullable', 'integer', 'min:0', 'max:65535'],
            'sync_version' => ['nullable', 'integer', 'min:1'],
            'pricing_rules' => ['nullable', 'array', 'max:50'],
            'pricing_rules.*.uuid' => ['nullable', 'uuid'],
            'pricing_rules.*.tooth_type' => ['nullable', Rule::in(['general', 'anterior', 'premolar', 'molar'])],
            'pricing_rules.*.surface_count' => ['nullable', 'integer', 'min:1', 'max:6'],
            'pricing_rules.*.severity' => ['nullable', Rule::in(['low', 'medium', 'high', 'urgent'])],
            'pricing_rules.*.doctor_id' => ['nullable', 'integer', 'exists:doctors,id'],
            'pricing_rules.*.branch_id' => ['nullable', 'integer', 'min:1'],
            'pricing_rules.*.material_type' => ['nullable', 'string', 'max:120'],
            'pricing_rules.*.unit_price' => ['required_with:pricing_rules', 'numeric', 'min:0'],
            'pricing_rules.*.currency' => ['nullable', 'string', 'size:3'],
            'pricing_rules.*.priority' => ['nullable', 'integer', 'min:0', 'max:65535'],
            'pricing_rules.*.is_active' => ['nullable', 'boolean'],
        ]);
    }

    private function syncPricingRules(ServiceCatalogItem $service, array $rules): void
    {
        $service->pricingRules()->delete();
        foreach ($rules as $rule) {
            $service->pricingRules()->create([
                'uuid' => $rule['uuid'] ?? null,
                'tooth_type' => $rule['tooth_type'] ?? null,
                'surface_count' => $rule['surface_count'] ?? null,
                'severity' => $rule['severity'] ?? null,
                'doctor_id' => $rule['doctor_id'] ?? null,
                'branch_id' => $rule['branch_id'] ?? null,
                'material_type' => isset($rule['material_type']) && trim((string) $rule['material_type']) !== ''
                    ? trim((string) $rule['material_type'])
                    : null,
                'unit_price' => $rule['unit_price'],
                'currency' => mb_strtoupper($rule['currency'] ?? $service->currency ?? (string) $this->settingsService->value('billing', 'default_currency', 'SAR')),
                'priority' => $rule['priority'] ?? 0,
                'is_active' => $rule['is_active'] ?? true,
            ]);
        }
    }

    private function assertUniqueNameInCategory(array $data, ?ServiceCatalogItem $except = null): void
    {
        if (! array_key_exists('name', $data) && ! array_key_exists('category', $data)) {
            return;
        }

        $name = trim((string) ($data['name'] ?? $except?->name ?? ''));
        if ($name === '') {
            return;
        }

        $category = $data['category'] ?? $except?->category;
        $duplicate = ServiceCatalogItem::query()
            ->when($except, fn (Builder $query) => $query->whereKeyNot($except->id))
            ->whereRaw('LOWER(name) = ?', [mb_strtolower($name)])
            ->when(
                $category === null || $category === '',
                fn (Builder $query) => $query->where(fn (Builder $inner) => $inner->whereNull('category')->orWhere('category', '')),
                fn (Builder $query) => $query->whereRaw('LOWER(category) = ?', [mb_strtolower((string) $category)]),
            )
            ->exists();

        if ($duplicate) {
            throw ValidationException::withMessages([
                'name' => ['A service with this name already exists in this category.'],
            ]);
        }
    }
}
