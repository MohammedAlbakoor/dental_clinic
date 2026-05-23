<?php

namespace App\Support;

use Illuminate\Http\JsonResponse;
use Illuminate\Pagination\CursorPaginator;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Pagination\Paginator;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\Response;

final class ApiResponse
{
    public static function success(
        mixed $data = null,
        string $message = 'OK',
        int $status = Response::HTTP_OK,
        array $meta = [],
    ): JsonResponse {
        return response()->json(self::envelope(
            success: true,
            message: $message,
            data: $data,
            errors: null,
            meta: $meta,
        ), $status);
    }

    public static function created(mixed $data = null, string $message = 'Created'): JsonResponse
    {
        return self::success($data, $message, Response::HTTP_CREATED);
    }

    public static function accepted(mixed $data = null, string $message = 'Accepted'): JsonResponse
    {
        return self::success($data, $message, Response::HTTP_ACCEPTED);
    }

    public static function noContent(string $message = 'No content'): JsonResponse
    {
        return self::success(null, $message, Response::HTTP_NO_CONTENT);
    }

    public static function error(
        string $message,
        int $status = Response::HTTP_BAD_REQUEST,
        mixed $errors = null,
        array $meta = [],
    ): JsonResponse {
        return response()->json(self::envelope(
            success: false,
            message: $message,
            data: null,
            errors: $errors,
            meta: $meta,
        ), $status);
    }

    public static function validation(mixed $errors, string $message = 'Validation failed'): JsonResponse
    {
        return self::error($message, Response::HTTP_UNPROCESSABLE_ENTITY, $errors);
    }

    public static function notImplemented(string $message = 'Endpoint skeleton only. Implementation pending.'): JsonResponse
    {
        return self::error($message, Response::HTTP_NOT_IMPLEMENTED);
    }

    public static function paginated(
        LengthAwarePaginator|Paginator|CursorPaginator $paginator,
        string $message = 'OK',
        array $meta = [],
    ): JsonResponse {
        return self::success(
            data: $paginator->items(),
            message: $message,
            meta: [...$meta, 'pagination' => self::paginationMeta($paginator)],
        );
    }

    private static function envelope(
        bool $success,
        string $message,
        mixed $data,
        mixed $errors,
        array $meta,
    ): array {
        return [
            'success' => $success,
            'message' => $message,
            'data' => $data,
            'errors' => $errors,
            'meta' => (object) $meta,
            'trace_id' => request()->headers->get('X-Request-Id') ?: (string) Str::uuid(),
            'server_time' => now()->toISOString(),
        ];
    }

    private static function paginationMeta(LengthAwarePaginator|Paginator|CursorPaginator $paginator): array
    {
        $meta = [
            'per_page' => $paginator->perPage(),
            'has_more_pages' => $paginator->hasMorePages(),
        ];

        if ($paginator instanceof LengthAwarePaginator) {
            return $meta + [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'from' => $paginator->firstItem(),
                'to' => $paginator->lastItem(),
                'total' => $paginator->total(),
            ];
        }

        if ($paginator instanceof CursorPaginator) {
            return $meta + [
                'next_cursor' => $paginator->nextCursor()?->encode(),
                'previous_cursor' => $paginator->previousCursor()?->encode(),
            ];
        }

        return $meta + [
            'current_page' => $paginator->currentPage(),
            'from' => $paginator->firstItem(),
            'to' => $paginator->lastItem(),
        ];
    }
}
