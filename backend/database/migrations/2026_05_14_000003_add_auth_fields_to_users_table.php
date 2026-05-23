<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table): void {
            $table->uuid('uuid')->nullable()->unique()->after('id');
            $table->string('phone')->nullable()->unique()->after('email');
            $table->string('avatar')->nullable()->after('password');
            $table->string('status')->default('active')->index()->after('avatar');
            $table->foreignId('role_id')->nullable()->after('status')->constrained()->nullOnDelete();
            $table->timestamp('last_login_at')->nullable()->after('role_id');
            $table->string('last_login_ip', 45)->nullable()->after('last_login_at');
            $table->softDeletes();
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table): void {
            $table->dropConstrainedForeignId('role_id');
            $table->dropColumn([
                'uuid',
                'phone',
                'avatar',
                'status',
                'last_login_at',
                'last_login_ip',
                'deleted_at',
            ]);
        });
    }
};
