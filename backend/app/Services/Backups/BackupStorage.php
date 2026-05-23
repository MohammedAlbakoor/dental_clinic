<?php

namespace App\Services\Backups;

interface BackupStorage
{
    public function put(string $disk, string $path, string $contents): void;

    public function get(string $disk, string $path): string;

    public function exists(string $disk, string $path): bool;

    public function delete(string $disk, string $path): void;

    public function size(string $disk, string $path): int;
}
