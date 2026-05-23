<?php

namespace App\Http\Controllers\Api;

use App\Services\Sync\SyncService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class SyncController extends ApiController
{
    public function __construct(private readonly SyncService $syncService) {}

    public function push(Request $request): JsonResponse
    {
        $data = $request->validate([
            'device_id' => ['nullable', 'string', 'max:96'],
            'operations' => ['required', 'array', 'max:100'],
            'operations.*.operation_uuid' => ['required', 'uuid'],
            'operations.*.entity_table' => ['required', 'string', 'max:64'],
            'operations.*.entity_uuid' => ['required', 'uuid'],
            'operations.*.operation' => ['required', 'string', 'max:64'],
            'operations.*.payload' => ['nullable', 'array'],
            'operations.*.version' => ['nullable', 'integer', 'min:0'],
            'operations.*.attempt' => ['nullable', 'integer', 'min:1'],
            'operations.*.created_at' => ['nullable', 'date'],
        ]);

        return ApiResponse::success(
            $this->syncService->push(
                $data['operations'],
                $request->user(),
                $data['device_id'] ?? null,
            ),
            'Sync push processed.',
        );
    }

    public function pull(Request $request): JsonResponse
    {
        $data = $request->validate([
            'device_id' => ['nullable', 'string', 'max:96'],
            'checkpoint' => ['nullable', 'date'],
            'entity_tables' => ['nullable', 'string'],
            'limit' => ['nullable', 'integer', 'min:1', 'max:500'],
        ]);

        $tables = collect(explode(',', (string) ($data['entity_tables'] ?? '')))
            ->map(fn (string $table): string => trim($table))
            ->filter()
            ->values()
            ->all();

        $payload = $this->syncService->pull(
            $data['checkpoint'] ?? null,
            $tables,
            (int) ($data['limit'] ?? 100),
            $request->user(),
        );

        if (($data['device_id'] ?? null) && isset($payload['checkpoint'])) {
            $this->syncService->saveCheckpoint(
                $request->user(),
                $data['device_id'],
                $payload['checkpoint'],
            );
        }

        return ApiResponse::success($payload, 'Sync pull processed.');
    }

    public function acknowledgements(Request $request): JsonResponse
    {
        $data = $request->validate([
            'device_id' => ['required', 'string', 'max:96'],
            'checkpoint' => ['required', 'date'],
            'scope' => ['nullable', 'string', 'max:64'],
        ]);

        $this->syncService->saveCheckpoint(
            $request->user(),
            $data['device_id'],
            $data['checkpoint'],
            $data['scope'] ?? 'default',
        );

        return ApiResponse::success([
            'checkpoint' => $data['checkpoint'],
        ], 'Sync acknowledgement stored.');
    }

    public function checkpoint(Request $request): JsonResponse
    {
        $data = $request->validate([
            'device_id' => ['required', 'string', 'max:96'],
            'scope' => ['nullable', 'string', 'max:64'],
        ]);

        return ApiResponse::success([
            'checkpoint' => $this->syncService->checkpoint(
                $request->user(),
                $data['device_id'],
                $data['scope'] ?? 'default',
            ),
        ]);
    }

    public function resolveConflict(Request $request): JsonResponse
    {
        $data = $request->validate([
            'device_id' => ['nullable', 'string', 'max:96'],
            'operation_uuid' => ['required', 'uuid'],
            'entity_table' => ['required', 'string', 'max:64'],
            'entity_uuid' => ['required', 'uuid'],
            'operation' => ['required', 'string', 'max:64'],
            'strategy' => ['required', 'in:local_wins,server_wins,manual_merge'],
            'resolved_payload' => ['required', 'array'],
            'version' => ['required', 'integer', 'min:0'],
        ]);

        return ApiResponse::success(
            $this->syncService->resolveConflict(
                $data,
                $request->user(),
                $data['device_id'] ?? null,
            ),
            'Sync conflict resolution processed.',
        );
    }

    public function status(Request $request): JsonResponse
    {
        $data = $request->validate([
            'device_id' => ['nullable', 'string', 'max:96'],
        ]);

        return ApiResponse::success(
            $this->syncService->status($request->user(), $data['device_id'] ?? null),
        );
    }
}
