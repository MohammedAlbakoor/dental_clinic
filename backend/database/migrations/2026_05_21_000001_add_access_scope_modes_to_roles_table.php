<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('roles', function (Blueprint $table): void {
            $table->string('branch_scope_mode', 20)->default('unrestricted')->after('is_system')->index();
            $table->string('doctor_scope_mode', 20)->default('unrestricted')->after('branch_scope_mode')->index();
        });
    }

    public function down(): void
    {
        Schema::table('roles', function (Blueprint $table): void {
            $table->dropColumn(['branch_scope_mode', 'doctor_scope_mode']);
        });
    }
};
