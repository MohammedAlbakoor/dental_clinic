<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('patients', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->unsignedBigInteger('clinic_id')->nullable()->index();
            $table->unsignedBigInteger('branch_id')->nullable()->index();
            $table->string('file_number')->unique();
            $table->string('full_name')->index();
            $table->string('phone')->index();
            $table->string('whatsapp')->nullable()->index();
            $table->string('email')->nullable()->index();
            $table->string('gender')->nullable()->index();
            $table->date('birth_date')->nullable();
            $table->unsignedSmallInteger('age_cached')->nullable();
            $table->text('address')->nullable();
            $table->string('city')->nullable()->index();
            $table->string('occupation')->nullable();
            $table->string('marital_status')->nullable();
            $table->string('referral_source')->nullable();
            $table->unsignedBigInteger('avatar_file_id')->nullable();
            $table->string('status')->default('active')->index();
            $table->text('notes')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('patients');
    }
};
