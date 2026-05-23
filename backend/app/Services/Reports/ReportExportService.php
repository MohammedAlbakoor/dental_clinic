<?php

namespace App\Services\Reports;

use App\Jobs\GenerateReportExportJob;
use App\Jobs\ProcessScheduledReportsJob;
use App\Models\ReportExport;
use App\Models\ScheduledReport;
use App\Models\User;
use App\Services\AuditLogService;
use App\Services\Documents\SimplePdfService;
use App\Services\Notifications\NotificationService;
use App\Services\Security\DataAccessScope;
use App\Support\Audit\AuditEvent;
use App\Support\SafeStoragePath;
use App\Support\Permissions\PermissionKey;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;
use RuntimeException;
use Symfony\Component\HttpFoundation\StreamedResponse;
use Throwable;
use ZipArchive;

final class ReportExportService
{
    private const MAX_FLAT_EXPORT_ROWS = 25000;

    public function __construct(
        private readonly ReportingEngine $engine,
        private readonly NotificationService $notifications,
        private readonly AuditLogService $audit,
        private readonly DataAccessScope $accessScope,
        private readonly SimplePdfService $pdf,
    ) {}

    public function queueExport(User $user, string $report, string $format, array $filters = []): ReportExport
    {
        $this->ensureProductionQueueIsAsync();

        $export = ReportExport::query()->create([
            'report' => $report,
            'format' => $format,
            'status' => 'queued',
            'filters' => $filters,
            'storage_disk' => 'local',
            'requested_by' => $user->id,
        ]);

        GenerateReportExportJob::dispatch($export->uuid);
        $this->auditExport($export->fresh(['requester']), 'report.export.queued', [
            'filters' => $filters,
        ]);

        return $export->fresh(['requester']);
    }

    public function generate(string $exportUuid): ReportExport
    {
        $export = ReportExport::query()->where('uuid', $exportUuid)->firstOrFail();
        $export->forceFill(['status' => 'running', 'started_at' => now(), 'error_message' => null])->save();

        try {
            $requester = $export->requester;
            $filter = ReportFilter::fromArray(
                $export->filters ?? [],
                $this->accessScope->branchIds($requester),
                $this->accessScope->doctorIds($requester),
            );
            $data = $this->engine->run($export->report, $filter);
            $rows = $this->flatRows($data);
            $rowCount = count($rows);
            if ($rowCount > self::MAX_FLAT_EXPORT_ROWS) {
                throw new RuntimeException('Report export is too large. Narrow the date range or filters before exporting.');
            }
            [$contents, $mime, $extension] = $this->render($export->format, $export->report, $data, $rows);
            $filename = str($export->report)->replace('_', '-')->toString().'_'.$export->created_at->format('Ymd_His').'.'.$extension;
            $path = 'reports/'.$export->created_at->format('Y/m').'/'.$filename;
            Storage::disk($export->storage_disk)->put($path, $contents);

            $export->forceFill([
                'status' => 'completed',
                'storage_path' => $path,
                'filename' => $filename,
                'mime_type' => $mime,
                'size_bytes' => strlen($contents),
                'metadata' => [
                    'kpi_count' => count($data['kpis'] ?? []),
                    'chart_count' => count($data['charts'] ?? []),
                    'row_count' => $rowCount,
                    'pdf_pages' => $export->format === 'pdf' ? max(1, (int) ceil(($rowCount + 5) / 52)) : null,
                    'pdf_truncated' => false,
                    'filters' => $filter->toArray(),
                ],
                'completed_at' => now(),
            ])->save();

            $this->notify($export, 'Report export completed', 'report.export.completed');
            $this->auditExport($export, 'report.export.completed');

            return $export->fresh(['requester']);
        } catch (Throwable $exception) {
            $export->forceFill([
                'status' => 'failed',
                'error_message' => $exception->getMessage(),
                'completed_at' => now(),
            ])->save();
            $this->notify($export, 'Report export failed', 'report.export.failed', $exception->getMessage());
            $this->auditExport($export, 'report.export.failed', ['error' => $exception->getMessage()]);

            return $export->fresh(['requester']);
        }
    }

