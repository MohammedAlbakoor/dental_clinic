<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('payments', function (Blueprint $table): void {
            $table->foreignId('refunded_payment_id')
                ->nullable()
                ->after('invoice_id')
                ->constrained('payments')
                ->nullOnDelete();
            $table->boolean('is_refund')->default(false)->after('amount')->index();
        });
    }

    public function down(): void
    {
        Schema::table('payments', function (Blueprint $table): void {
            $table->dropConstrainedForeignId('refunded_payment_id');
            $table->dropColumn('is_refund');
        });
    }
};
