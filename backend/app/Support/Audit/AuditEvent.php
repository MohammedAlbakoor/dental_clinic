<?php

namespace App\Support\Audit;

final readonly class AuditEvent
{
    public function __construct(
        public string $event,
        public ?string $auditableType = null,
        public ?string $auditableId = null,
        public array $properties = [],
    ) {}
}
