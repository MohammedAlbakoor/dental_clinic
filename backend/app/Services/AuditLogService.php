<?php

namespace App\Services;

use App\Models\AuditLog;
use App\Support\Audit\AuditEvent;
use Illuminate\Contracts\Auth\Authenticatable;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Throwable;

final class AuditLogService
{
    public function record(
        AuditEvent $event,
        ?Authenticatable $actor = null,
        ?Request $request = null,
    ): void {
        $request ??= request();

        $payload = [
            'event' => $event->event,
            'auditable_type' => $event->auditableType,
            'auditable_id' => $event->auditableId,
            'actor_id' => $actor?->getAuthIdentifier(),
            'ip' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'properties' => $event->properties,
        ];

        try {
            AuditLog::query()->create($payload);
        } catch (Throwable $exception) {
            report($exception);
        }

        Log::channel(config('audit.channel', 'stack'))->info('audit.event', $payload);
    }
}
