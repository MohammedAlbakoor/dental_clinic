<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class Role extends Model
{
    use HasFactory, HasUuids;

    public const SCOPE_UNRESTRICTED = 'unrestricted';

    public const SCOPE_SCOPED = 'scoped';

    public function uniqueIds(): array
    {
        return ['uuid'];
    }

    protected $fillable = [
        'name',
        'description',
        'is_system',
        'branch_scope_mode',
        'doctor_scope_mode',
    ];

    protected function casts(): array
    {
        return [
            'is_system' => 'boolean',
        ];
    }

    public function permissions(): BelongsToMany
    {
        return $this->belongsToMany(Permission::class, 'role_permission')
            ->withTimestamps();
    }

    public function hasPermission(string $permission): bool
    {
        return $this->permissions
            ->contains(fn (Permission $model): bool => $model->key === $permission);
    }
}
