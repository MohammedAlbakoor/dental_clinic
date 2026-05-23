<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('services', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->string('code')->unique();
            $table->string('name')->index();
            $table->string('category')->nullable()->index();
            $table->text('description')->nullable();
            $table->decimal('default_unit_price', 12, 2)->default(0);
            $table->unsignedSmallInteger('default_duration_minutes')->nullable();
            $table->boolean('taxable')->default(false);
            $table->boolean('is_active')->default(true)->index();
            $table->unsignedSmallInteger('sort_order')->default(0);
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('notification_templates', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->string('key')->unique();
            $table->string('category')->index();
            $table->string('type')->index();
            $table->string('priority')->default('normal')->index();
            $table->string('channel')->default('in_app')->index();
            $table->string('title');
            $table->text('body')->nullable();
            $table->string('action_url')->nullable();
            $table->json('data')->nullable();
            $table->boolean('enabled')->default(true)->index();
            $table->unsignedSmallInteger('sort_order')->default(0);
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('notification_templates');
        Schema::dropIfExists('services');
    }
};
