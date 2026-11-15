<?php

namespace Tests\Feature;

use App\Enums\UserRole;
use App\Models\Business;
use App\Models\Category;
use App\Models\Product;
use App\Models\Sale;
use App\Models\Shift;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SeedDemoSalesCommandTest extends TestCase
{
    use RefreshDatabase;

    private function setupBusiness(): array
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $business = Business::find($owner->business_id);

        $cashier = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
        ]);

        $category = Category::create([
            'business_id' => $owner->business_id,
            'name'        => 'Kategori Tes',
        ]);

        // Buat 3 produk dengan stok memadai
        for ($i = 1; $i <= 3; $i++) {
            $product = Product::create([
                'business_id' => $owner->business_id,
                'category_id' => $category->id,
                'name'        => "Produk {$i}",
                'sell_price'  => 10000 * $i,
                'avg_cost'    => 7000 * $i,
                'is_active'   => true,
            ]);
            $product->forceFill([
                'stock_qty'        => 500,
                'first_stocked_at' => now(),
            ])->save();
        }

        return [$business, $owner, $cashier];
    }

    public function test_command_creates_sales_for_business(): void
    {
        [$business, $owner, $cashier] = $this->setupBusiness();

        $this->assertDatabaseCount('sales', 0);

        $this->artisan('kulak:seed-demo-sales', [
            'business_id' => $business->id,
            '--days'      => 2,
        ])->assertExitCode(0);

        // Harus ada transaksi (paling tidak 1, kemungkinan sampai 10 untuk 2 hari)
        $this->assertGreaterThan(0, Sale::where('business_id', $business->id)->count());

        // Semua transaksi idempotency_key diawali "demo-{business_id}-"
        $this->assertTrue(
            Sale::where('business_id', $business->id)
                ->where('idempotency_key', 'like', "demo-{$business->id}-%")
                ->exists()
        );
    }

    public function test_command_is_idempotent_does_not_duplicate(): void
    {
        [$business] = $this->setupBusiness();

        // Jalankan pertama kali
        $this->artisan('kulak:seed-demo-sales', [
            'business_id' => $business->id,
            '--days'      => 2,
        ])->assertExitCode(0);

        $countAfterFirst = Sale::where('business_id', $business->id)->count();
        $this->assertGreaterThan(0, $countAfterFirst);

        // Jalankan kedua kali
        $this->artisan('kulak:seed-demo-sales', [
            'business_id' => $business->id,
            '--days'      => 2,
        ])->assertExitCode(0);

        $countAfterSecond = Sale::where('business_id', $business->id)->count();

        // Jumlah transaksi tidak bertambah
        $this->assertSame($countAfterFirst, $countAfterSecond);
    }

    public function test_command_rejects_production_environment(): void
    {
        [$business] = $this->setupBusiness();

        // Simulasikan environment production
        app()->detectEnvironment(fn () => 'production');

        $this->artisan('kulak:seed-demo-sales', [
            'business_id' => $business->id,
            '--days'      => 1,
        ])->assertExitCode(1);

        // Kembalikan ke testing
        app()->detectEnvironment(fn () => 'testing');

        $this->assertDatabaseCount('sales', 0);
    }

    public function test_command_errors_on_missing_business(): void
    {
        $this->artisan('kulak:seed-demo-sales', [
            'business_id' => 99999,
            '--days'      => 1,
        ])->assertExitCode(1);
    }

    public function test_command_opens_shift_if_none_exists(): void
    {
        [$business, $owner, $cashier] = $this->setupBusiness();

        $this->assertDatabaseCount('shifts', 0);

        $this->artisan('kulak:seed-demo-sales', [
            'business_id' => $business->id,
            '--days'      => 1,
        ])->assertExitCode(0);

        $this->assertDatabaseHas('shifts', [
            'business_id' => $business->id,
            'user_id'     => $cashier->id,
            'opening_cash' => 500000,
        ]);
    }
}
