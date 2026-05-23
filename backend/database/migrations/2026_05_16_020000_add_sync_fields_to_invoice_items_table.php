<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('invoice_items', function (Blueprint $table): void {
            $table->uuid('uuid')->nullable()->after('id');
            $table->unsignedBigInteger('sync_version')->default(1)->after('total');
        });

        DB::table('invoice_items')
            ->whereNull('uuid')
            ->orderBy('id')
            ->cursor()
            ->each(function (object $item): void {
                DB::table('invoice_items')
                    ->where('id', $item->id)
                    ->update(['uuid' => (string) Str::uuid()]);
            });

        Schema::table('invoice_items', function (Blueprint $table): void {
            $table->unique('uuid');
        });
    }

    public function down(): void
    {
        Schema::table('invoice_items', function (Blueprint $table): void {
            $table->dropUnique(['uuid']);
            $table->dropColumn(['uuid', 'sync_version']);
        });
    }
};