    public function content(ReportExport $export): array
    {
        if ($export->status !== 'completed' || ! $export->storage_path) {
            throw new RuntimeException('Report export is not ready.');
        }
        if (! SafeStoragePath::isPrivateArtifactPath($export->storage_disk, $export->storage_path, ['reports/'])) {
            abort(404);
        }
        if (! Storage::disk($export->storage_disk)->exists($export->storage_path)) {
            throw new RuntimeException('Report export file is missing.');
        }

        return [
            'contents' => Storage::disk($export->storage_disk)->get($export->storage_path),
            'filename' => $export->filename,
            'mime_type' => $export->mime_type,
        ];
    }

    public function downloadResponse(ReportExport $export): StreamedResponse
    {
        if ($export->status !== 'completed' || ! $export->storage_path) {
            throw new RuntimeException('Report export is not ready.');
        }
        if (! SafeStoragePath::isPrivateArtifactPath($export->storage_disk, $export->storage_path, ['reports/'])) {
            abort(404);
        }
        if (! Storage::disk($export->storage_disk)->exists($export->storage_path)) {
            throw new RuntimeException('Report export file is missing.');
        }

        return response()->streamDownload(function () use ($export): void {
            $stream = Storage::disk($export->storage_disk)->readStream($export->storage_path);
            if ($stream === false) {
                throw new RuntimeException('Unable to open report export stream.');
            }

            try {
                fpassthru($stream);
            } finally {
                if (is_resource($stream)) {
                    fclose($stream);
                }
            }
        }, $export->filename ?? 'report-export.'.$export->format, [
            'Content-Type' => $export->mime_type ?? 'application/octet-stream',
        ]);
    }

    public function auditDownload(ReportExport $export, User $user): void
    {
        $this->audit->record(new AuditEvent(
            event: 'report.export.downloaded',
            auditableType: ReportExport::class,
            auditableId: $export->uuid,
            properties: [
                'action' => 'report.export.downloaded',
                'report' => $export->report,
                'format' => $export->format,
                'filename' => $export->filename,
                'filters' => $export->filters,
            ],
        ), $user);
    }

    public function upsertSchedule(User $user, array $data): ScheduledReport
    {
        $schedule = isset($data['uuid'])
            ? ScheduledReport::query()->where('uuid', $data['uuid'])->firstOrFail()
            : new ScheduledReport(['created_by' => $user->id]);

        if ($schedule->exists && $schedule->created_by !== $user->id && ! $user->hasPermission(PermissionKey::USERS_MANAGE)) {
            throw ValidationException::withMessages([
                'uuid' => ['You cannot update another user report schedule.'],
            ]);
        }

        $schedule->fill([
            'name' => $data['name'] ?? ($schedule->name ?: 'Scheduled report'),
            'report' => $data['report'],
            'format' => $data['format'] ?? ($schedule->format ?: 'pdf'),
            'enabled' => (bool) ($data['enabled'] ?? $schedule->enabled ?? true),
            'frequency' => $data['frequency'] ?? ($schedule->frequency ?: 'weekly'),
            'time_of_day' => $data['time_of_day'] ?? ($schedule->time_of_day ?: '07:00'),
            'timezone' => $data['timezone'] ?? ($schedule->timezone ?: config('app.timezone', 'UTC')),
            'filters' => $data['filters'] ?? $schedule->filters ?? [],
            'recipients' => $data['recipients'] ?? $schedule->recipients ?? [],
            'updated_by' => $user->id,
        ]);
        $schedule->save();
        $schedule->forceFill(['next_run_at' => $this->nextRunAt($schedule)])->save();

        $this->audit->record(new AuditEvent(
            event: 'report.schedule.saved',
            auditableType: ScheduledReport::class,
            auditableId: $schedule->uuid,
            properties: ['report' => $schedule->report, 'frequency' => $schedule->frequency],
        ), $user);

        return $schedule->fresh(['lastExport', 'creator']);
    }

    public function processDueSchedules(): int
    {
        $count = 0;
        $schedules = ScheduledReport::query()
            ->where('enabled', true)
            ->whereNotNull('next_run_at')
            ->where('next_run_at', '<=', now())
            ->cursor();

        foreach ($schedules as $schedule) {
            $user = $schedule->creator ?? User::query()->first();
            if (! $user) {
                continue;
            }

            $export = $this->queueExport($user, $schedule->report, $schedule->format, $schedule->filters ?? []);
            $schedule->forceFill([
                'last_run_at' => now(),
                'last_export_id' => $export->id,
                'next_run_at' => $this->nextRunAt($schedule, now()),
            ])->save();
            $count++;
        }

        return $count;
    }

