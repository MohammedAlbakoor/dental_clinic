<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('patient_tag_links', function (Blueprint $table): void {
            $table->foreignId('patient_id')->constrained()->cascadeOnDelete();
            $table->foreignId('tag_id')->constrained('patient_tags')->cascadeOnDelete();

            $table->primary(['patient_id', 'tag_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('patient_tag_links');
    }
};
