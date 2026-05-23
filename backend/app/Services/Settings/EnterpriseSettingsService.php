<?php

namespace App\Services\Settings;

use App\Models\EnterpriseSetting;
use App\Models\User;
use App\Services\AuditLogService;
use App\Support\Audit\AuditEvent;
use App\Support\Permissions\PermissionKey;
use Illuminate\Support\Collection;
use Illuminate\Validation\ValidationException;

final class EnterpriseSettingsService
{
    public const CATEGORIES = [
        'clinic',
        'billing',
        'branch',
        'theme',
        'printer',
        'notifications',
        'backup',
        'localization',
        'security',
        'user_preferences',
    ];

    public const SCOPES = ['clinic', 'branch', 'user'];

    public function __construct(private readonly AuditLogService $audit) {}

    /**
     * @return array<string, array<string, mixed>>
     */
    public function schema(User $user): array
    {
        return collect($this->definitions())
            ->mapWithKeys(fn (array $settings, string $category): array => [
                $category => [
                    'category' => $category,
                    'can_view' => $this->canViewCategory($user, $category),
                    'can_manage' => $this->canManageCategory($user, $category, scopeType: $this->categoryScope($category)),
                    'settings' => collect($settings)->map(fn (array $definition, string $key): array => [
                        'key' => $key,
                        'label' => $definition['label'],
                        'description' => $definition['description'] ?? null,
                        'value_type' => $definition['value_type'],
                        'scope_type' => $definition['scope_type'],
                        'default' => $definition['default'],
                        'options' => $definition['options'] ?? null,
                        'min' => $definition['min'] ?? null,
                        'max' => $definition['max'] ?? null,
                        'pattern' => $definition['pattern'] ?? null,
                        'is_sensitive' => (bool) ($definition['is_sensitive'] ?? false),
                        'is_overridable' => (bool) ($definition['is_overridable'] ?? true),
                    ])->values()->all(),
                ],
            ])
            ->all();
    }

    /**
     * @param  array<string, mixed>  $filters
     * @return Collection<int, EnterpriseSetting>
     */
    public function list(User $user, array $filters = []): Collection
    {
        $branchId = $this->branchId($filters['branch_id'] ?? null);
        $this->ensureDefaults($user, $branchId);

        $visibleCategories = collect(self::CATEGORIES)
            ->filter(fn (string $category): bool => $this->canViewCategory($user, $category))
            ->values()
            ->all();

        if ($visibleCategories === []) {
            return collect();
        }

        return EnterpriseSetting::query()
            ->with('user')
            ->whereIn('category', $visibleCategories)
            ->whereIn('scope_key', $this->scopeKeys($user, $branchId))
            ->when($filters['category'] ?? null, fn ($query, string $category) => $query->where('category', $category))
            ->when($filters['scope_type'] ?? null, fn ($query, string $scope) => $query->where('scope_type', $scope))
            ->orderBy('category')
            ->orderBy('key')
            ->get()
            ->filter(fn (EnterpriseSetting $setting): bool => $this->canViewCategory($user, $setting->category))
            ->values();
    }

