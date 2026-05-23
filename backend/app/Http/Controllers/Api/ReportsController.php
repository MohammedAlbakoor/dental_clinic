<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\ReportExportResource;
use App\Http\Resources\ScheduledReportResource;
use App\Models\ReportExport;
use App\Models\ScheduledReport;
use App\Services\Reports\ReportExportService;
use App\Services\Reports\ReportFilter;
use App\Services\Reports\ReportingEngine;
use App\Services\Security\DataAccessScope;
use App\Support\ApiResponse;
use App\Support\Permissions\PermissionKey;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class ReportsController extends ApiController
{
    public function __construct(
        private readonly ReportingEngine $reports,
        private readonly ReportExportService $exports,
        private readonly DataAccessScope $accessScope,
    ) {}

    public function enterprise(Request $request): JsonResponse
    {
        return ApiResponse::success(
            $this->reports->enterprise($this->filter($request)),
            'Enterprise report loaded.',
        );
    }

    public function dashboard(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->enterprise($this->filter($request)));
    }

    public function medical(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->medical($this->filter($request)));
    }

    public function appointments(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->appointmentAnalytics($this->filter($request)));
    }

    public function financial(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->accountingAnalytics($this->filter($request)));
    }

    public function inventory(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->inventoryAnalytics($this->filter($request)));
    }

    public function hr(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->doctorAnalytics($this->filter($request)));
    }

    public function assets(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->assets($this->filter($request)));
    }

    public function doctorAnalytics(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->doctorAnalytics($this->filter($request)), 'Doctor analytics loaded.');
    }

    public function branchAnalytics(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->branchAnalytics($this->filter($request)), 'Branch analytics loaded.');
    }

    public function revenueAnalytics(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->revenueAnalytics($this->filter($request)), 'Revenue analytics loaded.');
    }

    public function accountingAnalytics(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->accountingAnalytics($this->filter($request)), 'Accounting analytics loaded.');
    }

    public function inventoryAnalytics(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->inventoryAnalytics($this->filter($request)), 'Inventory analytics loaded.');
    }

    public function appointmentAnalytics(Request $request): JsonResponse
    {
        return ApiResponse::success($this->reports->appointmentAnalytics($this->filter($request)), 'Appointment analytics loaded.');
    }

    public function export(Request $request): JsonResponse
    {
        $data = $request->validate([
            'report' => ['required', Rule::in(ReportingEngine::REPORTS)],
            'format' => ['required', 'string', 'in:pdf,xlsx,csv'],
            'filters' => ['sometimes', 'array'],
        ]);

        $filters = $this->normalizeFilters($data['filters'] ?? [], $request->user());
        $this->authorizeFinancialExport($request, $data['report']);
        $export = $this->exports->queueExport($request->user(), $data['report'], $data['format'], $filters);

        return ApiResponse::accepted([
            'uuid' => $export->uuid,
            'export_id' => $export->uuid,
            'report' => $data['report'],
            'format' => $data['format'],
            'filters' => $filters,
            'status' => 'queued',
            'filename' => $export->fresh()?->filename,
        ], 'Report export queued.');
    }

    public function exports(Request $request): JsonResponse
    {
        $data = $request->validate([
            'report' => ['nullable', Rule::in(ReportingEngine::REPORTS)],
            'limit' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $query = ReportExport::query()
            ->with('requester')
            ->when($data['report'] ?? null, fn ($query, string $report) => $query->where('report', $report))
            ->when(! $this->canManageReportArtifacts($request), fn ($query) => $query->where('requested_by', $request->user()?->id))
            ->latest();

        return ApiResponse::success(
            ReportExportResource::collection($query->limit((int) ($data['limit'] ?? 50))->get()),
            'Report exports loaded.',
        );
    }

    public function download(ReportExport $reportExport)
    {
        $this->authorizeReportArtifactAccess(request(), $reportExport->requested_by);
        $this->authorizeFinancialExport(request(), $reportExport->report);
        $this->exports->auditDownload($reportExport, request()->user());

        return $this->exports->downloadResponse($reportExport);
    }

    public function schedules(Request $request): JsonResponse
    {
        $schedules = ScheduledReport::query()
            ->with('lastExport', 'creator')
            ->when(! $this->canManageReportArtifacts($request), fn ($query) => $query->where('created_by', $request->user()?->id))
            ->latest()
            ->paginate($this->perPage($request))
            ->through(fn (ScheduledReport $schedule): ScheduledReportResource => new ScheduledReportResource($schedule));

        return ApiResponse::paginated($schedules, 'Scheduled reports loaded.');
    }

    public function storeSchedule(Request $request): JsonResponse
    {
        $data = $request->validate([
            'uuid' => ['nullable', 'uuid', 'exists:scheduled_reports,uuid'],
            'name' => ['required', 'string', 'max:120'],
            'report' => ['required', Rule::in(ReportingEngine::REPORTS)],
            'format' => ['required', 'in:pdf,xlsx,csv'],
            'enabled' => ['nullable', 'boolean'],
            'frequency' => ['required', 'in:daily,weekly,monthly'],
            'time_of_day' => ['required', 'date_format:H:i'],
            'timezone' => ['nullable', 'string', 'max:64'],
            'filters' => ['nullable', 'array'],
            'recipients' => ['nullable', 'array'],
        ]);
        $data['filters'] = $this->normalizeFilters($data['filters'] ?? [], $request->user());

        return ApiResponse::success(
            new ScheduledReportResource($this->exports->upsertSchedule($request->user(), $data)),
            'Scheduled report saved.',
        );
    }

    public function processDueSchedules(): JsonResponse
    {
        return ApiResponse::success([
            'processed' => $this->exports->processDueSchedules(),
        ], 'Scheduled reports processed.');
    }

    private function filter(Request $request): ReportFilter
    {
        $data = $request->validate([
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
            'branch_id' => ['nullable', 'integer', 'min:1'],
            'doctor_id' => ['nullable', 'integer', 'min:1'],
            'patient_id' => ['nullable', 'integer', 'min:1'],
            'group_by' => ['nullable', 'in:day,week,month'],
        ]);

        $filter = ReportFilter::fromArray(
            $data,
            $this->accessScope->branchIds($request->user()),
            $this->accessScope->doctorIds($request->user()),
        );
        $this->ensureValidRange($filter);

        return $filter;
    }

    /**
     * @param  array<string, mixed>  $filters
     * @return array<string, mixed>
     */
    private function normalizeFilters(array $filters, ?\App\Models\User $user): array
    {
        $data = Validator::make($filters, [
            'from' => ['nullable', 'date'],
            'to' => ['nullable', 'date'],
            'branch_id' => ['nullable', 'integer', 'min:1'],
            'doctor_id' => ['nullable', 'integer', 'min:1'],
            'patient_id' => ['nullable', 'integer', 'min:1'],
            'group_by' => ['nullable', 'in:day,week,month'],
        ])->validate();

        $filter = ReportFilter::fromArray(
            $data,
            $this->accessScope->branchIds($user),
            $this->accessScope->doctorIds($user),
        );
        $this->ensureValidRange($filter);

        return $filter->toArray();
    }

    private function ensureValidRange(ReportFilter $filter): void
    {
        if ($filter->from->greaterThan($filter->to)) {
            throw ValidationException::withMessages([
                'from' => ['The report start date must be before or equal to the end date.'],
            ]);
        }

        if ($filter->from->diffInDays($filter->to) > 366) {
            throw ValidationException::withMessages([
                'to' => ['Report date ranges cannot exceed 366 days. Use scheduled exports or split the range for larger archives.'],
            ]);
        }
    }

    private function authorizeFinancialExport(Request $request, string $report): void
    {
        if (! in_array($report, [
            'financial',
            'revenue_analytics',
            'accounting_analytics',
            'supplier_balances',
            'purchase_invoices',
            'supplier_payments',
            'accounts_payable_aging',
            'invoice_payment_reconciliation',
        ], true)) {
            return;
        }

        abort_unless($request->user()?->hasPermission(PermissionKey::FINANCE_REPORTS_EXPORT), 403);
    }

    private function authorizeReportArtifactAccess(Request $request, ?int $ownerId): void
    {
        abort_unless(
            $ownerId !== null
            && ($ownerId === $request->user()?->id || $this->canManageReportArtifacts($request)),
            403,
        );
    }

    private function canManageReportArtifacts(Request $request): bool
    {
        return (bool) $request->user()?->hasPermission(PermissionKey::USERS_MANAGE);
    }
}
