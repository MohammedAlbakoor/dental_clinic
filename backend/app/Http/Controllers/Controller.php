<?php

namespace App\Http\Controllers;

use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Pagination\CursorPaginator;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Pagination\Paginator;
use Symfony\Component\HttpFoundation\Response;

abstract class Controller
{
    protected function ok(mixed $data = null, string $message = 'OK', array $meta = []): JsonResponse
    {
        return ApiResponse::success($data, $message, Response::HTTP_OK, $meta);
    }

    protected function created(mixed $data = null, string $message = 'Created'): JsonResponse
    {
        return ApiResponse::created($data, $message);
    }

    protected function accepted(mixed $data = null, string $message = 'Accepted'): JsonResponse
    {
        return ApiResponse::accepted($data, $message);
    }

    protected function paginated(
        LengthAwarePaginator|Paginator|CursorPaginator $paginator,
        string $message = 'OK',
    ): JsonResponse {
        return ApiResponse::paginated($paginator, $message);
    }

    protected function notImplemented(string $message = 'Endpoint skeleton only. Implementation pending.'): JsonResponse
    {
        return ApiResponse::notImplemented($message);
    }
}
