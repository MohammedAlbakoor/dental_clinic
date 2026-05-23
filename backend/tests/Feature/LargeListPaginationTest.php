<?php

namespace Tests\Feature;

use App\Models\Doctor;
use App\Models\InventoryItem;
use App\Models\InventoryMovement;
use App\Models\Invoice;
use App\Models\InvoiceAttachment;
use App\Models\Patient;
use App\Models\Purchase;
use App\Models\Supplier;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LargeListPaginationTest extends TestCase
{
    use RefreshDatabase;

    public function test_large_list_endpoints_return_pagination_meta(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        foreach ([
            '/api/appointments',
            '/api/visits',
            '/api/invoices',
            '/api/payments',
            '/api/expenses',
            '/api/treatment-plans',
            '/api/inventory-items',
            '/api/purchases',
            '/api/services',
            '/api/suppliers',
            '/api/assets',
            '/api/doctors',
            '/api/employees',
            '/api/attendance',
            '/api/payrolls',
            '/api/reports/schedules',
        ] as $endpoint) {
            $this->getJson($endpoint.'?per_page=1')
                ->assertOk()
                ->assertJsonPath('meta.pagination.per_page', 1)
                ->assertJsonStructure([
                    'data',
                    'meta' => [
                        'pagination' => [
                            'per_page',
                            'has_more_pages',
                            'current_page',
                            'last_page',
                            'from',
                            'to',
                            'total',
                        ],
                    ],
                ]);
        }
    }

    public function test_pagination_limits_large_list_data_and_preserves_existing_meta(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        Doctor::query()->create(['name' => 'Pagination Doctor 1']);
        Doctor::query()->create(['name' => 'Pagination Doctor 2']);
        Doctor::query()->create(['name' => 'Pagination Doctor 3']);

        $this->getJson('/api/doctors?per_page=2')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('meta.pagination.per_page', 2)
            ->assertJsonPath('meta.pagination.total', 3)
            ->assertJsonPath('meta.pagination.has_more_pages', true);

        $this->getJson('/api/invoices?per_page=1')
            ->assertOk()
            ->assertJsonPath('meta.pagination.per_page', 1)
            ->assertJsonPath('meta.statuses.1', 'unpaid')
            ->assertJsonPath('meta.payment_methods.0', 'cash');
    }

    public function test_child_large_list_endpoints_return_pagination_meta(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $item = InventoryItem::query()->create([
            'name' => 'Pagination Composite',
            'sku' => 'PAG-COMP',
            'unit' => 'box',
            'quantity_on_hand' => 10,
            'minimum_quantity' => 1,
            'branch_id' => 1,
        ]);
        InventoryMovement::query()->create([
            'inventory_item_id' => $item->id,
            'branch_id' => 1,
            'type' => 'opening',
            'quantity' => 10,
            'balance_after' => 10,
            'occurred_at' => now(),
        ]);

        $patient = Patient::query()->create([
            'file_number' => 'P-PAG-ATT-001',
            'full_name' => 'Pagination Attachment Patient',
            'phone' => '+966500009901',
            'branch_id' => 1,
        ]);
        $invoice = Invoice::query()->create([
            'patient_id' => $patient->id,
            'branch_id' => 1,
            'invoice_number' => 'INV-PAG-001',
            'invoice_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
        ]);
        InvoiceAttachment::query()->create([
            'invoice_id' => $invoice->id,
            'title' => 'Pagination invoice attachment',
            'original_filename' => 'invoice.pdf',
            'stored_filename' => 'invoice.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 10,
            'storage_disk' => 'local',
            'storage_path' => 'invoice_attachments/pagination/invoice.pdf',
        ]);

        foreach ([
            "/api/inventory-items/{$item->uuid}/movements",
            "/api/invoices/{$invoice->uuid}/attachments",
        ] as $endpoint) {
            $this->getJson($endpoint.'?per_page=1')
                ->assertOk()
                ->assertJsonCount(1, 'data')
                ->assertJsonPath('meta.pagination.per_page', 1)
                ->assertJsonStructure([
                    'data',
                    'meta' => ['pagination' => ['per_page', 'has_more_pages', 'total']],
                ]);
        }
    }

    public function test_purchase_index_supports_server_side_search(): void
    {
        $this->seed();
        Sanctum::actingAs(User::query()->where('email', 'admin@example.com')->firstOrFail());

        $matchingSupplier = Supplier::query()->create([
            'name' => 'Searchable Dental Supplier',
            'phone' => '+966500009911',
        ]);
        $otherSupplier = Supplier::query()->create([
            'name' => 'Other Supplier',
            'phone' => '+966500009912',
        ]);

        Purchase::query()->create([
            'supplier_id' => $matchingSupplier->id,
            'branch_id' => 1,
            'purchase_number' => 'PUR-SEARCH-001',
            'supplier_invoice_number' => 'VENDOR-ABC-001',
            'purchase_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
        ]);
        Purchase::query()->create([
            'supplier_id' => $otherSupplier->id,
            'branch_id' => 1,
            'purchase_number' => 'PUR-OTHER-001',
            'supplier_invoice_number' => 'VENDOR-XYZ-001',
            'purchase_date' => now(),
            'subtotal' => 100,
            'total' => 100,
            'paid_amount' => 0,
            'remaining_amount' => 100,
            'status' => 'unpaid',
        ]);

        $this->getJson('/api/purchases?search=ABC&per_page=10')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.purchase_number', 'PUR-SEARCH-001')
            ->assertJsonPath('meta.pagination.per_page', 10);

        $this->getJson('/api/purchases?search=Searchable&per_page=10')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.supplier_name', 'Searchable Dental Supplier');
    }
}
