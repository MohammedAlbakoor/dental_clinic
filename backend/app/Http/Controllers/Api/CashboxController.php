<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\CashboxResource;
use App\Models\Cashbox;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class CashboxController extends ApiController
{
    public function index(Request $request): JsonResponse
    {
        return ApiResponse::success(CashboxResource::collection(
            Cashbox::query()
                ->with('branch')
                ->when($request->filled('branch_id'), fn (Builder $query) => $query->where('branch_id', $request->integer('branch_id')))
                ->when($request->filled('search'), function (Builder $query) use ($request): void {
                    $search = '%'.$request->string('search')->toString().'%';
                    $query->where(function (Builder $nested) use ($search): void {
                        $nested->where('name', 'like', $search)
                            ->orWhere('uuid', 'like', $search);
                    });
                })
                ->orderBy('name')
                ->get(),
        ));
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'branch_id' => ['nullable', 'integer', 'exists:branches,id'],
            'name' => ['required', 'string', 'max:255'],
            'opening_balance' => ['nullable', 'numeric', 'min:0'],
        ]);

        $openingBalance = (float) ($validated['opening_balance'] ?? 0);
        $cashbox = Cashbox::query()->create([
            'uuid' => (string) Str::uuid(),
            'branch_id' => $validated['branch_id'] ?? null,
            'name' => $validated['name'],
            'opening_balance' => $openingBalance,
            'current_balance' => $openingBalance,
            'status' => 'active',
        ]);

        return ApiResponse::created(new CashboxResource($cashbox), 'Cashbox created.');
    }
}
