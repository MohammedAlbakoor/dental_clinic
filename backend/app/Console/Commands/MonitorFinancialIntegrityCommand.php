<?php

namespace App\Console\Commands;

use App\Services\Accounting\FinancialMonitoringService;
use Illuminate\Console\Command;

class MonitorFinancialIntegrityCommand extends Command
{
    protected $signature = 'finance:monitor {--json : Print the stored monitor result as JSON}';

    protected $description = 'Run operational financial integrity checks without modifying data.';

    public function handle(FinancialMonitoringService $monitoring): int
    {
        $result = $monitoring->run();
        $run = $result['run'];

        if ($this->option('json')) {
            $this->line(json_encode([
                'uuid' => $run->uuid,
                'status' => $run->status,
                'total_issues' => $run->total_issues,
                'checks' => $run->checks,
                'started_at' => $run->started_at?->toISOString(),
                'completed_at' => $run->completed_at?->toISOString(),
            ], JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));

            return self::SUCCESS;
        }

        $this->info('Financial monitor run: '.$run->uuid);
        $this->info('Status: '.$run->status);
        $this->table(
            ['Check', 'Severity', 'Count', 'Sample IDs', 'Notes'],
            array_map(fn (array $check): array => [
                $check['name'],
                $check['severity'],
                $check['count'],
                $check['sample_ids'] === [] ? '-' : implode(', ', $check['sample_ids']),
                $check['notes'],
            ], $run->checks),
        );

        if ($run->total_issues > 0) {
            $this->warn("Financial monitor found {$run->total_issues} issue(s). No data was modified.");
        } else {
            $this->info('Financial monitor found no issues.');
        }

        return self::SUCCESS;
    }
}
