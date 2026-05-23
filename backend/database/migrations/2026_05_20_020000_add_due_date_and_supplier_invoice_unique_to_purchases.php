<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('purchases', function (Blueprint $table): void {
            $table->dateTime('due_date')->nullable()->after('purchase_date')->index();
        });

        $duplicates = DB::table('purchases')
            ->select('supplier_id', 'supplier_invoice_number')
            ->whereNotNull('supplier_id')
            ->whereNotNull('supplier_invoice_number')
            ->groupBy('supplier_id', 'supplier_invoice_number')
            ->havingRaw('COUNT(*) > 1')
            ->get();

        foreach ($duplicates as $duplicate) {
            $ids = DB::table('purchases')
                ->where('supplier_id', $duplicate->supplier_id)
                ->where('supplier_invoice_number', $duplicate->supplier_invoice_number)
                ->orderBy('id')
                ->pluck('id')
                ->all();

            foreach (array_slice($ids, 1) as $id) {
                DB::table('purchases')
                    ->where('id', $id)
                    ->update([
                        'supplier_invoice_number' => $duplicate->supplier_invoice_number.'-DUP-'.$id,
                        'updated_at' => now(),
                    ]);
            }
        }

        Schema::table('purchases', function (Blueprint $table): void {
            $table->unique(['supplier_id', 'supplier_invoice_number'], 'purchases_supplier_invoice_unique');
        });
    }

    public function down(): void
    {
        Schema::table('purchases', function (Blueprint $table): void {
            $table->dropUnique('purchases_supplier_invoice_unique');
            $table->dropColumn('due_date');
        });
    }
};
