<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\BankAccountResource;
use App\Models\BankAccount;
use App\Support\ApiResponse;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class BankAccountController extends ApiController
{
    public function index(Request $request): JsonResponse
    {
        return ApiResponse::success(BankAccountResource::collection(
            BankAccount::query()
                ->when($request->filled('search'), function (Builder $query) use ($request): void {
                    $search = '%'.$request->string('search')->toString().'%';
                    $query->where(function (Builder $nested) use ($search): void {
                        $nested->where('bank_name', 'like', $search)
                            ->orWhere('account_name', 'like', $search)
                            ->orWhere('account_number', 'like', $search)
                            ->orWhere('uuid', 'like', $search);
                    });
                })
                ->orderBy('bank_name')
                ->orderBy('account_name')
                ->get(),
        ));
    }
}
