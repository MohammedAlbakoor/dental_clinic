<?php

namespace App\Console\Commands;

use App\Support\Dental\LegacyTreatmentCode;
use Illuminate\Console\Command;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

class MigrateLegacyTreatmentCodesCommand extends Command
{
    protected $signature = 'services:migrate-legacy-treatment-codes
        {--apply : Persist updates. Without this option the command only reports what would change.}';

    protected $description = 'Link legacy treatment_code records to matching service catalog items without deleting legacy codes.';

    public function handle(): int
    {
        $apply = (bool) $this->option('apply');
        $services = $this->serviceLookup();

        if ($services->isEmpty()) {
            $this->warn('No service catalog records were found. Legacy treatment codes were left unchanged.');

            return self::SUCCESS;
        }

        $summary = [
            'visit_teeth' => $this->migrateTreatmentCodeTable('visit_teeth', $services, $apply),
            'treatment_plan_items' => $this->migrateTreatmentCodeTable('treatment_plan_items', $services, $apply),
            'invoice_items' => $this->migrateInvoiceItems($services, $apply),
        ];

        $this->info($apply ? 'APPLIED' : 'DRY_RUN_NO_CHANGES');
        foreach ($summary as $table => $result) {
            $this->line(sprintf(
                '%s: scanned=%d matched=%d updated=%d unmatched=%d',
                $table,
                $result['scanned'],
                $result['matched'],
                $result['updated'],
                count($result['unmatched'])
            ));

            foreach ($result['unmatched'] as $code => $count) {
                $this->line("  unmatched {$code}: {$count}");
            }
        }

        return self::SUCCESS;
    }

    private function serviceLookup(): Collection
    {
        if (! Schema::hasTable('services')) {
            return collect();
        }

        $lookup = collect();

        DB::table('services')
            ->select(['id', 'code', 'name', 'default_unit_price'])
            ->whereNull('deleted_at')
            ->orderBy('id')
            ->get()
            ->each(function (object $service) use ($lookup): void {
                foreach ([$service->code, $service->name] as $candidate) {
                    $key = LegacyTreatmentCode::normalize($candidate);
                    if ($key !== '' && ! $lookup->has($key)) {
                        $lookup->put($key, $service);
                    }
                }
            });

        return $lookup;
    }

    private function migrateTreatmentCodeTable(string $table, Collection $services, bool $apply): array
    {
        $result = ['scanned' => 0, 'matched' => 0, 'updated' => 0, 'unmatched' => []];
        if (! Schema::hasTable($table) || ! Schema::hasColumn($table, 'service_id') || ! Schema::hasColumn($table, 'treatment_code')) {
            return $result;
        }

        DB::table($table)
            ->select(['id', 'treatment_code', 'service_id'])
            ->whereNull('service_id')
            ->whereNotNull('treatment_code')
            ->orderBy('id')
            ->chunkById(200, function (Collection $rows) use ($table, $services, $apply, &$result): void {
                foreach ($rows as $row) {
                    $result['scanned']++;
                    $key = LegacyTreatmentCode::normalize($row->treatment_code);
                    $service = $services->get($key);

                    if (! $service) {
                        $result['unmatched'][$row->treatment_code] = ($result['unmatched'][$row->treatment_code] ?? 0) + 1;
                        continue;
                    }

                    $result['matched']++;
                    if (! $apply) {
                        continue;
                    }

                    $payload = [
                        'service_id' => $service->id,
                        'updated_at' => now(),
                    ];

                    if ($table === 'visit_teeth' && Schema::hasColumn($table, 'proposed_unit_price')) {
                        $payload['proposed_unit_price'] = DB::raw('COALESCE(NULLIF(proposed_unit_price, 0), '.((float) $service->default_unit_price).')');
                    }

                    if ($table === 'treatment_plan_items') {
                        if (Schema::hasColumn($table, 'unit_price')) {
                            $payload['unit_price'] = DB::raw('COALESCE(NULLIF(unit_price, 0), '.((float) $service->default_unit_price).')');
                        }
                        if (Schema::hasColumn($table, 'estimated_total')) {
                            $payload['estimated_total'] = DB::raw('COALESCE(NULLIF(estimated_total, 0), quantity * '.((float) $service->default_unit_price).')');
                        }
                    }

                    DB::table($table)->where('id', $row->id)->update($payload);
                    $result['updated']++;
                }
            });

        ksort($result['unmatched']);

        return $result;
    }

    private function migrateInvoiceItems(Collection $services, bool $apply): array
    {
        $result = ['scanned' => 0, 'matched' => 0, 'updated' => 0, 'unmatched' => []];
        if (! Schema::hasTable('invoice_items') || ! Schema::hasColumn('invoice_items', 'service_id')) {
            return $result;
        }

        DB::table('invoice_items')
            ->select(['id', 'description', 'service_id'])
            ->whereNull('service_id')
            ->whereNotNull('description')
            ->orderBy('id')
            ->chunkById(200, function (Collection $rows) use ($services, $apply, &$result): void {
                foreach ($rows as $row) {
                    $result['scanned']++;
                    $key = LegacyTreatmentCode::normalize($row->description);
                    $service = $services->get($key);

                    if (! $service) {
                        $result['unmatched'][$row->description] = ($result['unmatched'][$row->description] ?? 0) + 1;
                        continue;
                    }

                    $result['matched']++;
                    if (! $apply) {
                        continue;
                    }

                    $payload = [
                        'service_id' => $service->id,
                        'updated_at' => now(),
                    ];
                    if (Schema::hasColumn('invoice_items', 'catalog_unit_price')) {
                        $payload['catalog_unit_price'] = $service->default_unit_price;
                    }

                    DB::table('invoice_items')->where('id', $row->id)->update($payload);
                    $result['updated']++;
                }
            });

        ksort($result['unmatched']);

        return $result;
    }
}
