<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\BackupRunResource;
use App\Http\Resources\BackupScheduleResource;
use App\Models\BackupRun;
use App\Services\Backups\BackupService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

final class BackupController extends ApiController
{
    public function __construct(private readonly BackupService $backups) {}

    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'status' => ['nullable', Rule::in(['queued', 'running', 'completed', 'failed'])],
            'type' => ['nullable', Rule::in(['manual', 'scheduled', 'restore'])],
            'limit' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $query = BackupRun::query()
            ->with('requester', 'sourceBackup')
            ->when($data['status'] ?? null, fn ($query, string $status) => $query->where('status', $status))
            ->when($data['type'] ?? null, fn ($query, string $type) => $query->where('type', $type))
            ->latest();

        return ApiResponse::success(
            BackupRunResource::collection($query->limit((int) ($data['limit'] ?? 50))->get()),
            'Backup history loaded.',
        );
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'storage_disk' => ['nullable', 'string', 'max:80'],
            'include_attachments' => ['nullable', 'boolean'],
            'cloud_enabled' => ['nullable', 'boolean'],
            'cloud_disk' => ['nullable', 'string', 'max:80'],
            'metadata' => ['nullable', 'array'],
        ]);

        return ApiResponse::accepted(
            new BackupRunResource($this->backups->queueBackup($request->user(), $data)),
            'Backup queued.',
        );
    }

    public function show(BackupRun $backupRun): JsonResponse
    {
        return ApiResponse::success(
            new BackupRunResource($backupRun->load('requester', 'sourceBackup')),
            'Backup loaded.',
        );
    }

    public function validateBackup(BackupRun $backupRun): JsonResponse
    {
        return ApiResponse::success(
            $this->backups->validate($backupRun),
            'Backup validation completed.',
        );
    }

    public function restore(Request $request, BackupRun $backupRun): JsonResponse
    {
        $data = $request->validate([
            'mode' => ['nullable', Rule::in(['merge', 'replace'])],
            'confirm_backup_uuid' => ['required', 'string', 'same:backup_uuid'],
            'backup_uuid' => ['required', 'string', 'in:'.$backupRun->uuid],
        ]);

        return ApiResponse::accepted(
            new BackupRunResource($this->backups->queueRestore($backupRun, $request->user(), $data['mode'] ?? 'merge')),
            'Restore queued.',
        );
    }

    public function schedules(): JsonResponse
    {
        return ApiResponse::success(
            BackupScheduleResource::collection($this->backups->schedules()),
            'Backup schedules loaded.',
        );
    }

    public function storeSchedule(Request $request): JsonResponse
    {
        $data = $request->validate([
            'uuid' => ['nullable', 'uuid', 'exists:backup_schedules,uuid'],
            'name' => ['nullable', 'string', 'max:120'],
            'enabled' => ['nullable', 'boolean'],
            'frequency' => ['required', Rule::in(['hourly', 'daily', 'weekly', 'monthly'])],
            'time_of_day' => ['required', 'date_format:H:i'],
            'timezone' => ['nullable', 'string', 'max:64'],
            'target_disk' => ['nullable', 'string', 'max:80'],
            'cloud_enabled' => ['nullable', 'boolean'],
            'cloud_disk' => ['nullable', 'string', 'max:80'],
            'include_attachments' => ['nullable', 'boolean'],
            'retention_days' => ['nullable', 'integer', 'min:1', 'max:3650'],
            'metadata' => ['nullable', 'array'],
        ]);

        return ApiResponse::success(
            new BackupScheduleResource($this->backups->upsertSchedule($request->user(), $data)),
            'Backup schedule saved.',
        );
    }

    public function processDueSchedules(): JsonResponse
    {
        return ApiResponse::success([
            'processed' => $this->backups->processDueSchedules(),
        ], 'Scheduled backups processed.');
    }
}
