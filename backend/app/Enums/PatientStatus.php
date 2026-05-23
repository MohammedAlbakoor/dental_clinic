<?php

namespace App\Enums;

enum PatientStatus: string
{
    case Active = 'active';
    case Inactive = 'inactive';
    case Blocked = 'blocked';
    case Vip = 'vip';

    public static function values(): array
    {
        return array_column(self::cases(), 'value');
    }
}
