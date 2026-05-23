<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\FinancialMonitorRunResource;
use App\Models\FinancialMonitorRun;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class FinancialMonitorController extends ApiController
{
    public function latest(): JsonResponse
    {
        $run = FinancialMonitorRun::query()->latest('completed_at')->latest('id')->first();

        return ApiResponse::success(
            $run ? new FinancialMonitorRunResource($run) : null,
            $run ? 'Latest financial monitor result loaded.' : 'No financial monitor run has been recorded yet.',
        );
    }
}