    /**
     * @param  array<int, array<string, mixed>>  $settings
     * @return Collection<int, EnterpriseSetting>
     */
    public function update(User $user, array $settings): Collection
    {
        $updated = collect();

        foreach ($settings as $item) {
            $category = (string) ($item['category'] ?? '');
            $key = (string) ($item['key'] ?? '');
            $definition = $this->definition($category, $key);
            if (! $definition) {
                throw ValidationException::withMessages([
                    'settings' => ["Unknown setting {$category}.{$key}."],
                ]);
            }

            $scopeType = (string) ($item['scope_type'] ?? $definition['scope_type']);
            $branchId = $this->branchId($item['branch_id'] ?? null);
            $targetUser = $this->targetUser($user, $scopeType, $item['user_uuid'] ?? null);
            $scopeKey = $this->scopeKey($scopeType, $branchId, $targetUser->id);

            if (! $this->canManageCategory($user, $category, $scopeType, $targetUser)) {
                abort(403, 'You do not have access to manage this setting.');
            }

            $setting = EnterpriseSetting::query()
                ->where('category', $category)
                ->where('key', $key)
                ->where('scope_key', $scopeKey)
                ->first();
            $existingValue = $setting?->value;
            $coercedValue = $this->coerceValue($item['value'] ?? null, $definition['value_type']);
            $this->validateValue($coercedValue, $definition, $category, $key);

            $payload = [
                'category' => $category,
                'key' => $key,
                'scope_type' => $scopeType,
                'scope_key' => $scopeKey,
                'clinic_id' => $scopeType === 'clinic' ? ($item['clinic_id'] ?? null) : null,
                'branch_id' => $scopeType === 'branch' ? $branchId : null,
                'user_id' => $scopeType === 'user' ? $targetUser->id : null,
                'value' => $coercedValue,
                'value_type' => $definition['value_type'],
                'label' => $definition['label'],
                'description' => $definition['description'] ?? null,
                'is_sensitive' => (bool) ($definition['is_sensitive'] ?? false),
                'is_overridable' => (bool) ($definition['is_overridable'] ?? true),
                'sync_status' => 'synced',
                'sync_version' => $setting ? ((int) $setting->sync_version + 1) : 1,
                'updated_by' => $user->id,
            ];

            if (! $setting) {
                $payload['created_by'] = $user->id;
            }

            $setting = EnterpriseSetting::query()->updateOrCreate(
                [
                    'category' => $category,
                    'key' => $key,
                    'scope_key' => $scopeKey,
                ],
                $payload,
            );

            $this->audit->record(new AuditEvent(
                event: 'settings.updated',
                auditableType: EnterpriseSetting::class,
                auditableId: $setting->uuid,
                properties: [
                    'category' => $category,
                    'key' => $key,
                    'scope_type' => $scopeType,
                    'scope_key' => $scopeKey,
                    'old_value' => $definition['is_sensitive'] ?? false ? '[redacted]' : $existingValue,
                    'new_value' => $definition['is_sensitive'] ?? false ? '[redacted]' : $setting->value,
                ],
            ), $user);

            $updated->push($setting->fresh('user'));
        }

        return $updated;
    }

    /**
     * @return array<string, array<string, mixed>>
     */
    public function effective(User $user, array $filters = []): array
    {
        return $this->list($user, $filters)
            ->groupBy('category')
            ->map(fn (Collection $settings): array => $settings
                ->mapWithKeys(fn (EnterpriseSetting $setting): array => [
                    $setting->key => $setting->is_sensitive ? null : $setting->value,
                ])
                ->all())
            ->all();
    }

    public function value(string $category, string $key, mixed $default = null): mixed
    {
        $setting = EnterpriseSetting::query()
            ->where('category', $category)
            ->where('key', $key)
            ->where('scope_key', $this->scopeKey('clinic', 1, 0))
            ->first();

        if ($setting) {
            return $setting->value;
        }

        return $this->definition($category, $key)['default'] ?? $default;
    }

    /**
     * @return array<string, mixed>
     */
    public function diagnostics(User $user): array
    {
        abort_unless($user->hasPermission(PermissionKey::SETTINGS_MANAGE), 403);

        return [
            'total' => EnterpriseSetting::query()->count(),
            'by_category' => EnterpriseSetting::query()
                ->selectRaw('category, COUNT(*) as count')
                ->groupBy('category')
                ->pluck('count', 'category'),
            'by_scope' => EnterpriseSetting::query()
                ->selectRaw('scope_type, COUNT(*) as count')
                ->groupBy('scope_type')
                ->pluck('count', 'scope_type'),
            'sync_pending' => EnterpriseSetting::query()->where('sync_status', '!=', 'synced')->count(),
        ];
    }

    private function ensureDefaults(User $user, int $branchId): void
    {
        foreach ($this->definitions() as $category => $settings) {
            if (! $this->canViewCategory($user, $category)) {
                continue;
            }

            foreach ($settings as $key => $definition) {
                $scopeType = (string) $definition['scope_type'];
                $scopeKey = $this->scopeKey($scopeType, $branchId, $user->id);

                EnterpriseSetting::query()->firstOrCreate(
                    [
                        'category' => $category,
                        'key' => $key,
                        'scope_key' => $scopeKey,
                    ],
                    [
                        'scope_type' => $scopeType,
                        'clinic_id' => null,
                        'branch_id' => $scopeType === 'branch' ? $branchId : null,
                        'user_id' => $scopeType === 'user' ? $user->id : null,
                        'value' => $definition['default'],
                        'value_type' => $definition['value_type'],
                        'label' => $definition['label'],
                        'description' => $definition['description'] ?? null,
                        'is_sensitive' => (bool) ($definition['is_sensitive'] ?? false),
                        'is_overridable' => (bool) ($definition['is_overridable'] ?? true),
                        'sync_status' => 'synced',
                        'sync_version' => 1,
                    ],
                );
            }
        }
    }

