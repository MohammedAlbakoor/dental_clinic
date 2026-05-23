<?php

namespace App\Services\Backups;

use Illuminate\Support\Facades\Storage;
use RuntimeException;

final class LaravelBackupStorage implements BackupStorage
{
    public function put(string $disk, string $path, string $contents): void
    {
        if (! Storage::disk($disk)->put($path, $contents)) {
            throw new RuntimeException("Unable to write backup to disk [{$disk}].");
        }
    }

    public function get(string $disk, string $path): string
    {
        $contents = Storage::disk($disk)->get($path);
        if (! is_string($contents)) {
            throw new RuntimeException("Unable to read backup from disk [{$disk}].");
        }

        return $contents;
    }

    public function exists(string $disk, string $path): bool
    {
        return Storage::disk($disk)->exists($path);
    }

    public function delete(string $disk, string $path): void
    {
        Storage::disk($disk)->delete($path);
    }

    public function size(string $disk, string $path): int
    {
        return (int) Storage::disk($disk)->size($path);
    }
}
