<?php

namespace App\Http\Resources;

use App\Models\InvoiceItem;
use App\Support\Permissions\PermissionKey;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ClinicalLabCaseResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $canViewFinancials = $this->canViewFinancials($request);
        $patientSaleAmount = $this->patient_sale_amount ?? $this->patientSaleAmount();
        $actualLabCost = (float) $this->actual_lab_cost;

        $data = [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'patient_id' => $this->patient_id,
            'patient_uuid' => $this->patient?->uuid,
            'patient_name' => $this->patient?->full_name,
            'doctor_id' => $this->doctor_id,
            'doctor_name' => $this->doctor?->name,
            'tooth_number' => $this->tooth_number,
            'tooth_numbers' => $this->tooth_numbers ?? [],
            'dentition_type' => $this->dentition_type,
            'surface' => $this->surface,
            'dental_chart_item_id' => $this->dental_chart_item_id,
            'dental_chart_item_uuid' => $this->dentalChartItem?->uuid,
            'visit_id' => $this->visit_id,
            'visit_uuid' => $this->visit?->uuid,
            'treatment_plan_id' => $this->treatment_plan_id,
            'treatment_plan_uuid' => $this->treatmentPlan?->uuid,
            'treatment_plan_item_id' => $this->treatment_plan_item_id,
            'treatment_plan_item_uuid' => $this->treatmentPlanItem?->uuid,
            'service_id' => $this->service_id,
            'service_uuid' => $this->service?->uuid,
            'service_name' => $this->service?->name,
            'service_code' => $this->service?->code,
            'lab_supplier_id' => $this->lab_supplier_id,
            'lab_supplier_uuid' => $this->labSupplier?->uuid,
            'lab_supplier_name' => $this->labSupplier?->name,
            'lab_name' => $this->lab_name,
            'work_type' => $this->work_type,
            'shade' => $this->shade,
            'measurements' => $this->measurements,
            'sent_at' => $this->sent_at?->toISOString(),
            'due_at' => $this->due_at?->toISOString(),
            'delivered_at' => $this->delivered_at?->toISOString(),
            'received_at' => $this->received_at?->toISOString(),
            'fitted_at' => $this->fitted_at?->toISOString(),
            'status' => $this->status,
            'doctor_notes' => $this->doctor_notes,
            'lab_notes' => $this->lab_notes,
            'notes' => $this->notes,
            'sync_version' => $this->sync_version,
            'created_by' => $this->created_by,
            'updated_by' => $this->updated_by,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];

        if ($canViewFinancials) {
            $data += [
                'lab_purchase_id' => $this->lab_purchase_id,
                'lab_purchase_uuid' => $this->labPurchase?->uuid,
                'lab_purchase_number' => $this->labPurchase?->purchase_number,
                'lab_supplier_invoice_number' => $this->lab_supplier_invoice_number,
                'expected_lab_cost' => (float) $this->expected_lab_cost,
                'actual_lab_cost' => (float) $this->actual_lab_cost,
                'lab_paid_amount' => (float) ($this->labPurchase?->paid_amount ?? 0),
                'lab_remaining_amount' => (float) ($this->labPurchase?->remaining_amount ?? 0),
                'lab_payment_status' => $this->labPurchase?->status ?? ($this->lab_purchase_id ? 'unknown' : 'not_invoiced'),
                'patient_sale_amount' => round((float) $patientSaleAmount, 2),
                'lab_profit_margin' => round((float) $patientSaleAmount - $actualLabCost, 2),
                'cost' => (float) $this->cost,
            ];
        }

        return $data;
    }

    private function canViewFinancials(Request $request): bool
    {
        $user = $request->user();

        return (bool) ($user?->hasPermission(PermissionKey::FINANCE_PROFIT_VIEW)
            || $user?->hasPermission(PermissionKey::FINANCE_REPORTS_VIEW)
            || $user?->hasPermission(PermissionKey::SUPPLIERS_LEDGER_VIEW));
    }

    private function patientSaleAmount(): float
    {
        return (float) InvoiceItem::query()
            ->where(function ($query): void {
                $query->where('clinical_lab_case_id', $this->id)
                    ->orWhere(function ($fallback): void {
                        $fallback->when($this->visit_id, fn ($nested) => $nested->where('visit_id', $this->visit_id), fn ($nested) => $nested->whereRaw('1 = 0'))
                            ->when($this->service_id, fn ($nested) => $nested->where('service_id', $this->service_id))
                            ->when($this->tooth_number, fn ($nested) => $nested->where('tooth_number', $this->tooth_number));
                    });
            })
            ->whereHas('invoice', fn ($query) => $query->whereNotIn('status', ['cancelled', 'voided', 'refunded']))
            ->sum('total');
    }
}
