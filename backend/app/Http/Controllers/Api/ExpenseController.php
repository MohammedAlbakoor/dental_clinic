<?php

namespace App\Http\Controllers\Api;

use App\Http\Requests\Accounting\StoreExpenseRequest;
use App\Http\Resources\ExpenseResource;
use App\Models\Expense;
use App\Models\User;
use App\Services\Accounting\AccountingService;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ExpenseController extends ApiController
{
    public function __construct(private readonly AccountingService $accountingService) {}

    public function index(Request $request): JsonResponse
    {
        $expenses = Expense::query()
            ->with(['category', 'cashbox', 'bankAccount'])
            ->when($request->filled('category'), fn (Builder $query) => $query->whereHas('category', fn (Builder $categoryQuery) => $categoryQuery->where('code', $request->string('category')->toString())))
            ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
            ->when($request->filled('payment_method'), fn (Builder $query) => $query->where('payment_method', $request->string('payment_method')->toString()))
            ->when($request->filled('from'), fn (Builder $query) => $query->where('expense_date', '>=', $request->date('from')))
            ->when($request->filled('to'), fn (Builder $query) => $query->where('expense_date', '<=', $request->date('to')))
            ->latest('expense_date');

        $paginated = $expenses
            ->paginate($this->perPage($request))
            ->through(fn (Expense $expense): ExpenseResource => new ExpenseResource($expense));

        return ApiResponse::paginated($paginated, meta: [
            'expense_categories' => config('accounting.expense_categories'),
            'payment_methods' => config('accounting.payment_methods'),
        ]);
    }

    public function store(StoreExpenseRequest $request): JsonResponse
    {
        /** @var User|null $actor */
        $actor = $request->user();
        $expense = $this->accountingService->createExpense($request->validated(), $actor);

        return ApiResponse::created(new ExpenseResource($expense), 'Expense created.');
    }
}
