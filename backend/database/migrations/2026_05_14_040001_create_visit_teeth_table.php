<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('visit_teeth', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('visit_id')->constrained()->cascadeOnDelete();
            $table->string('tooth_number', 8)->index();
            $table->string('surface')->nullable()->index();
            $table->string('condition_before')->nullable();
            $table->string('condition_after')->nullable();
            $table->string('treatment_code')->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();

            $table->index(['visit_id', 'tooth_number']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('visit_teeth');
    }
};
