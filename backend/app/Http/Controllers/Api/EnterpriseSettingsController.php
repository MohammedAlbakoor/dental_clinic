<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\EnterpriseSettingResource;
use App\Services\Settings\EnterpriseSettingsService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

final class EnterpriseSettingsController extends ApiController
{
    public function __construct(private readonly EnterpriseSettingsService $settings) {}

    public function index(Request $request): JsonResponse
    {
        $filters = $request->validate([
            'category' => ['nullable', Rule::in(EnterpriseSettingsService::CATEGORIES)],
            'scope_type' => ['nullable', Rule::in(EnterpriseSettingsService::SCOPES)],
            'branch_id' => ['nullable', 'integer', 'min:1'],
        ]);

        $settings = $this->settings->list($request->user(), $filters);

        return ApiResponse::success([
            'categories' => EnterpriseSettingsService::CATEGORIES,
            'settings' => EnterpriseSettingResource::collection($settings),
            'effective' => $this->settings->effective($request->user(), $filters),
            'schema' => $this->settings->schema($request->user()),
        ], 'Settings loaded.');
    }

    public function update(Request $request): JsonResponse
    {
        $data = $request->validate([
            'settings' => ['required', 'array', 'min:1'],
            'settings.*.category' => ['required', Rule::in(EnterpriseSettingsService::CATEGORIES)],
            'settings.*.key' => ['required', 'string', 'max:120'],
            'settings.*.scope_type' => ['nullable', Rule::in(EnterpriseSettingsService::SCOPES)],
            'settings.*.clinic_id' => ['nullable', 'integer', 'min:1'],
            'settings.*.branch_id' => ['nullable', 'integer', 'min:1'],
            'settings.*.user_uuid' => ['nullable', 'uuid', 'exists:users,uuid'],
            'settings.*.value' => ['present'],
        ]);

        return ApiResponse::success(
            EnterpriseSettingResource::collection(
                $this->settings->update($request->user(), $data['settings']),
            ),
            'Settings saved.',
        );
    }

    public function schema(Request $request): JsonResponse
    {
        return ApiResponse::success($this->settings->schema($request->user()), 'Settings schema loaded.');
    }

    public function effective(Request $request): JsonResponse
    {
        $filters = $request->validate([
            'category' => ['nullable', Rule::in(EnterpriseSettingsService::CATEGORIES)],
            'scope_type' => ['nullable', Rule::in(EnterpriseSettingsService::SCOPES)],
            'branch_id' => ['nullable', 'integer', 'min:1'],
        ]);

        return ApiResponse::success($this->settings->effective($request->user(), $filters), 'Effective settings loaded.');
    }

    public function diagnostics(Request $request): JsonResponse
    {
        return ApiResponse::success($this->settings->diagnostics($request->user()), 'Settings diagnostics loaded.');
    }
}
