<?php

namespace App\Services\Backups;

use App\Jobs\CreateBackupJob;
use App\Jobs\RestoreBackupJob;
use App\Models\BackupRun;
use App\Models\BackupSchedule;
use App\Models\ClinicalAttachment;
use App\Models\User;
use App\Services\AuditLogService;
use App\Services\Notifications\NotificationService;
use App\Support\Audit\AuditEvent;
use App\Support\SafeStoragePath;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use JsonException;
use RuntimeException;
use Throwable;

final class BackupService
{
    private const FORMAT = 'dental-clinic-backup-v1';

    private const EXCLUDED_TABLES = [
        'backup_runs',
        'backup_schedules',
        'cache',
        'cache_locks',
        'failed_jobs',
        'job_batches',
        'jobs',
        'migrations',
        'password_reset_tokens',
        'personal_access_tokens',
        'sessions',
        'sync_client_checkpoints',
        'sync_operation_logs',
    ];

    public function __construct(
        private readonly BackupStorage $storage,
        private readonly NotificationService $notifications,
        private readonly AuditLogService $audit,
    ) {}

    public function queueBackup(User $user, array $payload, string $type = 'manual'): BackupRun
    {
        $run = BackupRun::query()->create([
            'type' => $type,
            'status' => 'queued',
            'storage_disk' => $payload['storage_disk'] ?? $payload['target_disk'] ?? 'local',
            'include_attachments' => (bool) ($payload['include_attachments'] ?? false),
            'cloud_enabled' => (bool) ($payload['cloud_enabled'] ?? false),
            'cloud_disk' => $payload['cloud_disk'] ?? null,
            'metadata' => $payload['metadata'] ?? null,
            'requested_by' => $user->id,
        ]);

        CreateBackupJob::dispatch($run->uuid);

        return $run->fresh(['requester']);
    }

    public function performBackup(string $backupUuid): BackupRun
    {
        $run = BackupRun::query()->where('uuid', $backupUuid)->firstOrFail();
        $run->forceFill([
            'status' => 'running',
            'started_at' => now(),
            'error_message' => null,
        ])->save();

        try {
            $payload = $this->buildPayload($run);
            $contents = json_encode($payload, JSON_THROW_ON_ERROR);
            $checksum = hash('sha256', $contents);
            $filename = 'backup_'.$run->created_at->format('Ymd_His').'_'.$run->uuid.'.json';
            $path = 'backups/'.$run->created_at->format('Y/m').'/'.$filename;

            $this->storage->put($run->storage_disk, $path, $contents);
            $cloudPath = null;
            if ($run->cloud_enabled && $run->cloud_disk) {
                $cloudPath = 'cloud/'.$path;
                $this->storage->put($run->cloud_disk, $cloudPath, $contents);
            }

            $run->forceFill([
                'status' => 'completed',
                'storage_path' => $path,
                'filename' => $filename,
                'checksum' => $checksum,
                'size_bytes' => strlen($contents),
                'cloud_path' => $cloudPath,
                'validation_status' => 'valid',
                'validation_report' => $this->reportForPayload($payload, true, []),
                'completed_at' => now(),
            ])->save();

            $this->notify($run, 'Backup completed', 'backup.completed', 'success');
            $this->auditRun($run, 'backup.completed');

            return $run->fresh(['requester']);
        } catch (Throwable $exception) {
            $run->forceFill([
                'status' => 'failed',
                'validation_status' => 'invalid',
                'error_message' => $exception->getMessage(),
                'completed_at' => now(),
            ])->save();
            $this->notify($run, 'Backup failed', 'backup.failed', 'danger', $exception->getMessage());
            $this->auditRun($run, 'backup.failed', ['error' => $exception->getMessage()]);

            return $run->fresh(['requester']);
        }
    }

