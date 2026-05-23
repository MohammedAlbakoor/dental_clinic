<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\NotificationPreferenceResource;
use App\Http\Resources\NotificationResource;
use App\Models\ClinicNotification;
use App\Models\NotificationDevice;
use App\Models\NotificationTemplate;
use App\Models\User;
use App\Services\Notifications\NotificationService;
use App\Support\ApiResponse;
use App\Support\Permissions\PermissionKey;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

final class NotificationController extends ApiController
{
    public function __construct(private readonly NotificationService $notifications) {}

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $this->notifications->generateOperationalAlerts($user);

        $data = $request->validate([
            'status' => ['nullable', Rule::in(['all', 'unread', 'read', 'scheduled', 'dismissed'])],
            'category' => ['nullable', Rule::in(NotificationService::CATEGORIES)],
            'limit' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $query = ClinicNotification::query()
            ->with('actor')
            ->where('user_id', $user->id)
            ->when(($data['category'] ?? null), fn ($query, string $category) => $query->where('category', $category))
            ->when(($data['status'] ?? 'all') === 'unread', fn ($query) => $query->whereNull('read_at')->where('status', 'delivered'))
            ->when(($data['status'] ?? null) === 'read', fn ($query) => $query->whereNotNull('read_at'))
            ->when(($data['status'] ?? null) === 'scheduled', fn ($query) => $query->where('status', 'scheduled'))
            ->when(($data['status'] ?? null) === 'dismissed', fn ($query) => $query->where('status', 'dismissed'))
            ->where(function ($query): void {
                $query->whereNull('expires_at')->orWhere('expires_at', '>', now());
            })
            ->latest();

        return ApiResponse::success(
            NotificationResource::collection($query->limit((int) ($data['limit'] ?? 50))->get()),
            'Notifications loaded.',
            meta: ['stats' => $this->notifications->stats($user)],
        );
    }

    public function stats(Request $request): JsonResponse
    {
        return ApiResponse::success($this->notifications->stats($request->user()));
    }

    public function store(Request $request): JsonResponse
    {
        abort_unless($request->user()?->hasPermission(PermissionKey::NOTIFICATIONS_MANAGE), 403);

        $data = $request->validate([
            'user_uuid' => ['nullable', 'uuid', 'exists:users,uuid'],
            'template_key' => ['nullable', 'string', 'exists:notification_templates,key'],
            'type' => ['required_without:template_key', 'string', 'max:120'],
            'category' => ['required_without:template_key', Rule::in(NotificationService::CATEGORIES)],
            'priority' => ['nullable', Rule::in(['low', 'normal', 'high', 'urgent'])],
            'channel' => ['nullable', Rule::in(['in_app', 'email', 'whatsapp', 'sms', 'push'])],
            'title' => ['required_without:template_key', 'string', 'max:255'],
            'body' => ['nullable', 'string', 'max:5000'],
            'data' => ['nullable', 'array'],
            'action_url' => ['nullable', 'string', 'max:500'],
            'source_type' => ['nullable', 'string', 'max:120'],
            'source_id' => ['nullable', 'string', 'max:120'],
            'scheduled_for' => ['nullable', 'date'],
            'expires_at' => ['nullable', 'date'],
            'push_ready' => ['nullable', 'boolean'],
            'push_payload' => ['nullable', 'array'],
        ]);

        $recipient = isset($data['user_uuid'])
            ? User::query()->where('uuid', $data['user_uuid'])->firstOrFail()
            : $request->user();
        $payload = $this->notificationPayload($data);
        $notification = $this->notifications->createForUser($recipient, [
            ...$payload,
            'actor_id' => $request->user()?->id,
        ]);

        return ApiResponse::created(new NotificationResource($notification), 'Notification scheduled.');
    }

    public function markRead(Request $request, ClinicNotification $notification): JsonResponse
    {
        $this->authorizeOwned($request, $notification);

        return ApiResponse::success(
            new NotificationResource($this->notifications->markRead($notification)),
            'Notification marked read.',
        );
    }

    public function dismiss(Request $request, ClinicNotification $notification): JsonResponse
    {
        $this->authorizeOwned($request, $notification);

        return ApiResponse::success(
            new NotificationResource($this->notifications->dismiss($notification)),
            'Notification dismissed.',
        );
    }

    public function markAllRead(Request $request): JsonResponse
    {
        return ApiResponse::success([
            'updated' => $this->notifications->markAllRead($request->user()),
        ], 'Notifications marked read.');
    }

    public function preferences(Request $request): JsonResponse
    {
        return ApiResponse::success(
            NotificationPreferenceResource::collection(
                $this->notifications->ensureDefaultPreferences($request->user()),
            ),
            'Notification preferences loaded.',
        );
    }

    public function updatePreferences(Request $request): JsonResponse
    {
        $data = $request->validate([
            'preferences' => ['required', 'array'],
            'preferences.*.category' => ['required', Rule::in(NotificationService::CATEGORIES)],
            'preferences.*.in_app_enabled' => ['required', 'boolean'],
            'preferences.*.push_enabled' => ['required', 'boolean'],
            'preferences.*.email_enabled' => ['required', 'boolean'],
            'preferences.*.reminder_minutes' => ['required', 'integer', 'min:0', 'max:10080'],
            'preferences.*.quiet_hours_start' => ['nullable', 'date_format:H:i'],
            'preferences.*.quiet_hours_end' => ['nullable', 'date_format:H:i'],
            'preferences.*.metadata' => ['nullable', 'array'],
        ]);

        return ApiResponse::success(
            NotificationPreferenceResource::collection(
                $this->notifications->updatePreferences($request->user(), $data['preferences']),
            ),
            'Notification preferences saved.',
        );
    }

    public function processDue(Request $request): JsonResponse
    {
        abort_unless($request->user()?->hasPermission(PermissionKey::NOTIFICATIONS_MANAGE), 403);

        return ApiResponse::success([
            'delivered' => $this->notifications->dispatchDueScheduled(),
            'appointment_reminders' => $this->notifications->processAppointmentReminders(),
        ], 'Due notifications processed.');
    }

    public function registerDevice(Request $request): JsonResponse
    {
        $data = $request->validate([
            'device_id' => ['required', 'string', 'max:120'],
            'platform' => ['required', 'string', 'max:40'],
            'provider' => ['nullable', 'string', 'max:40'],
            'push_token' => ['nullable', 'string', 'max:5000'],
            'enabled' => ['nullable', 'boolean'],
        ]);

        $device = NotificationDevice::query()->updateOrCreate(
            ['user_id' => $request->user()->id, 'device_id' => $data['device_id']],
            [
                'platform' => $data['platform'],
                'provider' => $data['provider'] ?? 'fcm',
                'push_token' => $data['push_token'] ?? null,
                'enabled' => (bool) ($data['enabled'] ?? true),
                'last_seen_at' => now(),
            ],
        );

        return ApiResponse::success([
            'uuid' => $device->uuid,
            'device_id' => $device->device_id,
            'platform' => $device->platform,
            'provider' => $device->provider,
            'enabled' => (bool) $device->enabled,
            'last_seen_at' => $device->last_seen_at?->toISOString(),
        ], 'Notification device registered.');
    }

    private function authorizeOwned(Request $request, ClinicNotification $notification): void
    {
        abort_if($notification->user_id !== $request->user()?->id, 403);
    }

    private function notificationPayload(array $data): array
    {
        $template = null;
        if (isset($data['template_key'])) {
            $template = NotificationTemplate::query()
                ->where('key', $data['template_key'])
                ->firstOrFail();
            if (! $template->enabled) {
                throw ValidationException::withMessages([
                    'template_key' => ['Notification template is disabled.'],
                ]);
            }
        }

        $variables = [
            ...($template?->data ?? []),
            ...($data['data'] ?? []),
        ];

        $payload = [
            'type' => $data['type'] ?? $template?->type,
            'category' => $data['category'] ?? $template?->category,
            'priority' => $data['priority'] ?? $template?->priority ?? 'normal',
            'channel' => $data['channel'] ?? $template?->channel ?? 'in_app',
            'title' => $this->renderTemplateText($data['title'] ?? $template?->title ?? '', $variables),
            'body' => $this->renderTemplateText($data['body'] ?? $template?->body, $variables),
            'data' => $variables,
            'action_url' => $data['action_url'] ?? $template?->action_url,
            'source_type' => $data['source_type'] ?? null,
            'source_id' => $data['source_id'] ?? null,
            'scheduled_for' => $data['scheduled_for'] ?? null,
            'expires_at' => $data['expires_at'] ?? null,
            'push_ready' => $data['push_ready'] ?? false,
            'push_payload' => $data['push_payload'] ?? null,
        ];

        return array_filter($payload, fn ($value): bool => $value !== null);
    }

    private function renderTemplateText(?string $text, array $variables): ?string
    {
        if ($text === null) {
            return null;
        }

        foreach ($variables as $key => $value) {
            if (is_scalar($value) || $value === null) {
                $text = str_replace('{{ '.$key.' }}', (string) $value, $text);
                $text = str_replace('{{'.$key.'}}', (string) $value, $text);
            }
        }

        return $text;
    }
}