    private function definition(string $category, string $key): ?array
    {
        return $this->definitions()[$category][$key] ?? null;
    }

    private function categoryScope(string $category): string
    {
        $settings = $this->definitions()[$category] ?? [];
        $first = reset($settings);

        return is_array($first) ? (string) $first['scope_type'] : 'clinic';
    }

    private function canViewCategory(User $user, string $category): bool
    {
        if (in_array($category, ['theme', 'user_preferences'], true)) {
            return true;
        }

        return $user->hasPermission(PermissionKey::SETTINGS_VIEW)
            || $user->hasPermission(PermissionKey::SETTINGS_MANAGE)
            || $user->hasPermission($this->managePermission($category));
    }

    private function canManageCategory(User $user, string $category, string $scopeType, ?User $targetUser = null): bool
    {
        if (
            in_array($category, ['theme', 'user_preferences'], true)
            && $scopeType === 'user'
            && ($targetUser?->id ?? $user->id) === $user->id
        ) {
            return true;
        }

        return $user->hasPermission(PermissionKey::SETTINGS_MANAGE)
            || $user->hasPermission($this->managePermission($category));
    }

    private function managePermission(string $category): string
    {
        return match ($category) {
            'clinic' => PermissionKey::SETTINGS_CLINIC_MANAGE,
            'billing' => PermissionKey::SETTINGS_CLINIC_MANAGE,
            'branch' => PermissionKey::SETTINGS_BRANCH_MANAGE,
            'theme' => PermissionKey::SETTINGS_THEME_MANAGE,
            'printer' => PermissionKey::SETTINGS_PRINTER_MANAGE,
            'notifications' => PermissionKey::SETTINGS_NOTIFICATIONS_MANAGE,
            'backup' => PermissionKey::SETTINGS_BACKUP_MANAGE,
            'localization' => PermissionKey::SETTINGS_LOCALIZATION_MANAGE,
            'security' => PermissionKey::SETTINGS_SECURITY_MANAGE,
            'user_preferences' => PermissionKey::SETTINGS_USER_PREFERENCES_MANAGE,
            default => PermissionKey::SETTINGS_MANAGE,
        };
    }

    private function targetUser(User $actor, string $scopeType, mixed $userUuid): User
    {
        if ($scopeType !== 'user' || empty($userUuid)) {
            return $actor;
        }

        if (! $actor->hasPermission(PermissionKey::SETTINGS_MANAGE)
            && ! $actor->hasPermission(PermissionKey::SETTINGS_USER_PREFERENCES_MANAGE)) {
            return $actor;
        }

        return User::query()->where('uuid', (string) $userUuid)->firstOrFail();
    }

    private function branchId(mixed $branchId): int
    {
        $value = (int) ($branchId ?: 1);

        return max(1, $value);
    }

    /**
     * @return array<int, string>
     */
    private function scopeKeys(User $user, int $branchId): array
    {
        return [
            $this->scopeKey('clinic', $branchId, $user->id),
            $this->scopeKey('branch', $branchId, $user->id),
            $this->scopeKey('user', $branchId, $user->id),
        ];
    }

    private function scopeKey(string $scopeType, int $branchId, int $userId): string
    {
        return match ($scopeType) {
            'branch' => 'branch:'.$branchId,
            'user' => 'user:'.$userId,
            default => 'clinic:default',
        };
    }

    private function coerceValue(mixed $value, string $valueType): mixed
    {
        return match ($valueType) {
            'boolean' => is_bool($value) ? $value : filter_var($value, FILTER_VALIDATE_BOOLEAN),
            'integer' => (int) $value,
            'number' => (float) $value,
            'string' => $value === null ? '' : (string) $value,
            default => $value,
        };
    }

    /**
     * @param  array<string, mixed>  $definition
     */
    private function validateValue(mixed $value, array $definition, string $category, string $key): void
    {
        $label = "{$category}.{$key}";

        if (($definition['options'] ?? null) !== null && ! in_array($value, $definition['options'], true)) {
            throw ValidationException::withMessages([
                'settings' => ["{$label} must be one of the configured options."],
            ]);
        }

        if (($definition['value_type'] ?? null) === 'integer' || ($definition['value_type'] ?? null) === 'number') {
            if (($definition['min'] ?? null) !== null && $value < $definition['min']) {
                throw ValidationException::withMessages([
                    'settings' => ["{$label} must be at least {$definition['min']}."],
                ]);
            }

            if (($definition['max'] ?? null) !== null && $value > $definition['max']) {
                throw ValidationException::withMessages([
                    'settings' => ["{$label} must be at most {$definition['max']}."],
                ]);
            }
        }

        if (($definition['timezone'] ?? false) === true && ! in_array($value, timezone_identifiers_list(), true)) {
            throw ValidationException::withMessages([
                'settings' => ["{$label} must be a valid PHP timezone identifier."],
            ]);
        }

        if (($definition['pattern'] ?? null) !== null && ! preg_match('/'.$definition['pattern'].'/', (string) $value)) {
            throw ValidationException::withMessages([
                'settings' => ["{$label} has an invalid format."],
            ]);
        }
    }

