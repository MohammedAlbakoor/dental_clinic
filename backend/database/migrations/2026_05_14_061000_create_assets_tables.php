<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('asset_categories', function (Blueprint $table): void {
            $table->id();
            $table->string('code')->unique();
            $table->string('name');
            $table->timestamps();
        });

        Schema::create('assets', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->unsignedBigInteger('branch_id')->nullable()->index();
            $table->foreignId('category_id')->nullable()->constrained('asset_categories')->nullOnDelete();
            $table->string('name')->index();
            $table->string('serial_number')->nullable()->index();
            $table->dateTime('purchase_date')->nullable()->index();
            $table->decimal('purchase_price', 12, 2)->default(0);
            $table->foreignId('supplier_id')->nullable()->constrained('suppliers')->nullOnDelete();
            $table->dateTime('warranty_until')->nullable()->index();
            $table->string('location')->nullable()->index();
            $table->string('status')->default('active')->index();
            $table->text('notes')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->unsignedBigInteger('sync_version')->default(1);
            $table->timestamps();
            $table->softDeletes();
        });

        Schema::create('asset_maintenance', function (Blueprint $table): void {
            $table->id();
            $table->uuid('uuid')->unique();
            $table->foreignId('asset_id')->constrained('assets')->cascadeOnDelete();
            $table->dateTime('scheduled_date')->index();
            $table->dateTime('completed_date')->nullable()->index();
            $table->decimal('cost', 12, 2)->default(0);
            $table->string('status')->default('scheduled')->index();
            $table->text('notes')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
        });

        Schema::create('asset_depreciation', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('asset_id')->constrained('assets')->cascadeOnDelete();
            $table->unsignedInteger('year');
            $table->decimal('amount', 12, 2)->default(0);
            $table->decimal('book_value', 12, 2)->default(0);
            $table->timestamps();
            $table->unique(['asset_id', 'year']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('asset_depreciation');
        Schema::dropIfExists('asset_maintenance');
        Schema::dropIfExists('assets');
        Schema::dropIfExists('asset_categories');
    }
};