    /**
     * @return array<string, mixed>
     */
    public function validate(BackupRun $run): array
    {
        try {
            $payload = $this->readPayload($run);
            $warnings = [];
            if (($payload['format'] ?? null) !== self::FORMAT) {
                throw new RuntimeException('Unsupported backup format.');
            }

            $tables = is_array($payload['tables'] ?? null) ? $payload['tables'] : [];
            foreach (array_keys($tables) as $table) {
                if (! Schema::hasTable($table)) {
                    $warnings[] = "Table [{$table}] does not exist in the current schema.";
                }
            }

            $report = $this->reportForPayload($payload, true, $warnings);
            $checksum = $run->storage_path ? hash('sha256', $this->storage->get($run->storage_disk, $run->storage_path)) : null;
            $report['checksum_match'] = ! $run->checksum || $run->checksum === $checksum;
            if (! $report['checksum_match']) {
                $report['valid'] = false;
                $report['warnings'][] = 'Stored checksum does not match backup contents.';
            }

            $run->forceFill([
                'validation_status' => $report['valid'] ? 'valid' : 'invalid',
                'validation_report' => $report,
            ])->save();

            return $report;
        } catch (Throwable $exception) {
            $report = [
                'valid' => false,
                'error' => $exception->getMessage(),
                'warnings' => [],
                'tables' => [],
                'row_count' => 0,
            ];
            $run->forceFill([
                'validation_status' => 'invalid',
                'validation_report' => $report,
                'error_message' => $exception->getMessage(),
            ])->save();

            return $report;
        }
    }

    public function queueRestore(BackupRun $source, User $user, string $mode = 'merge'): BackupRun
    {
        if ($source->status !== 'completed') {
            throw new RuntimeException('Only completed backups can be restored.');
        }

        $validation = $this->validate($source);
        if (! ($validation['valid'] ?? false)) {
            throw new RuntimeException('Backup validation failed.');
        }

        $run = BackupRun::query()->create([
            'type' => 'restore',
            'status' => 'queued',
            'source_backup_id' => $source->id,
            'storage_disk' => $source->storage_disk,
            'storage_path' => $source->storage_path,
            'filename' => $source->filename,
            'format' => $source->format,
            'checksum' => $source->checksum,
            'size_bytes' => $source->size_bytes,
            'include_attachments' => $source->include_attachments,
            'cloud_enabled' => $source->cloud_enabled,
            'cloud_disk' => $source->cloud_disk,
            'cloud_path' => $source->cloud_path,
            'validation_status' => 'valid',
            'validation_report' => $validation,
            'restore_mode' => $mode,
            'requested_by' => $user->id,
        ]);

        RestoreBackupJob::dispatch($run->uuid);

        return $run->fresh(['requester', 'sourceBackup']);
    }

    public function performRestore(string $restoreUuid): BackupRun
    {
        $run = BackupRun::query()->with('sourceBackup')->where('uuid', $restoreUuid)->firstOrFail();
        $source = $run->sourceBackup;
        if (! $source) {
            throw new RuntimeException('Restore source backup is missing.');
        }

        $run->forceFill(['status' => 'running', 'started_at' => now(), 'error_message' => null])->save();

        try {
            $payload = $this->readPayload($source);
            $restoredRows = $this->restorePayload($payload, $run->restore_mode ?: 'merge');
            $this->restoreAttachments($payload);

            $run->forceFill([
                'status' => 'completed',
                'metadata' => ['restored_rows' => $restoredRows],
                'completed_at' => now(),
            ])->save();
            $this->notify($run, 'Restore completed', 'backup.restore.completed', 'success', "{$restoredRows} row(s) restored.");
            $this->auditRun($run, 'backup.restore.completed', ['restored_rows' => $restoredRows]);

            return $run->fresh(['requester', 'sourceBackup']);
        } catch (Throwable $exception) {
            $run->forceFill([
                'status' => 'failed',
                'error_message' => $exception->getMessage(),
                'completed_at' => now(),
            ])->save();
            $this->notify($run, 'Restore failed', 'backup.restore.failed', 'danger', $exception->getMessage());
            $this->auditRun($run, 'backup.restore.failed', ['error' => $exception->getMessage()]);

            return $run->fresh(['requester', 'sourceBackup']);
        }
    }

    /**
     * @return Collection<int, BackupSchedule>
     */
    public function schedules(): Collection
    {
        return BackupSchedule::query()
            ->with('lastBackup', 'creator')
            ->latest()
            ->get();
    }

