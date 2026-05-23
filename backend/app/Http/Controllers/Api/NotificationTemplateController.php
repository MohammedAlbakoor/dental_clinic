<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\NotificationTemplateResource;
use App\Models\NotificationTemplate;
use App\Services\Notifications\NotificationService;
use App\Support\ApiResponse;
use App\Support\Permissions\PermissionKey;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class NotificationTemplateController extends ApiController
{
    public function index(Request $request): JsonResponse
    {
        abort_unless($request->user()?->hasPermission(PermissionKey::NOTIFICATIONS_VIEW), 403);

        $data = $request->validate([
            'search' => ['nullable', 'string', 'max:120'],
            'category' => ['nullable', Rule::in(NotificationService::CATEGORIES)],
            'enabled' => ['nullable', 'boolean'],
        ]);

        $templates = NotificationTemplate::query()
            ->when(($data['search'] ?? null), function (Builder $query, string $search): void {
                $like = '%'.$search.'%';
                $query->where(function (Builder $nested) use ($like): void {
                    $nested->where('key', 'like', $like)
                        ->orWhere('title', 'like', $like)
                        ->orWhere('type', 'like', $like)
                        ->orWhere('uuid', 'like', $like);
                });
            })
            ->when(($data['category'] ?? null), fn (Builder $query, string $category) => $query->where('category', $category))
            ->when(array_key_exists('enabled', $data), fn (Builder $query) => $query->where('enabled', (bool) $data['enabled']))
            ->orderBy('sort_order')
            ->orderBy('key')
            ->get();

        return ApiResponse::success(NotificationTemplateResource::collection($templates));
    }

    public function store(Request $request): JsonResponse
    {
        abort_unless($request->user()?->hasPermission(PermissionKey::NOTIFICATIONS_MANAGE), 403);

        $template = NotificationTemplate::query()->create($this->validated($request));

        return ApiResponse::created(new NotificationTemplateResource($template->refresh()), 'Notification template created.');
    }

    public function update(Request $request, NotificationTemplate $notificationTemplate): JsonResponse
    {
        abort_unless($request->user()?->hasPermission(PermissionKey::NOTIFICATIONS_MANAGE), 403);

        if ($request->filled('sync_version') && (int) $request->input('sync_version') !== (int) $notificationTemplate->sync_version) {
            return ApiResponse::error(
                message: 'Notification template has changed on the server.',
                status: 409,
                errors: [
                    'type' => 'sync_conflict',
                    'server_item' => (new NotificationTemplateResource($notificationTemplate))->resolve($request),
                ],
            );
        }

        $notificationTemplate->fill([
            ...$this->validated($request, updating: true),
            'sync_version' => $notificationTemplate->sync_version + 1,
        ])->save();

        return ApiResponse::success(
            new NotificationTemplateResource($notificationTemplate->refresh()),
            'Notification template updated.',
        );
    }

    public function destroy(Request $request, NotificationTemplate $notificationTemplate): JsonResponse
    {
        abort_unless($request->user()?->hasPermission(PermissionKey::NOTIFICATIONS_MANAGE), 403);

        $notificationTemplate->delete();

        return ApiResponse::success(message: 'Notification template deleted.');
    }

    private function validated(Request $request, bool $updating = false): array
    {
        $template = $request->route('notificationTemplate');

        return $request->validate([
            'key' => [
                $updating ? 'sometimes' : 'required',
                'string',
                'max:120',
                Rule::unique('notification_templates', 'key')->ignore($template?->id),
            ],
            'category' => [$updating ? 'sometimes' : 'required', Rule::in(NotificationService::CATEGORIES)],
            'type' => [$updating ? 'sometimes' : 'required', 'string', 'max:120'],
            'priority' => ['nullable', Rule::in(['low', 'normal', 'high', 'urgent'])],
            'channel' => ['nullable', Rule::in(['in_app', 'email', 'whatsapp', 'sms', 'push'])],
            'title' => [$updating ? 'sometimes' : 'required', 'string', 'max:255'],
            'body' => ['nullable', 'string', 'max:5000'],
            'action_url' => ['nullable', 'string', 'max:500'],
            'data' => ['nullable', 'array'],
            'enabled' => ['nullable', 'boolean'],
            'sort_order' => ['nullable', 'integer', 'min:0', 'max:65535'],
            'sync_version' => ['nullable', 'integer', 'min:1'],
        ]);
    }
}
