<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('enterprise_settings', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->string('category', 80)->index();
            $table->string('key', 120)->index();
            $table->string('scope_type', 40)->index();
            $table->string('scope_key', 120)->index();
            $table->unsignedBigInteger('clinic_id')->nullable()->index();
            $table->unsignedBigInteger('branch_id')->nullable()->index();
            $table->foreignId('user_id')->nullable()->constrained('users')->cascadeOnDelete();
            $table->json('value')->nullable();
            $table->string('value_type', 40)->default('json');
            $table->string('label');
            $table->text('description')->nullable();
            $table->boolean('is_sensitive')->default(false)->index();
            $table->boolean('is_overridable')->default(true);
            $table->string('sync_status', 40)->default('synced')->index();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->dateTime('last_synced_at')->nullable();
            $table->string('device_id', 96)->nullable()->index();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();

            $table->unique(['category', 'key', 'scope_key'], 'enterprise_settings_scope_uq');
            $table->index(['category', 'scope_type', 'scope_key']);
            $table->index(['scope_type', 'branch_id']);
            $table->index(['scope_type', 'user_id']);
            $table->index(['updated_at', 'deleted_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('enterprise_settings');
    }
};
