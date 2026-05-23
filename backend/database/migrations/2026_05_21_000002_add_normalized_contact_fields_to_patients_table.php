<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('patients', function (Blueprint $table): void {
            $table->string('phone_normalized', 32)->nullable()->after('phone')->index();
            $table->string('whatsapp_normalized', 32)->nullable()->after('whatsapp')->index();
            $table->string('email_normalized')->nullable()->after('email')->index();
        });

        DB::table('patients')
            ->select(['id', 'phone', 'whatsapp', 'email'])
            ->orderBy('id')
            ->chunkById(500, function ($patients): void {
                foreach ($patients as $patient) {
                    DB::table('patients')
                        ->where('id', $patient->id)
                        ->update([
                            'phone_normalized' => self::normalizePhone($patient->phone),
                            'whatsapp_normalized' => self::normalizePhone($patient->whatsapp),
                            'email_normalized' => self::normalizeEmail($patient->email),
                        ]);
                }
            });
    }

    public function down(): void
    {
        Schema::table('patients', function (Blueprint $table): void {
            $table->dropIndex(['phone_normalized']);
            $table->dropIndex(['whatsapp_normalized']);
            $table->dropIndex(['email_normalized']);
            $table->dropColumn(['phone_normalized', 'whatsapp_normalized', 'email_normalized']);
        });
    }

    private static function normalizePhone(?string $value): ?string
    {
        if ($value === null) {
            return null;
        }

        $digits = preg_replace('/\D+/', '', strtr($value, [
            '٠' => '0',
            '١' => '1',
            '٢' => '2',
            '٣' => '3',
            '٤' => '4',
            '٥' => '5',
            '٦' => '6',
            '٧' => '7',
            '٨' => '8',
            '٩' => '9',
            '۰' => '0',
            '۱' => '1',
            '۲' => '2',
            '۳' => '3',
            '۴' => '4',
            '۵' => '5',
            '۶' => '6',
            '۷' => '7',
            '۸' => '8',
            '۹' => '9',
        ]));

        if ($digits === null || $digits === '') {
            return null;
        }

        if (str_starts_with($digits, '00')) {
            $digits = substr($digits, 2);
        }

        return $digits === '' ? null : $digits;
    }

    private static function normalizeEmail(?string $value): ?string
    {
        $email = $value === null ? null : mb_strtolower(trim($value));

        return $email === '' ? null : $email;
    }
};
