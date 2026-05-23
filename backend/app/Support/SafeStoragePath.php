<?php

namespace App\Support;

final class SafeStoragePath
{
    /**
     * @param  array<int, string>  $allowedPrefixes
     */
    public static function isPrivateArtifactPath(?string $disk, ?string $path, array $allowedPrefixes): bool
    {
        if (! self::isPrivateDisk($disk) || ! self::isRelativePath($path)) {
            return false;
        }

        $normalized = self::normalize((string) $path);

        foreach ($allowedPrefixes as $prefix) {
            $prefix = trim(self::normalize($prefix), '/').'/';
            if (str_starts_with($normalized, $prefix)) {
                return true;
            }
        }

        return false;
    }

    public static function normalize(string $path): string
    {
        return ltrim(str_replace('\\', '/', $path), '/');
    }

    private static function isPrivateDisk(?string $disk): bool
    {
        if (! is_string($disk) || trim($disk) === '' || $disk === 'public') {
            return false;
        }

        return array_key_exists($disk, config('filesystems.disks', []));
    }

    private static function isRelativePath(?string $path): bool
    {
        if (! is_string($path) || trim($path) === '' || str_contains($path, "\0")) {
            return false;
        }

        $normalized = self::normalize($path);
        if ($normalized === '' ||
            str_starts_with($path, '/') ||
            str_starts_with($path, '\\') ||
            preg_match('/^[A-Za-z]:[\/\\\\]/', $path) === 1 ||
            str_contains($normalized, '//')) {
            return false;
        }

        foreach (explode('/', $normalized) as $segment) {
            if ($segment === '' || $segment === '.' || $segment === '..') {
                return false;
            }
        }

        return true;
    }
}
