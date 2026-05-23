<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\PermissionResource;
use App\Models\Permission;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class PermissionController extends ApiController
{
    public function index(): JsonResponse
    {
        $permissions = Permission::query()
            ->orderBy('group')
            ->orderBy('key')
            ->get();

        return ApiResponse::success(PermissionResource::collection($permissions));
    }
}
