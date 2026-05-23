<?php

namespace App\Support\Dental;

final class LegacyTreatmentCode
{
    private const LABELS = [
        'filling' => 'Filling',
        'root_canal' => 'Root canal',
        'temporary_filling' => 'Temporary filling',
        'crown' => 'Crown',
        'veneer' => 'Veneer',
        'bridge' => 'Bridge',
        'implant' => 'Implant',
        'extraction' => 'Extraction',
        'tartar_cleaning' => 'Tartar cleaning',
        'whitening' => 'Whitening',
        'orthodontic' => 'Orthodontic',
        'follow_up' => 'Follow up',
    ];

    public static function label(?string $code): ?string
    {
        $normalized = self::normalize($code);
        if ($normalized === '') {
            return null;
        }

        return self::LABELS[$normalized] ?? self::title($normalized);
    }

    public static function normalize(?string $value): string
    {
        $value = trim((string) $value);
        if ($value === '') {
            return '';
        }

        $value = preg_replace('/([a-z])([A-Z])/', '$1_$2', $value) ?? $value;
        $value = preg_replace('/[^A-Za-z0-9]+/', '_', $value) ?? $value;

        return trim(mb_strtolower($value), '_');
    }

    private static function title(string $value): string
    {
        return str($value)->replace('_', ' ')->title()->toString();
    }
}
