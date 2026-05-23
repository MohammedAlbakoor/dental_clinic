<?php

namespace App\Http\Controllers\Api;

use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;
use Throwable;

final class FoundationController extends ApiController
{
    public function health(): JsonResponse
    {
        $checks = [
            'database' => $this->databaseCheck(),
            'storage' => $this->storageCheck(),
            'cache' => $this->cacheCheck(),
            'queue' => $this->queueCheck(),
        ];
        $healthy = collect($checks)->every(fn (array $check): bool => ($check['status'] ?? null) === 'ok');

        return ApiResponse::success([
            'service' => 'dental-clinic-api',
            'status' => $healthy ? 'ok' : 'degraded',
            'version' => config('app.version'),
            'environment' => config('app.env'),
            'debug' => (bool) config('app.debug'),
            'checks' => $checks,
        ], $healthy ? 'API foundation is ready.' : 'API foundation is degraded.', $healthy ? 200 : 503);
    }

    /**
     * @return array<string, mixed>
     */
    private function databaseCheck(): array
    {
        try {
            DB::select('select 1');

            return [
                'status' => 'ok',
                'connection' => DB::connection()->getDriverName(),
            ];
        } catch (Throwable $exception) {
            return [
                'status' => 'failed',
                'error' => $this->healthError($exception),
            ];
        }
    }

    /**
     * @return array<string, mixed>
     */
    private function storageCheck(): array
    {
        $disk = config('filesystems.default');
        $path = 'health/'.str()->uuid().'.txt';

        try {
            Storage::disk($disk)->put($path, 'ok');
            $readable = Storage::disk($disk)->exists($path);
            Storage::disk($disk)->delete($path);

            return [
                'status' => $readable ? 'ok' : 'failed',
                'disk' => $disk,
            ];
        } catch (Throwable $exception) {
            return [
                'status' => 'failed',
                'disk' => $disk,
                'error' => $this->healthError($exception),
            ];
        }
    }

    /**
     * @return array<string, mixed>
     */
    private function cacheCheck(): array
    {
        $store = config('cache.default');
        $key = 'health:'.str()->uuid();

        try {
            Cache::put($key, 'ok', 10);
            $value = Cache::get($key);
            Cache::forget($key);

            return [
                'status' => $value === 'ok' ? 'ok' : 'failed',
                'store' => $store,
            ];
        } catch (Throwable $exception) {
            return [
                'status' => 'failed',
                'store' => $store,
                'error' => $this->healthError($exception),
            ];
        }
    }

    /**
     * @return array<string, mixed>
     */
    private function queueCheck(): array
    {
        try {
            return [
                'status' => 'ok',
                'connection' => Queue::getDefaultDriver(),
                'failed_driver' => config('queue.failed.driver'),
            ];
        } catch (Throwable $exception) {
            return [
                'status' => 'failed',
                'error' => $this->healthError($exception),
            ];
        }
    }

    private function healthError(Throwable $exception): string
    {
        return config('app.debug') ? $exception->getMessage() : 'unavailable';
    }
}