    public function upsertSchedule(User $user, array $data): BackupSchedule
    {
        $schedule = isset($data['uuid'])
            ? BackupSchedule::query()->where('uuid', $data['uuid'])->firstOrFail()
            : new BackupSchedule(['created_by' => $user->id]);

        $schedule->fill([
            'name' => $data['name'] ?? ($schedule->name ?: 'Clinic backup'),
            'enabled' => (bool) ($data['enabled'] ?? $schedule->enabled ?? true),
            'frequency' => $data['frequency'] ?? ($schedule->frequency ?: 'daily'),
            'time_of_day' => $data['time_of_day'] ?? ($schedule->time_of_day ?: '02:00'),
            'timezone' => $data['timezone'] ?? ($schedule->timezone ?: config('app.timezone', 'UTC')),
            'target_disk' => $data['target_disk'] ?? ($schedule->target_disk ?: 'local'),
            'cloud_enabled' => (bool) ($data['cloud_enabled'] ?? $schedule->cloud_enabled ?? false),
            'cloud_disk' => $data['cloud_disk'] ?? $schedule->cloud_disk,
            'include_attachments' => (bool) ($data['include_attachments'] ?? $schedule->include_attachments ?? false),
            'retention_days' => (int) ($data['retention_days'] ?? ($schedule->retention_days ?: 30)),
            'metadata' => $data['metadata'] ?? $schedule->metadata,
            'updated_by' => $user->id,
        ]);
        $schedule->save();

        $schedule->forceFill([
            'next_run_at' => $this->nextRunAt($schedule),
        ])->save();

        $this->audit->record(new AuditEvent(
            event: 'backup.schedule.saved',
            auditableType: BackupSchedule::class,
            auditableId: $schedule->uuid,
            properties: ['frequency' => $schedule->frequency, 'enabled' => $schedule->enabled],
        ), $user);

        return $schedule->fresh(['lastBackup', 'creator']);
    }

    public function processDueSchedules(): int
    {
        $count = 0;
        $schedules = BackupSchedule::query()
            ->where('enabled', true)
            ->whereNotNull('next_run_at')
            ->where('next_run_at', '<=', now())
            ->get();

        foreach ($schedules as $schedule) {
            $user = $schedule->creator ?? User::query()->first();
            if (! $user) {
                continue;
            }

            $run = $this->queueBackup($user, [
                'target_disk' => $schedule->target_disk,
                'include_attachments' => $schedule->include_attachments,
                'cloud_enabled' => $schedule->cloud_enabled,
                'cloud_disk' => $schedule->cloud_disk,
                'metadata' => ['schedule_uuid' => $schedule->uuid],
            ], 'scheduled');

            $schedule->forceFill([
                'last_run_at' => now(),
                'last_backup_id' => $run->id,
                'next_run_at' => $this->nextRunAt($schedule, now()),
            ])->save();
            $count++;
        }

        return $count;
    }

