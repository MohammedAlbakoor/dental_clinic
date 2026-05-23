<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('consent_templates', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->string('code')->unique();
            $table->string('title');
            $table->text('description')->nullable();
            $table->longText('body');
            $table->string('version')->default('1.0');
            $table->boolean('is_active')->default(true)->index();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('patient_consents', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('patient_id')->constrained('patients')->cascadeOnDelete();
            $table->foreignId('consent_template_id')->nullable()->constrained('consent_templates')->nullOnDelete();
            $table->string('template_code')->nullable();
            $table->string('template_version')->nullable();
            $table->string('title');
            $table->longText('body');
            $table->string('status')->default('draft')->index();
            $table->dateTime('signed_at')->nullable()->index();
            $table->dateTime('revoked_at')->nullable()->index();
            $table->string('signature_method')->nullable();
            $table->string('signer_name')->nullable();
            $table->json('signature_payload')->nullable();
            $table->text('notes')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('signed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('revoked_by')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();

            $table->index(['patient_id', 'status', 'created_at']);
            $table->index(['patient_id', 'consent_template_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('patient_consents');
        Schema::dropIfExists('consent_templates');
    }
};
