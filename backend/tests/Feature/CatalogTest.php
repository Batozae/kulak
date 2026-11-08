<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\Category;
use App\Models\Customer;
use App\Models\Product;
use App\Models\Promo;
use App\Models\Supplier;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CatalogTest extends TestCase
{
    use RefreshDatabase;

    // ─── 1. Isolasi Bisnis ───────────────────────────────────────────────────────

    public function test_cannot_assign_category_or_supplier_from_other_business_to_product(): void
    {
        $owner = User::factory()->create();
        $otherOwner = User::factory()->create();

        $otherCategory = Category::create([
            'business_id' => $otherOwner->business_id,
            'name'        => 'Kategori Luar',
        ]);
        $otherSupplier = Supplier::create([
            'business_id' => $otherOwner->business_id,
            'name'        => 'Supplier Luar',
        ]);

        Sanctum::actingAs($owner);

        // Kategori bisnis lain -> 422
        $this->postJson('/api/products', [
            'name'        => 'Produk A',
            'category_id' => $otherCategory->id,
            'sell_price'  => 10000,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('category_id');

        // Supplier bisnis lain -> 422
        $ownCategory = Category::create([
            'business_id' => $owner->business_id,
            'name'        => 'Kategori Sendiri',
        ]);

        $this->postJson('/api/products', [
            'name'        => 'Produk B',
            'category_id' => $ownCategory->id,
            'supplier_id' => $otherSupplier->id,
            'sell_price'  => 10000,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('supplier_id');
    }

    public function test_cannot_access_or_modify_other_business_product(): void
    {
        $owner = User::factory()->create();
        $otherOwner = User::factory()->create();

        $otherCategory = Category::create([
            'business_id' => $otherOwner->business_id,
            'name'        => 'Kategori Luar',
        ]);

        $otherProduct = Product::create([
            'business_id' => $otherOwner->business_id,
            'category_id' => $otherCategory->id,
            'name'        => 'Produk Milik Toko Lain',
            'sell_price'  => 5000,
            'avg_cost'    => 3000,
        ]);

        Sanctum::actingAs($owner);

        // PUT produk bisnis lain -> 404
        $this->putJson("/api/products/{$otherProduct->id}", [
            'name' => 'Nama Bajakan',
        ])->assertNotFound();

        // DELETE produk bisnis lain -> 404
        $this->deleteJson("/api/products/{$otherProduct->id}")
            ->assertNotFound();
    }

    // ─── 2. Hak Akses Kasir ─────────────────────────────────────────────────────

    public function test_cashier_receives_exactly_9_fields(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        $category = Category::create([
            'business_id' => $cashier->business_id,
            'name'        => 'Snack',
        ]);

        $product = Product::create([
            'business_id'       => $cashier->business_id,
            'category_id'       => $category->id,
            'name'              => 'Keripik',
            'sell_price'        => 5000,
            'avg_cost'          => 3000,
            'unit'              => 'bungkus',
            'min_stock'         => 10,
            'target_cover_days' => 5,
        ]);

        Sanctum::actingAs($cashier);

        $response = $this->getJson('/api/products')->assertOk();

        $item = $response->json('data.0');
        $this->assertCount(9, $item);
        $expectedKeys = [
            'id',
            'category_id',
            'barcode',
            'name',
            'sell_price',
            'stock_qty',
            'unit',
            'image_url',
            'is_active',
        ];
        foreach ($expectedKeys as $key) {
            $this->assertArrayHasKey($key, $item);
        }
        $this->assertArrayNotHasKey('avg_cost', $item);
        $this->assertArrayNotHasKey('min_stock', $item);
        $this->assertArrayNotHasKey('target_cover_days', $item);
    }

    public function test_cashier_forbidden_to_post_put_delete_products(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        $category = Category::create([
            'business_id' => $cashier->business_id,
            'name'        => 'Kategori A',
        ]);
        $product = Product::create([
            'business_id' => $cashier->business_id,
            'category_id' => $category->id,
            'name'        => 'Produk A',
            'sell_price'  => 5000,
        ]);

        Sanctum::actingAs($cashier);

        $this->postJson('/api/products', [
            'name'        => 'Baru',
            'category_id' => $category->id,
            'sell_price'  => 5000,
        ])->assertForbidden();

        $this->putJson("/api/products/{$product->id}", [
            'name' => 'Diubah',
        ])->assertForbidden();

        $this->deleteJson("/api/products/{$product->id}")
            ->assertForbidden();
    }

    // ─── 3. Unit Default pcs & Kustom ───────────────────────────────────────────

    public function test_product_unit_defaults_to_pcs_and_can_be_customized(): void
    {
        $owner = User::factory()->create();
        $cat = Category::create(['business_id' => $owner->business_id, 'name' => 'Kategori 1']);

        Sanctum::actingAs($owner);

        // Tanpa menyebut unit -> default 'pcs'
        $res1 = $this->postJson('/api/products', [
            'name'        => 'Produk Tanpa Unit',
            'category_id' => $cat->id,
            'sell_price'  => 1000,
        ])->assertCreated();

        $this->assertSame('pcs', $res1->json('data.unit'));

        // Dengan menyebut unit -> sesuai input
        $res2 = $this->postJson('/api/products', [
            'name'        => 'Produk Botol',
            'category_id' => $cat->id,
            'sell_price'  => 2000,
            'unit'        => 'botol',
        ])->assertCreated();

        $this->assertSame('botol', $res2->json('data.unit'));
    }

    // ─── 4. Barcode Unik per Bisnis ─────────────────────────────────────────────

    public function test_barcode_unique_per_business_allows_duplicate_in_other_business(): void
    {
        $ownerA = User::factory()->create();
        $ownerB = User::factory()->create();

        $catA = Category::create(['business_id' => $ownerA->business_id, 'name' => 'Cat A']);
        $catB = Category::create(['business_id' => $ownerB->business_id, 'name' => 'Cat B']);

        // Bisnis B punya produk dengan barcode 89912345
        Product::create([
            'business_id' => $ownerB->business_id,
            'category_id' => $catB->id,
            'name'        => 'Produk Toko B',
            'barcode'     => '89912345',
            'sell_price'  => 5000,
        ]);

        Sanctum::actingAs($ownerA);

        // Bisnis A membuat produk dengan barcode yang SAMA -> Sukses (201)
        $this->postJson('/api/products', [
            'name'        => 'Produk Toko A',
            'category_id' => $catA->id,
            'barcode'     => '89912345',
            'sell_price'  => 6000,
        ])->assertCreated();

        // Bisnis A membuat produk LAGI dengan barcode yang sama -> Gagal (422)
        $this->postJson('/api/products', [
            'name'        => 'Produk Toko A Duplikat',
            'category_id' => $catA->id,
            'barcode'     => '89912345',
            'sell_price'  => 7000,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('barcode');
    }

    // ─── 5. Stock Qty dari Klien Diabaikan ───────────────────────────────────────

    public function test_stock_qty_from_client_is_ignored(): void
    {
        $owner = User::factory()->create();
        $cat = Category::create(['business_id' => $owner->business_id, 'name' => 'Cat']);

        Sanctum::actingAs($owner);

        // POST dengan stock_qty = 999
        $res = $this->postJson('/api/products', [
            'name'        => 'Barang A',
            'category_id' => $cat->id,
            'sell_price'  => 10000,
            'stock_qty'   => 999,
        ])->assertCreated();

        $productId = $res->json('data.id');
        $product = Product::find($productId);
        $this->assertSame(0, $product->stock_qty);

        // PUT dengan stock_qty = 500
        $this->putJson("/api/products/{$productId}", [
            'stock_qty' => 500,
        ])->assertOk();

        $this->assertSame(0, $product->fresh()->stock_qty);
    }

    // ─── 6. Perubahan avg_cost Bergantung pada stock_qty ────────────────────────

    public function test_avg_cost_update_rejected_when_stock_greater_than_zero(): void
    {
        $owner = User::factory()->create();
        $cat = Category::create(['business_id' => $owner->business_id, 'name' => 'Cat']);

        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $cat->id,
            'name'        => 'Barang Ada Stok',
            'sell_price'  => 10000,
            'avg_cost'    => 5000,
        ]);
        $product->forceFill(['stock_qty' => 10])->save();

        Sanctum::actingAs($owner);

        // Mencoba ubah avg_cost saat stok > 0 -> 422
        $this->putJson("/api/products/{$product->id}", [
            'avg_cost' => 6000,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('avg_cost');
    }

    public function test_avg_cost_update_allowed_when_stock_is_zero(): void
    {
        $owner = User::factory()->create();
        $cat = Category::create(['business_id' => $owner->business_id, 'name' => 'Cat']);

        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $cat->id,
            'name'        => 'Barang Nol Stok',
            'sell_price'  => 10000,
            'avg_cost'    => 5000,
        ]);
        $product->forceFill(['stock_qty' => 0])->save();

        Sanctum::actingAs($owner);

        // Ubah avg_cost saat stok = 0 -> 200
        $this->putJson("/api/products/{$product->id}", [
            'avg_cost' => 6000,
        ])->assertOk()->assertJsonPath('data.avg_cost', 6000);

        $this->assertSame(6000, $product->fresh()->avg_cost);
    }

    // ─── 7. Audit Log Perubahan Harga ───────────────────────────────────────────

    public function test_price_update_creates_audit_log_with_only_price_fields(): void
    {
        $owner = User::factory()->create();
        $cat = Category::create(['business_id' => $owner->business_id, 'name' => 'Cat']);

        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $cat->id,
            'name'        => 'Barang Audit',
            'sell_price'  => 10000,
            'avg_cost'    => 5000,
        ]);

        Sanctum::actingAs($owner);

        $this->putJson("/api/products/{$product->id}", [
            'sell_price' => 12000,
            'avg_cost'   => 6000,
        ])->assertOk();

        $log = AuditLog::where('action', 'product.price_update')->latest()->first();
        $this->assertNotNull($log);
        $this->assertSame($owner->business_id, $log->business_id);
        $this->assertSame($owner->id, $log->user_id);
        $this->assertSame($product->id, $log->subject_id);

        $this->assertEquals(['sell_price' => 10000, 'avg_cost' => 5000], $log->before);
        $this->assertEquals(['sell_price' => 12000, 'avg_cost' => 6000], $log->after);
    }

    // ─── 8. DELETE Kategori & Supplier Terpakai -> 409 ───────────────────────────

    public function test_delete_used_category_returns_409(): void
    {
        $owner = User::factory()->create();
        $category = Category::create(['business_id' => $owner->business_id, 'name' => 'Kategori Terpakai']);

        Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'name'        => 'Produk Penjaga',
            'sell_price'  => 5000,
        ]);

        Sanctum::actingAs($owner);

        $this->deleteJson("/api/categories/{$category->id}")
            ->assertStatus(409);
    }

    public function test_delete_used_supplier_returns_409(): void
    {
        $owner = User::factory()->create();
        $category = Category::create(['business_id' => $owner->business_id, 'name' => 'Kategori Bebas']);
        $supplier = Supplier::create(['business_id' => $owner->business_id, 'name' => 'Supplier Terpakai']);

        Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $category->id,
            'supplier_id' => $supplier->id,
            'name'        => 'Produk Ber-supplier',
            'sell_price'  => 5000,
        ]);

        Sanctum::actingAs($owner);

        $this->deleteJson("/api/suppliers/{$supplier->id}")
            ->assertStatus(409);
    }

    // ─── 9. Normalisasi dan Keunikan Phone Customer ─────────────────────────────

    public function test_customer_phone_is_normalized_and_validated_for_uniqueness(): void
    {
        $owner = User::factory()->create();

        Sanctum::actingAs($owner);

        // Daftar pelanggan pertama dengan nomor "+62 812-3456-7890" -> disimpan "081234567890"
        $res = $this->postJson('/api/customers', [
            'name'  => 'Pelanggan 1',
            'phone' => '+62 812-3456-7890',
        ])->assertCreated();

        $this->assertSame('081234567890', $res->json('data.phone'));
        $this->assertDatabaseHas('customers', [
            'business_id' => $owner->business_id,
            'phone'       => '081234567890',
        ]);

        // Daftar pelanggan kedua dengan bentuk nomor lokal "081234567890" -> duplikat 422
        $this->postJson('/api/customers', [
            'name'  => 'Pelanggan 2',
            'phone' => '081234567890',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('phone');

        // Daftar pelanggan dengan panjang nomor di luar 9-15 digit -> 422
        $this->postJson('/api/customers', [
            'name'  => 'Pelanggan Pendek',
            'phone' => '12345',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('phone');
    }

    // ─── 10. Upload & Kelola Foto Produk ─────────────────────────────────────────

    public function test_product_image_upload_and_delete_flow(): void
    {
        Storage::fake('local');

        $owner = User::factory()->create();
        $cashier = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
        ]);

        $cat = Category::create(['business_id' => $owner->business_id, 'name' => 'Snack']);
        $product = Product::create([
            'business_id' => $owner->business_id,
            'category_id' => $cat->id,
            'name'        => 'Chiki',
            'sell_price'  => 2000,
        ]);

        // Kasir coba upload -> 403
        Sanctum::actingAs($cashier);
        $file = UploadedFile::fake()->image('chiki.jpg');
        $this->postJson("/api/products/{$product->id}/image", ['image' => $file])
            ->assertForbidden();

        // Owner upload file MIME salah -> 422
        Sanctum::actingAs($owner);
        $pdfFile = UploadedFile::fake()->create('dokumen.pdf', 100, 'application/pdf');
        $this->postJson("/api/products/{$product->id}/image", ['image' => $pdfFile])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('image');

        // Owner upload file > 2MB -> 422
        $largeFile = UploadedFile::fake()->create('besar.jpg', 2049, 'image/jpeg');
        $this->postJson("/api/products/{$product->id}/image", ['image' => $largeFile])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('image');

        // Owner upload valid -> 200 & image_url ada
        $validImage1 = UploadedFile::fake()->image('gambar1.png');
        $uploadRes1 = $this->postJson("/api/products/{$product->id}/image", ['image' => $validImage1])
            ->assertOk();

        $firstPath = $product->fresh()->image_path;
        $this->assertNotNull($firstPath);
        Storage::disk('local')->assertExists($firstPath);
        $this->assertStringContainsString("products/{$owner->business_id}/", $firstPath);
        $this->assertNotNull($uploadRes1->json('data.image_url'));

        // Ganti foto -> foto lama terhapus dari disk local
        $validImage2 = UploadedFile::fake()->image('gambar2.webp');
        $this->postJson("/api/products/{$product->id}/image", ['image' => $validImage2])
            ->assertOk();

        $secondPath = $product->fresh()->image_path;
        $this->assertNotEquals($firstPath, $secondPath);
        Storage::disk('local')->assertMissing($firstPath);
        Storage::disk('local')->assertExists($secondPath);

        // Hapus foto via DELETE -> 200
        $this->deleteJson("/api/products/{$product->id}/image")->assertOk();
        $this->assertNull($product->fresh()->image_path);
        Storage::disk('local')->assertMissing($secondPath);
    }

    // ─── 11. Route Media Publik ──────────────────────────────────────────────────

    public function test_public_media_route_serves_image_and_blocks_traversal(): void
    {
        Storage::fake('local');

        $businessId = 99;
        $filename = 'sample.jpg';
        Storage::disk('local')->put("products/{$businessId}/{$filename}", 'binary_image_content');

        // Akses route publik -> 200 file
        $response = $this->get("/api/media/products/{$businessId}/{$filename}")
            ->assertOk();

        $response->assertHeader('Cache-Control', 'max-age=86400, public');

        // File tidak ada -> 404
        $this->get("/api/media/products/{$businessId}/not_exists.jpg")
            ->assertNotFound();

        // Path traversal attack -> 404
        $this->get("/api/media/products/{$businessId}/..%2F..%2Fsecret.env")
            ->assertNotFound();
    }

    // ─── 12. Kategori product_ids ────────────────────────────────────────────────

    public function test_category_product_ids_moves_products_and_validates_business_isolation(): void
    {
        $ownerA = User::factory()->create();
        $ownerB = User::factory()->create();

        $catA1 = Category::create(['business_id' => $ownerA->business_id, 'name' => 'Kategori A1']);
        $catB = Category::create(['business_id' => $ownerB->business_id, 'name' => 'Kategori B']);

        $productA1 = Product::create([
            'business_id' => $ownerA->business_id,
            'category_id' => $catA1->id,
            'name'        => 'Produk Milik A1',
            'sell_price'  => 1000,
        ]);
        $productA2 = Product::create([
            'business_id' => $ownerA->business_id,
            'category_id' => $catA1->id,
            'name'        => 'Produk Milik A2',
            'sell_price'  => 2000,
        ]);
        $productB = Product::create([
            'business_id' => $ownerB->business_id,
            'category_id' => $catB->id,
            'name'        => 'Produk Milik B',
            'sell_price'  => 3000,
        ]);

        Sanctum::actingAs($ownerA);

        // Input product_ids milik bisnis lain -> 422
        $this->postJson('/api/categories', [
            'name'        => 'Kategori Baru Gagal',
            'product_ids' => [$productB->id],
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('product_ids.0');

        // POST /categories dengan product_ids valid memindahkan produk
        $res = $this->postJson('/api/categories', [
            'name'        => 'Kategori A2 Pindahan',
            'product_ids' => [$productA1->id, $productA2->id],
        ])->assertCreated();

        $newCatId = $res->json('data.id');
        $this->assertSame(2, $res->json('data.products_count'));
        $this->assertSame($newCatId, $productA1->fresh()->category_id);
        $this->assertSame($newCatId, $productA2->fresh()->category_id);

        // PUT /categories dengan product_ids
        $catA3 = Category::create(['business_id' => $ownerA->business_id, 'name' => 'Kategori A3']);
        $this->putJson("/api/categories/{$catA3->id}", [
            'name'        => 'Kategori A3 Updated',
            'product_ids' => [$productA1->id],
        ])->assertOk()->assertJsonPath('data.products_count', 1);

        $this->assertSame($catA3->id, $productA1->fresh()->category_id);
    }
}
