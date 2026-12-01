<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Product;
use App\Models\Sale;
use App\Models\SaleItem;
use App\Models\SalePayment;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportExportTest extends TestCase
{
    use RefreshDatabase;

    private function seedBusinessSale(User $owner, string $productName, int $price, int $qty, int $cost): void
    {
        $cat = Category::create(['business_id' => $owner->business_id, 'name' => 'Umum']);
        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $cat->id,
            'name' => $productName,
            'barcode' => 'BC-' . $owner->business_id . '-' . $qty,
            'sell_price' => $price,
            'avg_cost' => $cost,
        ]);

        $sale = Sale::create([
            'business_id' => $owner->business_id,
            'cashier_id' => $owner->id,
            'invoice_no' => 'INV-' . $owner->business_id . '-001',
            'status' => 'completed',
            'subtotal' => $price * $qty,
            'discount_total' => 0,
            'total' => $price * $qty,
            'cost_total' => $cost * $qty,
            'paid_total' => $price * $qty,
            'change_amount' => 0,
            'completed_at' => Carbon::now('Asia/Jakarta'),
            'idempotency_key' => 'idem-' . $owner->business_id . '-' . uniqid(),
        ]);

        SaleItem::create([
            'business_id' => $owner->business_id,
            'sale_id' => $sale->id,
            'product_id' => $product->id,
            'name_snapshot' => $product->name,
            'qty' => $qty,
            'price' => $price,
            'cost_snapshot' => $cost,
            'discount' => 0,
        ]);

        SalePayment::create([
            'business_id' => $owner->business_id,
            'sale_id' => $sale->id,
            'method' => 'cash',
            'amount' => $price * $qty,
        ]);
    }

    public function test_owner_can_export_summary_and_products_sold_pdf_and_csv(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $this->seedBusinessSale($owner, 'Kopi Hitam', 15000, 2, 8000);

        $today = Carbon::now('Asia/Jakarta')->toDateString();
        Sanctum::actingAs($owner);

        // Summary PDF
        $pdfRes = $this->get("/api/reports/summary/export?format=pdf&from={$today}&to={$today}");
        $pdfRes->assertOk();
        $pdfRes->assertHeader('Content-Type', 'application/pdf');
        $this->assertStringContainsString(
            "laporan-penjualan_{$today}_{$today}.pdf",
            (string) $pdfRes->headers->get('Content-Disposition')
        );

        // Summary CSV
        $csvRes = $this->get("/api/reports/summary/export?format=csv&from={$today}&to={$today}");
        $csvRes->assertOk();
        $this->assertStringContainsString('text/csv', (string) $csvRes->headers->get('Content-Type'));
        $this->assertStringContainsString(
            "laporan-penjualan_{$today}_{$today}.csv",
            (string) $csvRes->headers->get('Content-Disposition')
        );
        $csvContent = $csvRes->streamedContent();
        $this->assertStringStartsWith("\xEF\xBB\xBF", $csvContent);

        // Bandingkan total di CSV dengan endpoint JSON summary
        $json = $this->getJson("/api/reports/summary?from={$today}&to={$today}")->assertOk()->json('data');
        $this->assertStringContainsString('"Penjualan Bersih (net_sales)";' . $json['net_sales'], $csvContent);
        $this->assertStringContainsString('"Laba Kotor (gross_profit)";' . $json['gross_profit'], $csvContent);

        // Products Sold PDF & CSV
        $prodPdf = $this->get("/api/reports/products-sold/export?format=pdf&from={$today}&to={$today}&sort=qty");
        $prodPdf->assertOk();
        $prodPdf->assertHeader('Content-Type', 'application/pdf');

        $prodCsv = $this->get("/api/reports/products-sold/export?format=csv&from={$today}&to={$today}&sort=revenue");
        $prodCsv->assertOk();
        $prodContent = $prodCsv->streamedContent();
        $this->assertStringContainsString('Kopi Hitam', $prodContent);
        $this->assertStringContainsString(';2;30000;14000', $prodContent);
    }

    public function test_cashier_is_forbidden_from_exporting_reports(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create([
            'business_id' => $owner->business_id,
            'must_change_pin' => false,
        ]);

        Sanctum::actingAs($cashier);

        $this->getJson('/api/reports/summary/export?format=pdf')->assertForbidden();
        $this->getJson('/api/reports/products-sold/export?format=csv')->assertForbidden();
    }

    public function test_invalid_format_and_range_over_366_days_return_422(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        Sanctum::actingAs($owner);

        $this->getJson('/api/reports/summary/export?format=xlsx')->assertUnprocessable();
        $this->getJson('/api/reports/products-sold/export?format=xlsx')->assertUnprocessable();

        $this->getJson('/api/reports/summary/export?format=csv&from=2025-01-01&to=2026-02-01')
            ->assertUnprocessable();
    }

    public function test_other_business_data_is_isolated_from_export(): void
    {
        $ownerA = User::factory()->create(['must_change_pin' => false]);
        $ownerB = User::factory()->create(['must_change_pin' => false]);

        $this->seedBusinessSale($ownerA, 'Produk A', 10000, 1, 5000);
        $this->seedBusinessSale($ownerB, 'Produk Rahasia B', 99000, 5, 10000);

        $today = Carbon::now('Asia/Jakarta')->toDateString();
        Sanctum::actingAs($ownerA);

        $prodCsv = $this->get("/api/reports/products-sold/export?format=csv&from={$today}&to={$today}");
        $prodCsv->assertOk();
        $content = $prodCsv->streamedContent();
        $this->assertStringContainsString('Produk A', $content);
        $this->assertStringNotContainsString('Produk Rahasia B', $content);

        $sumCsv = $this->get("/api/reports/summary/export?format=csv&from={$today}&to={$today}");
        $sumContent = $sumCsv->streamedContent();
        $this->assertStringContainsString('"Penjualan Bersih (net_sales)";10000', $sumContent);
    }
}
