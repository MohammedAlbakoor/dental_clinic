<?php

namespace App\Jobs;

use App\Services\Reports\ReportExportService;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class GenerateReportExportJob implements ShouldQueue
{
    use Queueable;

    public int $tries = 2;

    public function __construct(public readonly string $exportUuid) {}

    public function handle(ReportExportService $exports): void
    {
        $exports->generate($this->exportUuid);
    }
}
