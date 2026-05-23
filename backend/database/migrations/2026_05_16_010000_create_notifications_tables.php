<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('app_notifications', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('user_id')->nullable()->constrained('users')->cascadeOnDelete();
            $table->foreignId('actor_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('type')->index();
            $table->string('category')->index();
            $table->string('priority')->default('normal')->index();
            $table->string('status')->default('delivered')->index();
            $table->string('channel')->default('in_app')->index();
            $table->string('title');
            $table->text('body')->nullable();
            $table->json('data')->nullable();
            $table->string('action_url')->nullable();
            $table->string('source_type')->nullable()->index();
            $table->string('source_id')->nullable()->index();
            $table->dateTime('scheduled_for')->nullable()->index();
            $table->dateTime('delivered_at')->nullable()->index();
            $table->dateTime('read_at')->nullable()->index();
            $table->dateTime('dismissed_at')->nullable()->index();
            $table->dateTime('expires_at')->nullable()->index();
            $table->boolean('push_ready')->default(false)->index();
            $table->json('push_payload')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['user_id', 'status', 'created_at']);
            $table->index(['user_id', 'read_at', 'created_at']);
            $table->unique(['user_id', 'type', 'source_type', 'source_id'], 'notifications_user_source_uq');
        });

        Schema::create('notification_preferences', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->string('category');
            $table->boolean('in_app_enabled')->default(true);
            $table->boolean('push_enabled')->default(false);
            $table->boolean('email_enabled')->default(false);
            $table->unsignedSmallInteger('reminder_minutes')->default(60);
            $table->string('quiet_hours_start', 8)->nullable();
            $table->string('quiet_hours_end', 8)->nullable();
            $table->json('metadata')->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'category']);
        });

        Schema::create('notification_delivery_logs', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('notification_id')->constrained('app_notifications')->cascadeOnDelete();
            $table->string('channel')->index();
            $table->string('status')->index();
            $table->string('provider')->nullable();
            $table->string('provider_message_id')->nullable();
            $table->text('error')->nullable();
            $table->dateTime('attempted_at')->index();
            $table->timestamps();
        });

        Schema::create('notification_devices', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->string('device_id')->index();
            $table->string('platform')->default('unknown');
            $table->string('provider')->default('fcm');
            $table->text('push_token')->nullable();
            $table->boolean('enabled')->default(true)->index();
            $table->dateTime('last_seen_at')->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'device_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('notification_devices');
        Schema::dropIfExists('notification_delivery_logs');
        Schema::dropIfExists('notification_preferences');
        Schema::dropIfExists('app_notifications');
    }
};