    public function dispatchScheduleProcessor(): void
    {
        ProcessScheduledReportsJob::dispatch();
    }

    private function render(string $format, string $report, array $data, array $rows): array
    {
        return match ($format) {
            'pdf' => [$this->renderPdf($report, $rows), 'application/pdf', 'pdf'],
            'xlsx' => [$this->renderXlsx($report, $rows), 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', 'xlsx'],
            default => [$this->renderCsv($rows), 'text/csv', 'csv'],
        };
    }

    private function renderCsv(array $rows): string
    {
        $out = fopen('php://temp', 'r+');
        fputcsv($out, ['section', 'label', 'value']);
        foreach ($rows as $row) {
            fputcsv($out, $row);
        }
        rewind($out);

        return stream_get_contents($out) ?: '';
    }

    private function renderXlsx(string $report, array $rows): string
    {
        $tmp = tempnam(sys_get_temp_dir(), 'report-xlsx-');
        if ($tmp === false) {
            throw new RuntimeException('Unable to create temporary XLSX file.');
        }

        $zip = new ZipArchive();
        if ($zip->open($tmp, ZipArchive::OVERWRITE) !== true) {
            @unlink($tmp);
            throw new RuntimeException('Unable to open XLSX archive.');
        }

        $zip->addFromString('[Content_Types].xml', $this->xmlDeclaration().'<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>');
        $zip->addFromString('_rels/.rels', $this->xmlDeclaration().'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>');
        $zip->addFromString('xl/workbook.xml', $this->xmlDeclaration().'<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="'.$this->xml($this->sheetName($report)).'" sheetId="1" r:id="rId1"/></sheets></workbook>');
        $zip->addFromString('xl/_rels/workbook.xml.rels', $this->xmlDeclaration().'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/></Relationships>');
        $zip->addFromString('xl/worksheets/sheet1.xml', $this->worksheetXml($rows));
        $zip->close();

        $contents = file_get_contents($tmp);
        @unlink($tmp);

        if ($contents === false) {
            throw new RuntimeException('Unable to read generated XLSX file.');
        }

        return $contents;
    }

    private function renderPdf(string $report, array $rows): string
    {
        return $this->pdf->renderReport($report, $rows);
    }

    private function flatRows(array $data): array
    {
        $rows = [];
        foreach (($data['summary'] ?? []) as $key => $value) {
            if (is_scalar($value)) {
                $rows[] = ['summary', (string) $key, (string) $value];
            }
        }
        foreach (($data['kpis'] ?? []) as $kpi) {
            if (is_array($kpi)) {
                $rows[] = ['kpi', (string) ($kpi['label'] ?? ''), (string) ($kpi['value'] ?? '')];
            }
        }
        foreach (($data['charts'] ?? []) as $chart => $points) {
            if (! is_array($points)) {
                continue;
            }
            foreach ($points as $point) {
                if (is_array($point)) {
                    $rows[] = [(string) $chart, (string) ($point['label'] ?? ''), (string) ($point['value'] ?? $point['count'] ?? '')];
                }
            }
        }

        foreach ($data as $key => $value) {
            if (is_scalar($value)) {
                $rows[] = ['metric', (string) $key, (string) $value];
            }
        }
        foreach ($this->tableRows($data) as $row) {
            $rows[] = $row;
        }

        return $rows;
    }

    /**
     * @return array<int, array{0: string, 1: string, 2: string}>
     */
    private function tableRows(array $data, string $prefix = ''): array
    {
        $rows = [];
        foreach ($data as $key => $value) {
            if (! is_array($value)) {
                continue;
            }

            $section = $prefix === '' ? (string) $key : $prefix.'.'.$key;
            if ($this->isListOfRows($value)) {
                foreach ($value as $index => $record) {
                    foreach ($record as $column => $cell) {
                        if (is_scalar($cell) || $cell === null) {
                            $rows[] = [$section, $index.'.'.$column, (string) $cell];
                        }
                    }
                }
                continue;
            }

            if ($this->isAssoc($value)) {
                foreach ($value as $column => $cell) {
                    if (is_scalar($cell) || $cell === null) {
                        $rows[] = [$section, (string) $column, (string) $cell];
                    }
                }
                $rows = [...$rows, ...$this->tableRows($value, $section)];
            }
        }

        return $rows;
    }

    private function worksheetXml(array $rows): string
    {
        $rows = [['Section', 'Label', 'Value'], ...$rows];

        $sheetData = collect($rows)
            ->map(function (array $row, int $index): string {
                $rowNumber = $index + 1;
                $cells = collect(array_values($row))
                    ->take(3)
                    ->map(fn (mixed $value, int $column): string => $this->xlsxCell($rowNumber, $column, (string) $value))
                    ->implode('');

                return '<row r="'.$rowNumber.'">'.$cells.'</row>';
            })
            ->implode('');

        return $this->xmlDeclaration().'<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>'.$sheetData.'</sheetData></worksheet>';
    }

    private function xlsxCell(int $row, int $column, string $value): string
    {
        $reference = $this->columnName($column).$row;

        return '<c r="'.$reference.'" t="inlineStr"><is><t>'.$this->xml($value).'</t></is></c>';
    }

    private function columnName(int $zeroBased): string
    {
        $name = '';
        $index = $zeroBased + 1;
        while ($index > 0) {
            $mod = ($index - 1) % 26;
            $name = chr(65 + $mod).$name;
            $index = intdiv($index - $mod, 26);
        }

        return $name;
    }

    private function sheetName(string $report): string
    {
        return str($report)->replace([':', '\\', '/', '?', '*', '[', ']'], '-')->limit(31, '')->toString();
    }

    private function xml(string $value): string
    {
        return htmlspecialchars($value, ENT_QUOTES | ENT_XML1, 'UTF-8');
    }

    private function xmlDeclaration(): string
    {
        return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
    }

    private function isListOfRows(array $value): bool
    {
        return array_is_list($value)
            && $value !== []
            && collect($value)->every(fn (mixed $row): bool => is_array($row) && $this->isAssoc($row));
    }

    private function isAssoc(array $value): bool
    {
        return ! array_is_list($value);
    }

    private function nextRunAt(ScheduledReport $schedule, ?Carbon $from = null): Carbon
    {
        $base = ($from ?? now())->copy();
        [$hour, $minute] = array_map('intval', explode(':', $schedule->time_of_day ?: '07:00'));
        $candidate = $base->copy()->timezone($schedule->timezone ?: config('app.timezone', 'UTC'))->setTime($hour, $minute);
        while ($candidate->lessThanOrEqualTo($base)) {
            match ($schedule->frequency) {
                'daily' => $candidate->addDay(),
                'monthly' => $candidate->addMonthNoOverflow(),
                default => $candidate->addWeek(),
            };
        }

        return $candidate->timezone(config('app.timezone', 'UTC'));
    }

    private function notify(ReportExport $export, string $title, string $type, ?string $body = null): void
    {
        $user = $export->requester;
        if (! $user) {
            return;
        }

        $this->notifications->createForUser($user, [
            'type' => $type,
            'category' => 'system',
            'priority' => $type === 'report.export.failed' ? 'high' : 'normal',
            'title' => $title,
            'body' => $body ?? ($export->filename ?: $export->report),
            'action_url' => '/reports',
            'source_type' => 'report_export',
            'source_id' => $export->uuid,
            'data' => ['report_export_uuid' => $export->uuid, 'report' => $export->report],
            'push_ready' => true,
        ]);
    }

    private function auditExport(ReportExport $export, string $event, array $properties = []): void
    {
        $this->audit->record(new AuditEvent(
            event: $event,
            auditableType: ReportExport::class,
            auditableId: $export->uuid,
            properties: ['action' => $event, 'report' => $export->report, 'format' => $export->format, ...$properties],
        ), $export->requester);
    }

    private function ensureProductionQueueIsAsync(): void
    {
        if (app()->environment('production') && config('queue.default') === 'sync') {
            throw ValidationException::withMessages([
                'queue' => ['Report exports require an async queue worker in production. Set QUEUE_CONNECTION to redis, database, or another async driver.'],
            ]);
        }
    }
}
