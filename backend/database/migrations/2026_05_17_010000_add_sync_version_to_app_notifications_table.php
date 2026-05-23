<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('app_notifications', function (Blueprint $table): void {
            if (! Schema::hasColumn('app_notifications', 'sync_version')) {
                $table->unsignedBigInteger('sync_version')->default(1)->after('push_payload');
                $table->index(['sync_version', 'updated_at'], 'app_notifications_sync_version_idx');
            }
        });
    }

    public function down(): void
    {
        Schema::table('app_notifications', function (Blueprint $table): void {
            if (Schema::hasColumn('app_notifications', 'sync_version')) {
                $table->dropIndex('app_notifications_sync_version_idx');
                $table->dropColumn('sync_version');
            }
        });
    }
};