    /**
     * @return array<string, array<string, array<string, mixed>>>
     */
    private function definitions(): array
    {
        return [
            'clinic' => [
                'clinic_name' => $this->def('Clinic name', 'Public clinic display name.', 'string', 'Dental Clinic', 'clinic'),
                'legal_name' => $this->def('Legal name', 'Registered business name used on official documents.', 'string', 'Dental Clinic LLC', 'clinic'),
                'phone' => $this->def('Main phone', 'Primary patient-facing phone number.', 'string', '+966500000000', 'clinic', pattern: '^\+?[0-9\s\-()]{7,24}$'),
                'email' => $this->def('Main email', 'Primary clinic email address.', 'string', 'info@example.com', 'clinic', pattern: '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
                'address' => $this->def('Address', 'Clinic address shown on invoices and exports.', 'string', 'Riyadh', 'clinic'),
                'tax_number' => $this->def('Tax number', 'Tax registration number for invoices.', 'string', '', 'clinic'),
                'default_currency' => $this->def('Currency', 'Default accounting currency.', 'string', 'SAR', 'clinic', pattern: '^[A-Z]{3}$'),
            ],
            'billing' => [
                'default_currency' => $this->def('Default currency', 'Default currency for service prices and billing screens.', 'string', 'SAR', 'clinic', pattern: '^[A-Z]{3}$'),
                'allow_invoice_price_editing' => $this->def('Allow invoice price editing', 'Allow catalog service prices to be edited when creating invoices, subject to price override permission.', 'boolean', true, 'clinic'),
                'max_discount_percent_without_manager' => $this->def('Discount limit without manager', 'Maximum discount percent allowed without the finance discount permission. Use 0 to require permission for any discount.', 'number', 0, 'clinic', min: 0, max: 100),
                'price_rounding_method' => $this->def('Price rounding', 'How invoice money values are rounded to two decimal places.', 'string', 'standard', 'clinic', options: ['standard', 'up', 'down']),
                'show_dental_service_quantity' => $this->def('Show dental service quantity', 'Show quantity inputs for tooth-linked dental services. When disabled, dental treatment quantity is treated as 1.', 'boolean', false, 'clinic'),
            ],
            'branch' => [
                'branch_name' => $this->def('Branch name', 'Operational name for the selected branch.', 'string', 'Main Branch', 'branch'),
                'phone' => $this->def('Branch phone', 'Branch appointment and reception phone.', 'string', '+966500000000', 'branch', pattern: '^\+?[0-9\s\-()]{7,24}$'),
                'address' => $this->def('Branch address', 'Branch address used in operational reports.', 'string', 'Riyadh', 'branch'),
                'chair_count' => $this->def('Chair count', 'Number of active dental chairs.', 'integer', 1, 'branch', min: 1, max: 200),
                'invoice_prefix' => $this->def('Invoice prefix', 'Branch invoice numbering prefix.', 'string', 'INV', 'branch', pattern: '^[A-Z0-9-]{1,12}$'),
            ],
            'theme' => [
                'theme_mode' => $this->def('Theme mode', 'Preferred interface theme.', 'string', 'system', 'user', options: ['system', 'light', 'dark']),
                'accent_color' => $this->def('Accent color', 'Preferred app accent color.', 'string', '#0067B8', 'user', pattern: '^#[0-9A-Fa-f]{6}$'),
                'compact_mode' => $this->def('Compact mode', 'Use denser spacing in operational screens.', 'boolean', false, 'user'),
                'high_contrast' => $this->def('High contrast', 'Increase visual contrast for clinical workstations.', 'boolean', false, 'user'),
            ],
            'printer' => [
                'invoice_printer_name' => $this->def('Invoice printer', 'Default printer for invoices.', 'string', '', 'clinic'),
                'receipt_printer_name' => $this->def('Receipt printer', 'Default printer for receipts.', 'string', '', 'clinic'),
                'paper_size' => $this->def('Paper size', 'Default page size for generated documents.', 'string', 'A4', 'clinic', options: ['A4', 'A5', 'Letter', 'Receipt-80mm']),
                'copies' => $this->def('Copies', 'Default number of printed copies.', 'integer', 1, 'clinic', min: 1, max: 20),
                'silent_printing' => $this->def('Silent printing', 'Allow trusted workstations to print without dialog.', 'boolean', false, 'clinic'),
            ],
            'notifications' => [
                'appointment_reminder_minutes' => $this->def('Appointment reminder', 'Minutes before appointment reminders are generated.', 'integer', 60, 'clinic', min: 0, max: 10080),
                'inventory_alerts_enabled' => $this->def('Inventory alerts', 'Generate low stock and expiry alerts.', 'boolean', true, 'clinic'),
                'lab_alerts_enabled' => $this->def('Lab alerts', 'Generate due and overdue lab case alerts.', 'boolean', true, 'clinic'),
                'payment_alerts_enabled' => $this->def('Payment alerts', 'Generate due and overdue payment alerts.', 'boolean', true, 'clinic'),
            ],
            'backup' => [
                'backup_enabled' => $this->def('Backups enabled', 'Enable scheduled backup orchestration.', 'boolean', true, 'clinic'),
                'backup_frequency' => $this->def('Backup frequency', 'Preferred backup schedule.', 'string', 'daily', 'clinic', options: ['daily', 'weekly', 'monthly']),
                'retention_days' => $this->def('Retention days', 'Number of days to retain backups.', 'integer', 30, 'clinic', min: 1, max: 3650),
                'include_attachments' => $this->def('Include attachments', 'Include clinical files in backup jobs.', 'boolean', true, 'clinic'),
            ],
            'localization' => [
                'locale' => $this->def('Locale', 'Default clinic language and formatting locale.', 'string', 'en', 'clinic', options: ['en', 'ar']),
                'timezone' => $this->def('Timezone', 'Default clinic timezone.', 'string', config('app.timezone', 'UTC'), 'clinic', pattern: '^(UTC|[A-Za-z_]+/[A-Za-z_]+(/[A-Za-z_]+)?)$', timezone: true),
                'date_format' => $this->def('Date format', 'Default date display format.', 'string', 'yyyy-MM-dd', 'clinic'),
                'time_format' => $this->def('Time format', 'Default time display format.', 'string', 'HH:mm', 'clinic'),
                'first_day_of_week' => $this->def('First day of week', 'Calendar first day of week, 1 is Monday.', 'integer', 6, 'clinic', min: 1, max: 7),
            ],
            'security' => [
                'session_timeout_minutes' => $this->def('Session timeout', 'Idle minutes before workstation sessions expire.', 'integer', 120, 'clinic', min: 5, max: 1440),
                'require_two_factor' => $this->def('Require 2FA', 'Require two-factor authentication for privileged users.', 'boolean', false, 'clinic'),
                'password_min_length' => $this->def('Password length', 'Minimum password length.', 'integer', 10, 'clinic', min: 8, max: 128),
                'audit_retention_days' => $this->def('Audit retention', 'Days to retain audit events.', 'integer', 365, 'clinic', min: 30, max: 3650),
            ],
            'user_preferences' => [
                'landing_page' => $this->def('Landing page', 'Preferred first screen after login.', 'string', '/dashboard', 'user'),
                'calendar_view' => $this->def('Calendar view', 'Preferred appointment calendar view.', 'string', 'week', 'user', options: ['day', 'week', 'month']),
                'sidebar_collapsed' => $this->def('Collapsed sidebar', 'Keep navigation collapsed by default.', 'boolean', false, 'user'),
                'density' => $this->def('Density', 'Preferred information density.', 'string', 'comfortable', 'user', options: ['comfortable', 'compact', 'spacious']),
            ],
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function def(
        string $label,
        string $description,
        string $valueType,
        mixed $default,
        string $scopeType,
        bool $isSensitive = false,
        bool $isOverridable = true,
        ?array $options = null,
        int|float|null $min = null,
        int|float|null $max = null,
        ?string $pattern = null,
        bool $timezone = false,
    ): array {
        return [
            'label' => $label,
            'description' => $description,
            'value_type' => $valueType,
            'default' => $default,
            'scope_type' => $scopeType,
            'is_sensitive' => $isSensitive,
            'is_overridable' => $isOverridable,
            'options' => $options,
            'min' => $min,
            'max' => $max,
            'pattern' => $pattern,
            'timezone' => $timezone,
        ];
    }
}
