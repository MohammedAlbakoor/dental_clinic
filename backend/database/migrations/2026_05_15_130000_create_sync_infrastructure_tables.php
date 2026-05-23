<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('sync_client_checkpoints', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('device_id', 96)->index();
            $table->string('scope')->default('default');
            $table->string('checkpoint', 64);
            $table->timestamps();

            $table->unique(['user_id', 'device_id', 'scope']);
        });

        Schema::create('sync_operation_logs', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('device_id', 96)->nullable()->index();
            $table->uuid('operation_uuid')->nullable()->index();
            $table->string('entity_table')->nullable()->index();
            $table->uuid('entity_uuid')->nullable()->index();
            $table->string('operation')->nullable();
            $table->string('status')->index();
            $table->unsignedBigInteger('server_version')->nullable();
            $table->text('error')->nullable();
            $table->json('payload')->nullable();
            $table->timestamps();

            $table->index(['entity_table', 'entity_uuid']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sync_operation_logs');
        Schema::dropIfExists('sync_client_checkpoints');
    }
};
