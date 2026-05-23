<?php

namespace App\Services\Support;

use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

final class DocumentNumberService
{
    public function next(string $prefix, ?Carbon $date = null, int $padding = 5, string $periodFormat = 'Ymd'): string
    {
        $date ??= now();
        $period = $date->format($periodFormat);
        $key = strtolower($prefix).':'.$period;

        $next = DB::transaction(function () use ($key, $prefix, $period): int {
            $now = now();
            DB::table('document_sequences')->insertOrIgnore([
                'sequence_key' => $key,
                'prefix' => $prefix,
                'period' => $period,
                'current_value' => 0,
                'created_at' => $now,
                'updated_at' => $now,
            ]);

            $row = DB::table('document_sequences')
                ->where('sequence_key', $key)
                ->lockForUpdate()
                ->first();

            $next = ((int) $row->current_value) + 1;

            DB::table('document_sequences')
                ->where('sequence_key', $key)
                ->update([
                    'current_value' => $next,
                    'updated_at' => $now,
                ]);

            return $next;
        }, 5);

        return $prefix.'-'.$period.'-'.str_pad((string) $next, $padding, '0', STR_PAD_LEFT);
    }
}
