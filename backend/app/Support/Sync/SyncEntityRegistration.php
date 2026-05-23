<?php

namespace App\Support\Sync;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Resources\Json\JsonResource;

final class SyncEntityRegistration
{
    /**
     * @param  class-string<Model>  $modelClass
     * @param  class-string<JsonResource>|null  $resourceClass
     * @param  array<int, string>  $fillable
     * @param  array<string, array{model: class-string<Model>, column: string}>  $uuidRelations
     * @param  array<int, string>  $eagerLoad
     */
    public function __construct(
        public readonly string $entityTable,
        public readonly string $modelClass,
        public readonly ?string $resourceClass,
        public readonly array $fillable,
        public readonly array $uuidRelations = [],
        public readonly array $eagerLoad = [],
        public readonly bool $versioned = true,
        public readonly bool $pullEnabled = true,
        public readonly bool $pushEnabled = true,
    ) {}
}
