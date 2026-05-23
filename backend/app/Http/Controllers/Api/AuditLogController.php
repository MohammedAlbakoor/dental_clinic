<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\AuditLogResource;
use App\Models\AuditLog;
use App\Models\Invoice;
use App\Models\Payment;
use App\Models\Purchase;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AuditLogController extends ApiController
{
    public function invoice(Request $request, Invoice $invoice): JsonResponse
    {
        $includeRelated = $request->boolean('include_related', true);
        $auditablePairs = [[Invoice::class, (string) $invoice->id]];

        if ($includeRelated) {
            foreach ($invoice->payments()->withTrashed()->pluck('id') as $paymentId) {
                $auditablePairs[] = [Payment::class, (string) $paymentId];
            }
        }

        return $this->logs($auditablePairs);
    }

    public function supplier(Request $request, Supplier $supplier): JsonResponse
    {
        $includeRelated = $request->boolean('include_related', true);
        $auditablePairs = [[Supplier::class, (string) $supplier->id]];

        if ($includeRelated) {
            foreach ($supplier->purchases()->withTrashed()->pluck('id') as $purchaseId) {
                $auditablePairs[] = [Purchase::class, (string) $purchaseId];
            }
            foreach ($supplier->payments()->withTrashed()->pluck('id') as $paymentId) {
                $auditablePairs[] = [SupplierPayment::class, (string) $paymentId];
            }
        }

        return $this->logs($auditablePairs);
    }

    /**
     * @param  array<int, array{0: class-string, 1: string}>  $auditablePairs
     */
    private function logs(array $auditablePairs): JsonResponse
    {
        $query = AuditLog::query()->with('actor');
        $query->where(function ($outer) use ($auditablePairs): void {
            foreach ($auditablePairs as [$type, $id]) {
                $outer->orWhere(fn ($inner) => $inner
                    ->where('auditable_type', $type)
                    ->where('auditable_id', $id));
            }
        });

        return ApiResponse::success(
            AuditLogResource::collection($query->latest()->get()),
            'Audit trail loaded.',
        );
    }
}