    /**
     * @return array<string, mixed>
     */
    private function buildPayload(BackupRun $run): array
    {
        $tables = [];
        foreach ($this->tableNames() as $table) {
            if (in_array($table, self::EXCLUDED_TABLES, true)) {
                continue;
            }

            $rows = DB::table($table)->get()->map(fn (object $row): array => (array) $row)->all();
            $tables[$table] = [
                'columns' => Schema::getColumnListing($table),
                'rows' => $rows,
            ];
        }

        return [
            'format' => self::FORMAT,
            'created_at' => now()->toISOString(),
            'application' => 'dental_clinic',
            'database_driver' => DB::connection()->getDriverName(),
            'tables' => $tables,
            'attachments' => $run->include_attachments ? $this->attachmentPayloads() : [],
        ];
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    private function attachmentPayloads(): array
    {
        return ClinicalAttachment::query()
            ->whereNotNull('storage_disk')
            ->whereNotNull('storage_path')
            ->get()
            ->map(function (ClinicalAttachment $attachment): array {
                try {
                    if (! SafeStoragePath::isPrivateArtifactPath(
                        $attachment->storage_disk,
                        $attachment->storage_path,
                        ['clinical_attachments/'],
                    )) {
                        return [
                            'uuid' => $attachment->uuid,
                            'storage_disk' => $attachment->storage_disk,
                            'storage_path' => $attachment->storage_path,
                            'error' => 'Invalid private attachment path.',
                        ];
                    }
                    if (! $this->storage->exists($attachment->storage_disk, $attachment->storage_path)) {
                        return [
                            'uuid' => $attachment->uuid,
                            'storage_disk' => $attachment->storage_disk,
                            'storage_path' => $attachment->storage_path,
                            'missing' => true,
                        ];
                    }
                    $contents = $this->storage->get($attachment->storage_disk, $attachment->storage_path);

                    return [
                        'uuid' => $attachment->uuid,
                        'storage_disk' => $attachment->storage_disk,
                        'storage_path' => $attachment->storage_path,
                        'checksum' => hash('sha256', $contents),
                        'size_bytes' => strlen($contents),
                        'contents_base64' => base64_encode($contents),
                    ];
                } catch (Throwable $exception) {
                    return [
                        'uuid' => $attachment->uuid,
                        'storage_disk' => $attachment->storage_disk,
                        'storage_path' => $attachment->storage_path,
                        'error' => $exception->getMessage(),
                    ];
                }
            })
            ->values()
            ->all();
    }

    /**
     * @return array<int, string>
     */
    private function tableNames(): array
    {
        $driver = DB::connection()->getDriverName();

        if ($driver === 'sqlite') {
            return collect(DB::select("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'"))
                ->pluck('name')
                ->map(fn ($name): string => (string) $name)
                ->values()
                ->all();
        }

        if (in_array($driver, ['mysql', 'mariadb'], true)) {
            return collect(DB::select('SHOW FULL TABLES WHERE Table_type = "BASE TABLE"'))
                ->map(fn (object $row): string => (string) array_values((array) $row)[0])
                ->values()
                ->all();
        }

        if ($driver === 'pgsql') {
            return collect(DB::select("SELECT tablename FROM pg_tables WHERE schemaname = 'public'"))
                ->pluck('tablename')
                ->map(fn ($name): string => (string) $name)
                ->values()
                ->all();
        }

        return collect(DB::select("SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_TYPE = 'BASE TABLE'"))
            ->pluck('TABLE_NAME')
            ->map(fn ($name): string => (string) $name)
            ->values()
            ->all();
    }

    /**
     * @return array<string, mixed>
     */
    private function readPayload(BackupRun $run): array
    {
        if (! SafeStoragePath::isPrivateArtifactPath($run->storage_disk, $run->storage_path, ['backups/'])) {
            throw new RuntimeException('Backup file path is invalid.');
        }
        if (! $run->storage_path || ! $this->storage->exists($run->storage_disk, $run->storage_path)) {
            throw new RuntimeException('Backup file is missing.');
        }

        try {
            return json_decode($this->storage->get($run->storage_disk, $run->storage_path), true, 512, JSON_THROW_ON_ERROR);
        } catch (JsonException $exception) {
            throw new RuntimeException('Backup file is not valid JSON: '.$exception->getMessage(), previous: $exception);
        }
    }

    /**
     * @param  array<string, mixed>  $payload
     */
    private function restorePayload(array $payload, string $mode): int
    {
        $tables = is_array($payload['tables'] ?? null) ? $payload['tables'] : [];
        $restoredRows = 0;

        $this->withoutForeignKeys(function () use ($tables, $mode, &$restoredRows): void {
            DB::transaction(function () use ($tables, $mode, &$restoredRows): void {
                foreach ($tables as $table => $tablePayload) {
                    if (! Schema::hasTable($table) || in_array($table, self::EXCLUDED_TABLES, true)) {
                        continue;
                    }

                    $columns = Schema::getColumnListing($table);
                    $rows = is_array($tablePayload['rows'] ?? null) ? $tablePayload['rows'] : [];
                    if ($mode === 'replace') {
                        DB::table($table)->delete();
                    }

                    foreach ($rows as $row) {
                        if (! is_array($row)) {
                            continue;
                        }

                        $filtered = array_intersect_key($row, array_flip($columns));
                        if ($filtered === []) {
                            continue;
                        }

                        $identity = $this->identityFor($filtered);
                        if ($identity) {
                            DB::table($table)->updateOrInsert($identity, $filtered);
                        } else {
                            DB::table($table)->insert($filtered);
                        }
                        $restoredRows++;
                    }
                }
            });
        });

        return $restoredRows;
    }

    /**
     * @param  array<string, mixed>  $row
     * @return array<string, mixed>|null
     */
    private function identityFor(array $row): ?array
    {
        if (array_key_exists('id', $row)) {
            return ['id' => $row['id']];
        }
        if (array_key_exists('uuid', $row)) {
            return ['uuid' => $row['uuid']];
        }

        return $row === [] ? null : $row;
    }

    /**
     * @param  array<string, mixed>  $payload
     */
    private function restoreAttachments(array $payload): void
    {
        foreach (($payload['attachments'] ?? []) as $attachment) {
            if (! is_array($attachment) || empty($attachment['contents_base64'])) {
                continue;
            }
            $disk = (string) ($attachment['storage_disk'] ?? 'local');
            $path = (string) ($attachment['storage_path'] ?? '');
            if (! SafeStoragePath::isPrivateArtifactPath($disk, $path, ['clinical_attachments/'])) {
                continue;
            }
            $contents = base64_decode((string) $attachment['contents_base64'], true);
            if ($contents !== false) {
                $this->storage->put($disk, $path, $contents);
            }
        }
    }

    private function withoutForeignKeys(callable $callback): void
    {
        $driver = DB::connection()->getDriverName();
        if ($driver === 'sqlite') {
            DB::statement('PRAGMA foreign_keys = OFF');
            try {
                $callback();
            } finally {
                DB::statement('PRAGMA foreign_keys = ON');
            }

            return;
        }

        if (in_array($driver, ['mysql', 'mariadb'], true)) {
            DB::statement('SET FOREIGN_KEY_CHECKS=0');
            try {
                $callback();
            } finally {
                DB::statement('SET FOREIGN_KEY_CHECKS=1');
            }

            return;
        }

        $callback();
    }

    /**
     * @param  array<string, mixed>  $payload
     * @param  array<int, string>  $warnings
     * @return array<string, mixed>
     */
    private function reportForPayload(array $payload, bool $valid, array $warnings): array
    {
        $tables = is_array($payload['tables'] ?? null) ? $payload['tables'] : [];
        $rowCount = 0;
        foreach ($tables as $tablePayload) {
            $rowCount += is_array($tablePayload['rows'] ?? null) ? count($tablePayload['rows']) : 0;
        }

        return [
            'valid' => $valid,
            'format' => $payload['format'] ?? null,
            'created_at' => $payload['created_at'] ?? null,
            'tables' => array_keys($tables),
            'table_count' => count($tables),
            'row_count' => $rowCount,
            'attachments_count' => is_array($payload['attachments'] ?? null) ? count($payload['attachments']) : 0,
            'warnings' => $warnings,
        ];
    }

    private function nextRunAt(BackupSchedule $schedule, ?Carbon $from = null): Carbon
    {
        $base = ($from ?? now())->copy();
        $timezone = $schedule->timezone ?: config('app.timezone', 'UTC');
        [$hour, $minute] = array_map('intval', explode(':', $schedule->time_of_day ?: '02:00'));
        $candidate = $base->copy()->timezone($timezone)->setTime($hour, $minute);

        if ($schedule->frequency === 'hourly') {
            return $base->addHour();
        }

        while ($candidate->lessThanOrEqualTo($base)) {
            match ($schedule->frequency) {
                'weekly' => $candidate->addWeek(),
                'monthly' => $candidate->addMonthNoOverflow(),
                default => $candidate->addDay(),
            };
        }

        return $candidate->timezone(config('app.timezone', 'UTC'));
    }

    private function notify(BackupRun $run, string $title, string $type, string $tone, ?string $body = null): void
    {
        $user = $run->requester;
        if (! $user) {
            return;
        }

        $this->notifications->createForUser($user, [
            'type' => $type,
            'category' => 'system',
            'priority' => $tone === 'danger' ? 'urgent' : 'normal',
            'title' => $title,
            'body' => $body ?? ($run->filename ?: $run->uuid),
            'action_url' => '/settings',
            'source_type' => 'backup_run',
            'source_id' => $run->uuid,
            'data' => [
                'backup_uuid' => $run->uuid,
                'status' => $run->status,
                'type' => $run->type,
            ],
            'push_ready' => true,
        ]);
    }

    private function auditRun(BackupRun $run, string $event, array $properties = []): void
    {
        $this->audit->record(new AuditEvent(
            event: $event,
            auditableType: BackupRun::class,
            auditableId: $run->uuid,
            properties: [
                'status' => $run->status,
                'type' => $run->type,
                'storage_disk' => $run->storage_disk,
                'storage_path' => $run->storage_path,
                ...$properties,
            ],
        ), $run->requester);
    }
}
