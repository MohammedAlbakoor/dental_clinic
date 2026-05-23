<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Collection;

class TreatmentPlanResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $items = $this->whenLoaded('items');
        $invoicedTotal = 0.0;
        $paidTotal = 0.0;

        if ($items instanceof Collection) {
            foreach ($items as $item) {
                foreach ($item->invoiceItems ?? [] as $invoiceItem) {
                    $invoicedTotal += (float) $invoiceItem->total;
                    $paidTotal += (float) ($invoiceItem->invoice?->paid_amount ?? 0);
                }
            }
        }

        return [
            'id' => $this->id,
            'uuid' => $this->uuid,
            'patient_id' => $this->patient_id,
            'patient_uuid' => $this->patient?->uuid,
            'patient_name' => $this->patient?->full_name,
            'doctor_id' => $this->doctor_id,
            'doctor_uuid' => $this->doctor?->uuid,
            'branch_id' => $this->branch_id,
            'plan_number' => $this->plan_number,
            'title' => $this->title,
            'diagnosis' => $this->diagnosis,
            'summary' => $this->summary,
            'priority' => $this->priority,
            'status' => $this->status,
            'approval_status' => $this->approval_status,
            'estimated_total' => (float) $this->estimated_total,
            'progress_percent' => (int) $this->progress_percent,
            'financial_summary' => [
                'estimated_total' => (float) $this->estimated_total,
                'invoiced_total' => round($invoicedTotal, 2),
                'paid_total' => round($paidTotal, 2),
                'remaining_estimate' => round(max(0, (float) $this->estimated_total - $invoicedTotal), 2),
            ],
            'submitted_at' => $this->submitted_at?->toISOString(),
            'approved_at' => $this->approved_at?->toISOString(),
            'rejected_at' => $this->rejected_at?->toISOString(),
            'patient_approved_at' => $this->patient_approved_at?->toISOString(),
            'completed_at' => $this->completed_at?->toISOString(),
            'approval_note' => $this->approval_note,
            'notes' => $this->notes,
            'sync_version' => $this->sync_version,
            'stages' => TreatmentPlanStageResource::collection($this->whenLoaded('stages')),
            'items' => TreatmentPlanItemResource::collection($this->whenLoaded('items')),
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
