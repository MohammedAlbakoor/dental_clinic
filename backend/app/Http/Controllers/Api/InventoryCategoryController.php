<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\InventoryCategoryResource;
use App\Models\InventoryCategory;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class InventoryCategoryController extends ApiController
{
    public function index(): JsonResponse
    {
        return ApiResponse::success(
            InventoryCategoryResource::collection(InventoryCategory::query()->orderBy('name')->get()),
        );
    }
}
