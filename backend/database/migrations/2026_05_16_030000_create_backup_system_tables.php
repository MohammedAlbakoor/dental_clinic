<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('backup_runs', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->string('type')->index();
            $table->string('status')->default('queued')->index();
            $table->foreignId('source_backup_id')->nullable()->constrained('backup_runs')->nullOnDelete();
            $table->string('storage_disk')->default('local')->index();
            $table->string('storage_path')->nullable();
            $table->string('filename')->nullable();
            $table->string('format')->default('json');
            $table->string('checksum', 96)->nullable()->index();
            $table->unsignedBigInteger('size_bytes')->default(0);
            $table->boolean('include_attachments')->default(false);
            $table->boolean('cloud_enabled')->default(false)->index();
            $table->string('cloud_disk')->nullable();
            $table->string('cloud_path')->nullable();
            $table->string('validation_status')->nullable()->index();
            $table->json('validation_report')->nullable();
            $table->json('metadata')->nullable();
            $table->text('error_message')->nullable();
            $table->string('restore_mode')->nullable();
            $table->foreignId('requested_by')->nullable()->constrained('users')->nullOnDelete();
            $table->dateTime('started_at')->nullable()->index();
            $table->dateTime('completed_at')->nullable()->index();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['type', 'status', 'created_at']);
            $table->index(['storage_disk', 'storage_path']);
        });

        Schema::create('backup_schedules', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->string('name');
            $table->boolean('enabled')->default(true)->index();
            $table->string('frequency')->default('daily')->index();
            $table->string('time_of_day', 8)->default('02:00');
            $table->string('timezone', 64)->default('UTC');
            $table->string('target_disk')->default('local');
            $table->boolean('cloud_enabled')->default(false);
            $table->string('cloud_disk')->nullable();
            $table->boolean('include_attachments')->default(false);
            $table->unsignedInteger('retention_days')->default(30);
            $table->dateTime('next_run_at')->nullable()->index();
            $table->dateTime('last_run_at')->nullable();
            $table->foreignId('last_backup_id')->nullable()->constrained('backup_runs')->nullOnDelete();
            $table->json('metadata')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['enabled', 'next_run_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('backup_schedules');
        Schema::dropIfExists('backup_runs');
    }
};
