<?php

namespace App\Services\TreatmentPlans;

use App\Models\TreatmentPlan;
use App\Services\Documents\SimplePdfService;

final class TreatmentPlanPdfService
{
    public function __construct(private readonly SimplePdfService $pdf) {}

    public function generate(TreatmentPlan $plan): string
    {
        $plan->loadMissing(['patient', 'stages', 'items']);
        $lines = [
            'Treatment Plan '.$plan->plan_number,
            'Patient: '.$plan->patient?->full_name,
            'Title: '.$plan->title,
            'Status: '.$plan->status.' / '.$plan->approval_status,
            'Progress: '.$plan->progress_percent.'%',
            'Estimated total: '.number_format((float) $plan->estimated_total, 2),
            'Diagnosis: '.($plan->diagnosis ?: '-'),
            'Summary: '.($plan->summary ?: '-'),
            '',
            'Items',
        ];

        foreach ($plan->items as $item) {
            $lines[] = sprintf(
                '- %s %s %s %s',
                $item->tooth_number ? 'Tooth '.$item->tooth_number.':' : '',
                $item->description,
                '['.$item->status.']',
                number_format((float) $item->estimated_total, 2),
            );
        }

        return $this->pdf->renderLines($lines);
    }
}
