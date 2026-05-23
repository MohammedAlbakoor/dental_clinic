<?php

namespace App\Support;

use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Throwable;

final class ApiExceptionRenderer
{
    public static function shouldRenderJson(Request $request): bool
    {
        return $request->is('api/*') || $request->expectsJson();
    }

    public static function render(Throwable $exception, Request $request): ?JsonResponse
    {
        if (! self::shouldRenderJson($request)) {
            return null;
        }

        if ($exception instanceof ValidationException) {
            return ApiResponse::validation($exception->errors(), $exception->getMessage());
        }

        if ($exception instanceof AuthenticationException) {
            return ApiResponse::error('Unauthenticated.', Response::HTTP_UNAUTHORIZED);
        }

        if ($exception instanceof AuthorizationException) {
            return ApiResponse::error('Forbidden.', Response::HTTP_FORBIDDEN);
        }

        if ($exception instanceof ModelNotFoundException || $exception instanceof NotFoundHttpException) {
            return ApiResponse::error('Resource not found.', Response::HTTP_NOT_FOUND);
        }

        if ($exception instanceof HttpExceptionInterface) {
            $message = $exception->getMessage()
                ?: (Response::$statusTexts[$exception->getStatusCode()] ?? 'HTTP error.');

            return ApiResponse::error(
                message: $message,
                status: $exception->getStatusCode(),
            );
        }

        report($exception);

        return ApiResponse::error('Unexpected server error.', Response::HTTP_INTERNAL_SERVER_ERROR);
    }
}
