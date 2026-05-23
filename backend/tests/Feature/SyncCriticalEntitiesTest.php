<?php

namespace Tests\Feature;

use App\Models\DentalChartItem;
use App\Models\InventoryItem;
use App\Models\Patient;
use App\Models\User;
use App\Models\Visit;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SyncCriticalEntitiesTest extends TestCase
{
    use RefreshDatabase;

    public function test_sync_push_create_update_delete_for_visits_dental_chart_items_and_inventory_items(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = $this->patient('SYNC-CRIT-001');

        $this->postJson('/api/sync/push', [
            'device_id' => 'critical-sync-device',
            'operations' => [
                $this->operation('00000000-0000-4000-8000-00000000c001', 'visits', '00000000-0000-4000-8000-00000000c002', 'create', [
                    'patient_uuid' => $patient->uuid,
                    'doctor_id' => 7,
                    'branch_id' => 1,
                    'visit_date' => '2026-05-18T09:00:00Z',
                    'chief_complaint' => 'Offline sensitivity',
                    'status' => 'draft',
                    'sync_version' => 1,
                ]),
                $this->operation('00000000-0000-4000-8000-00000000c003', 'dental_chart_items', '00000000-0000-4000-8000-00000000c004', 'create', [
                    'patient_uuid' => $patient->uuid,
                    'tooth_number' => '16',
                    'dentition_type' => 'permanent',
                    'surface' => 'occlusal',
                    'condition_code' => 'caries',
                    'status' => 'active',
                    'severity' => 'medium',
                    'color' => '#f97316',
                    'sync_version' => 1,
                ]),
                $this->operation('00000000-0000-4000-8000-00000000c005', 'inventory_items', '00000000-0000-4000-8000-00000000c006', 'create', [
                    'name' => 'Offline composite kit',
                    'sku' => 'OFF-COMP-001',
                    'unit' => 'box',
                    'quantity_on_hand' => 3,
                    'minimum_quantity' => 1,
                    'purchase_price' => 25,
                    'selling_price' => 40,
                    'branch_id' => 1,
                    'status' => 'active',
                    'sync_version' => 1,
                ]),
            ],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.1.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.2.status', 'acknowledged');

        $visit = Visit::query()->where('uuid', '00000000-0000-4000-8000-00000000c002')->firstOrFail();
        $chartItem = DentalChartItem::query()->where('uuid', '00000000-0000-4000-8000-00000000c004')->firstOrFail();
        $inventoryItem = InventoryItem::query()->where('uuid', '00000000-0000-4000-8000-00000000c006')->firstOrFail();

        $this->postJson('/api/sync/push', [
            'device_id' => 'critical-sync-device',
            'operations' => [
                $this->operation('00000000-0000-4000-8000-00000000c007', 'visits', $visit->uuid, 'update', [
                    'diagnosis' => 'Confirmed caries',
                    'status' => 'completed',
                    'sync_version' => $visit->sync_version,
                ], $visit->sync_version),
                $this->operation('00000000-0000-4000-8000-00000000c008', 'dental_chart_items', $chartItem->uuid, 'update', [
                    'status' => 'treated',
                    'notes' => 'Filled offline',
                    'sync_version' => $chartItem->sync_version,
                ], $chartItem->sync_version),
                $this->operation('00000000-0000-4000-8000-00000000c009', 'inventory_items', $inventoryItem->uuid, 'update', [
                    'quantity_on_hand' => 2,
                    'storage_location' => 'Cabinet A',
                    'sync_version' => $inventoryItem->sync_version,
                ], $inventoryItem->sync_version),
            ],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.1.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.2.status', 'acknowledged');

        $visit->refresh();
        $chartItem->refresh();
        $inventoryItem->refresh();

        $this->assertSame('completed', $visit->status);
        $this->assertSame('treated', $chartItem->status);
        $this->assertSame('Cabinet A', $inventoryItem->storage_location);

        $this->postJson('/api/sync/push', [
            'device_id' => 'critical-sync-device',
            'operations' => [
                $this->operation('00000000-0000-4000-8000-00000000c010', 'visits', $visit->uuid, 'delete', ['sync_version' => $visit->sync_version], $visit->sync_version),
                $this->operation('00000000-0000-4000-8000-00000000c011', 'dental_chart_items', $chartItem->uuid, 'delete', ['sync_version' => $chartItem->sync_version], $chartItem->sync_version),
                $this->operation('00000000-0000-4000-8000-00000000c012', 'inventory_items', $inventoryItem->uuid, 'delete', ['sync_version' => $inventoryItem->sync_version], $inventoryItem->sync_version),
            ],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.1.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgements.2.status', 'acknowledged');

        $this->assertSoftDeleted('visits', ['uuid' => $visit->uuid]);
        $this->assertSoftDeleted('dental_chart_items', ['uuid' => $chartItem->uuid]);
        $this->assertSoftDeleted('inventory_items', ['uuid' => $inventoryItem->uuid]);
    }

    public function test_sync_conflicts_are_reported_for_dental_chart_and_inventory_and_resolvable_for_chart_items(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $patient = $this->patient('SYNC-CRIT-002');
        $chartItem = DentalChartItem::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000c101',
            'patient_id' => $patient->id,
            'tooth_number' => '26',
            'dentition_type' => 'permanent',
            'surface' => 'occlusal',
            'condition_code' => 'caries',
            'status' => 'active',
            'severity' => 'medium',
            'color' => '#f97316',
            'sync_version' => 4,
        ]);
        $inventoryItem = InventoryItem::query()->create([
            'uuid' => '00000000-0000-4000-8000-00000000c102',
            'name' => 'Server scaler tips',
            'sku' => 'SCALER-SERVER',
            'unit' => 'pack',
            'quantity_on_hand' => 4,
            'minimum_quantity' => 1,
            'status' => 'active',
            'sync_version' => 6,
        ]);

        $this->postJson('/api/sync/push', [
            'device_id' => 'critical-sync-device',
            'operations' => [
                $this->operation('00000000-0000-4000-8000-00000000c103', 'dental_chart_items', $chartItem->uuid, 'update', [
                    'status' => 'treated',
                    'sync_version' => 1,
                ], 1),
                $this->operation('00000000-0000-4000-8000-00000000c104', 'inventory_items', $inventoryItem->uuid, 'update', [
                    'quantity_on_hand' => 1,
                    'sync_version' => 2,
                ], 2),
            ],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgements.0.status', 'conflict')
            ->assertJsonPath('data.acknowledgements.0.server_version', 4)
            ->assertJsonPath('data.acknowledgements.1.status', 'conflict')
            ->assertJsonPath('data.acknowledgements.1.server_version', 6);

        $this->postJson('/api/sync/resolve-conflict', [
            'device_id' => 'critical-sync-device',
            'operation_uuid' => '00000000-0000-4000-8000-00000000c105',
            'entity_table' => 'dental_chart_items',
            'entity_uuid' => $chartItem->uuid,
            'operation' => 'update',
            'strategy' => 'manual_merge',
            'version' => 4,
            'resolved_payload' => [
                'patient_uuid' => $patient->uuid,
                'status' => 'treated',
                'notes' => 'Resolved chart conflict',
                'sync_version' => 4,
            ],
        ])
            ->assertOk()
            ->assertJsonPath('data.acknowledgement.status', 'acknowledged')
            ->assertJsonPath('data.acknowledgement.server_version', 5);

        $this->assertDatabaseHas('dental_chart_items', [
            'uuid' => $chartItem->uuid,
            'status' => 'treated',
            'notes' => 'Resolved chart conflict',
            'sync_version' => 5,
        ]);
    }

    private function operation(
        string $operationUuid,
        string $entityTable,
        string $entityUuid,
        string $operation,
        array $payload,
        int $version = 1,
    ): array {
        return [
            'operation_uuid' => $operationUuid,
            'entity_table' => $entityTable,
            'entity_uuid' => $entityUuid,
            'operation' => $operation,
            'version' => $version,
            'payload' => $payload,
        ];
    }

    private function patient(string $fileNumber): Patient
    {
        return Patient::query()->create([
            'file_number' => $fileNumber,
            'full_name' => 'Critical Sync Patient '.$fileNumber,
            'phone' => '+9665'.substr(preg_replace('/\D/', '', $fileNumber), -8),
            'status' => 'active',
            'sync_version' => 1,
        ]);
    }
}
