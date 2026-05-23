<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\AccountingPeriodResource;
use App\Models\AccountingPeriod;
use App\Models\User;
use App\Services\Accounting\AccountingPeriodService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AccountingPeriodController extends ApiController
{
    public function __construct(private readonly AccountingPeriodService $accountingPeriodService) {}

    public function index(Request $request): JsonResponse
    {
        $periods = AccountingPeriod::query()
            ->when($request->filled('status'), fn (Builder $query) => $query->where('status', $request->string('status')->toString()))
            ->orderByDesc('starts_on');

        $paginated = $periods
            ->paginate($this->perPage($request))
            ->through(fn (AccountingPeriod $period): AccountingPeriodResource => new AccountingPeriodResource($period));

        return ApiResponse::paginated($paginated, meta: [
            'statuses' => [AccountingPeriod::STATUS_OPEN, AccountingPeriod::STATUS_CLOSED],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'starts_on' => ['required', 'date'],
            'ends_on' => ['required', 'date'],
            'status' => ['nullable', Rule::in([AccountingPeriod::STATUS_OPEN, AccountingPeriod::STATUS_CLOSED])],
            'notes' => ['nullable', 'string'],
        ]);

        /** @var User|null $actor */
        $actor = $request->user();
        $period = $this->accountingPeriodService->create($data, $actor);

        return ApiResponse::created(new AccountingPeriodResource($period), 'Accounting period created.');
    }

    public function close(Request $request, AccountingPeriod $accountingPeriod): JsonResponse
    {
        $data = $request->validate([
            'notes' => ['nullable', 'string'],
        ]);

        /** @var User|null $actor */
        $actor = $request->user();
        $period = $this->accountingPeriodService->close($accountingPeriod, $actor, $data['notes'] ?? null);

        return ApiResponse::success(new AccountingPeriodResource($period), 'Accounting period closed.');
    }

    public function reopen(Request $request, AccountingPeriod $accountingPeriod): JsonResponse
    {
        $data = $request->validate([
            'notes' => ['nullable', 'string'],
        ]);

        /** @var User|null $actor */
        $actor = $request->user();
        $period = $this->accountingPeriodService->reopen($accountingPeriod, $actor, $data['notes'] ?? null);

        return ApiResponse::success(new AccountingPeriodResource($period), 'Accounting period reopened.');
    }
}
