<?php

namespace App\Rules;

use Closure;
use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Http\UploadedFile;

final class SafeAttachmentFile implements ValidationRule
{
    private const MAX_FILENAME_LENGTH = 180;

    private const DANGEROUS_EXTENSIONS = [
        'bat',
        'cmd',
        'com',
        'exe',
        'htm',
        'html',
        'jar',
        'js',
        'msi',
        'phar',
        'php',
        'phtml',
        'ps1',
        'sh',
        'svg',
        'vb',
        'vbs',
        'wsf',
    ];

    private const MIME_TYPES_BY_EXTENSION = [
        'jpg' => ['image/jpeg'],
        'jpeg' => ['image/jpeg'],
        'png' => ['image/png'],
        'webp' => ['image/webp'],
        'pdf' => ['application/pdf'],
        'doc' => ['application/msword'],
        'docx' => [
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
            'application/zip',
        ],
        'xls' => ['application/vnd.ms-excel'],
        'xlsx' => [
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            'application/zip',
        ],
        'csv' => ['text/csv', 'text/plain'],
        'txt' => ['text/plain'],
    ];

    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (! $value instanceof UploadedFile) {
            $fail('The :attribute must be an uploaded file.');

            return;
        }

        $originalName = $value->getClientOriginalName();
        if (! self::hasSafeOriginalName($originalName)) {
            $fail('The :attribute filename is not allowed.');

            return;
        }

        $extension = strtolower(pathinfo($originalName, PATHINFO_EXTENSION));
        if (! isset(self::MIME_TYPES_BY_EXTENSION[$extension])) {
            $fail('The :attribute file extension is not allowed.');

            return;
        }

        $mimeType = strtolower((string) $value->getMimeType());
        if (! in_array($mimeType, self::MIME_TYPES_BY_EXTENSION[$extension], true)) {
            $fail('The :attribute file type is not allowed.');

            return;
        }

        if (($value->getSize() ?: 0) <= 0) {
            $fail('The :attribute must not be empty.');
        }
    }

    public static function cleanOriginalName(UploadedFile $file): string
    {
        return self::cleanDownloadName($file->getClientOriginalName());
    }

    public static function cleanDownloadName(?string $filename): string
    {
        $name = basename(str_replace('\\', '/', (string) $filename));
        $name = preg_replace('/[^\w.\- ()\[\]]+/', '_', $name) ?: 'attachment';
        $name = trim($name, " .\t\n\r\0\x0B");

        return $name !== '' ? mb_substr($name, 0, self::MAX_FILENAME_LENGTH) : 'attachment';
    }

    private static function hasSafeOriginalName(string $name): bool
    {
        if ($name === '' || strlen($name) > self::MAX_FILENAME_LENGTH) {
            return false;
        }

        if (basename(str_replace('\\', '/', $name)) !== $name) {
            return false;
        }

        if (preg_match('/[\x00-\x1F\x7F\/\\\\]/', $name) === 1) {
            return false;
        }

        if (str_starts_with($name, '.') || str_ends_with($name, '.')) {
            return false;
        }

        $segments = array_map('strtolower', explode('.', $name));
        if (count($segments) < 2 || in_array('', $segments, true)) {
            return false;
        }

        array_pop($segments);

        return ! (bool) array_intersect($segments, self::DANGEROUS_EXTENSIONS);
    }
}
