<?php

namespace Tests\Feature;

use App\Models\ApprovalRequest;
use App\Models\Category;
use App\Models\Notification;
use App\Models\Product;
use App\Models\Sale;
use App\Models\Shift;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class NotificationTest extends TestCase
{
    use RefreshDatabase;

    private function createFixture(): array
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create([
            'business_id'     => $owner->business_id,
            'must_change_pin' => false,
        ]);

        $shift = Shift::create([
            'business_id'  => $owner->business_id,
            'user_id'      => $cashier->id,
            'opened_at'    => now(),
            'opening_cash' => 100000,
            'status'       => 'open',
            'open_lock'    => 1,
        ]);

        $category = Category::create([
            'business_id' => $owner->business_id,
            'name'        => 'Kategori Umum',
        ]);

        $product = Product::create([
            'business_id'       => $owner->business_id,
            'category_id'       => $category->id,
            'name'              => 'Produk Uji',
            'sell_price'        => 10000,
            'avg_cost'          => 6000,
            'min_stock'         => 5,
            'target_cover_days' => 7,
        ]);
        $product->forceFill(['stock_qty' => 10])->save();

        return [$owner, $cashier, $shift, $category, $product];
    }

    public function test_cashier_request_void_notifies_owners_with_approval_requested_and_not_cashier(): void
    {
        [$owner, $cashier, $shift, $category, $product] = $this->createFixture();

        Sanctum::actingAs($cashier);
        $saleResponse = $this->postJson('/api/sales', [
            'idempotency_key' => 'notif-sale-' . uniqid(),
            'status'          => 'completed',
            'items'           => [['product_id' => $product->id, 'qty' => 1]],
            'payment'         => ['method' => 'cash', 'amount' => 10000],
        ])->assertCreated();

        $saleId = $saleResponse->json('data.id');

        // Kasir ajukan void
        $this->postJson("/api/sales/{$saleId}/return-requests", [
            'type'   => 'void',
            'reason' => 'Pelanggan membatalkan pesanan',
        ])->assertCreated();

        // Pemilik mendapat notifikasi type approval.requested
        $ownerNotif = Notification::where('user_id', $owner->id)
            ->where('type', 'approval.requested')
            ->first();

        $this->assertNotNull($ownerNotif);
        $this->assertSame($owner->business_id, $ownerNotif->business_id);
        $this->assertSame($saleId, $ownerNotif->data['sale_id']);
        $this->assertArrayHasKey('approval_id', $ownerNotif->data);

        // Kasir tidak mendapatkan notifikasi tersebut
        $cashierNotifCount = Notification::where('user_id', $cashier->id)
            ->where('type', 'approval.requested')
            ->count();
        $this->assertSame(0, $cashierNotifCount);
    }

    public function test_approve_request_notifies_requesting_cashier_with_approval_decided(): void
    {
        [$owner, $cashier, $shift, $category, $product] = $this->createFixture();

        Sanctum::actingAs($cashier);
        $saleResponse = $this->postJson('/api/sales', [
            'idempotency_key' => 'notif-sale-approve-' . uniqid(),
            'status'          => 'completed',
            'items'           => [['product_id' => $product->id, 'qty' => 1]],
            'payment'         => ['method' => 'cash', 'amount' => 10000],
        ])->assertCreated();

        $saleId = $saleResponse->json('data.id');

        $returnResponse = $this->postJson("/api/sales/{$saleId}/return-requests", [
            'type'   => 'void',
            'reason' => 'Salah input transaksi',
        ])->assertCreated();

        $approvalId = $returnResponse->json('data.id');

        // Pemilik menyetujui pengajuan
        Sanctum::actingAs($owner);
        $this->postJson("/api/approvals/{$approvalId}/approve", [
            'note' => 'Disetujui oleh pemilik',
        ])->assertOk();

        // Kasir pengaju mendapat notifikasi approval.decided
        $cashierNotif = Notification::where('user_id', $cashier->id)
            ->where('type', 'approval.decided')
            ->first();

        $this->assertNotNull($cashierNotif);
        $this->assertSame('approved', $cashierNotif->data['status']);
        $this->assertSame($approvalId, $cashierNotif->data['approval_id']);
        $this->assertSame($saleId, $cashierNotif->data['sale_id']);
    }

    public function test_checkout_crossing_min_stock_notifies_owner_with_stock_low_and_subsequent_does_not(): void
    {
        [$owner, $cashier, $shift, $category, $product] = $this->createFixture();

        // min_stock = 5, stok awal = 8
        $product->forceFill(['stock_qty' => 8])->save();

        Sanctum::actingAs($cashier);

        // Checkout beli 4 unit -> stok turun jadi 4 (8 > 5 dan 4 <= 5: menembus batas min_stock)
        $this->postJson('/api/sales', [
            'idempotency_key' => 'notif-stock-1-' . uniqid(),
            'status'          => 'completed',
            'items'           => [['product_id' => $product->id, 'qty' => 4]],
            'payment'         => ['method' => 'cash', 'amount' => 40000],
        ])->assertCreated();

        $this->assertSame(4, $product->fresh()->stock_qty);

        // Pemilik mendapat notifikasi stock.low
        $lowStockNotifCount = Notification::where('user_id', $owner->id)
            ->where('type', 'stock.low')
            ->where('data->product_id', $product->id)
            ->count();
        $this->assertSame(1, $lowStockNotifCount);

        // Checkout berikutnya beli 1 unit lagi saat stok sudah 4 (4 <= 5, jadi tidak menembus batas baru)
        $this->postJson('/api/sales', [
            'idempotency_key' => 'notif-stock-2-' . uniqid(),
            'status'          => 'completed',
            'items'           => [['product_id' => $product->id, 'qty' => 1]],
            'payment'         => ['method' => 'cash', 'amount' => 10000],
        ])->assertCreated();

        $this->assertSame(3, $product->fresh()->stock_qty);

        // Notifikasi tidak bertambah
        $newLowStockNotifCount = Notification::where('user_id', $owner->id)
            ->where('type', 'stock.low')
            ->where('data->product_id', $product->id)
            ->count();
        $this->assertSame(1, $newLowStockNotifCount);
    }

    public function test_close_shift_with_difference_notifies_owner_while_zero_difference_does_not(): void
    {
        [$owner, $cashier, $shift, $category, $product] = $this->createFixture();

        Sanctum::actingAs($cashier);

        // 1. Tutup shift dengan selisih != 0 (misal counted 95000, expected 100000 -> difference -5000)
        $this->postJson('/api/shifts/current/close', [
            'counted_cash' => 95000,
            'close_note'   => 'Selisih kurang 5000',
        ])->assertOk();

        // Pemilik mendapat notifikasi cash.difference
        $diffNotif = Notification::where('user_id', $owner->id)
            ->where('type', 'cash.difference')
            ->where('data->shift_id', $shift->id)
            ->first();

        $this->assertNotNull($diffNotif);

        // 2. Buka shift baru dan tutup dengan selisih 0
        $newShiftResponse = $this->postJson('/api/shifts/open', [
            'opening_cash' => 50000,
        ])->assertCreated();
        $newShiftId = $newShiftResponse->json('data.id');

        $this->postJson('/api/shifts/current/close', [
            'counted_cash' => 50000,
            'close_note'   => null,
        ])->assertOk();

        // Tidak ada notifikasi cash.difference untuk shift baru yang selisihnya 0
        $zeroDiffNotifCount = Notification::where('user_id', $owner->id)
            ->where('type', 'cash.difference')
            ->where('data->shift_id', $newShiftId)
            ->count();

        $this->assertSame(0, $zeroDiffNotifCount);
    }

    public function test_read_read_all_unread_count_and_cannot_read_other_users_notification(): void
    {
        [$owner, $cashier] = $this->createFixture();

        $otherOwner = User::factory()->create(['must_change_pin' => false]);

        // Buat 3 notifikasi untuk $owner
        $n1 = Notification::create([
            'business_id' => $owner->business_id,
            'user_id'     => $owner->id,
            'type'        => 'test.notif',
            'title'       => 'Notif 1',
            'body'        => 'Isi notifikasi 1',
            'data'        => ['foo' => 'bar'],
        ]);
        $n2 = Notification::create([
            'business_id' => $owner->business_id,
            'user_id'     => $owner->id,
            'type'        => 'test.notif',
            'title'       => 'Notif 2',
            'body'        => 'Isi notifikasi 2',
        ]);
        $n3 = Notification::create([
            'business_id' => $owner->business_id,
            'user_id'     => $owner->id,
            'type'        => 'test.notif',
            'title'       => 'Notif 3',
            'body'        => 'Isi notifikasi 3',
        ]);

        Sanctum::actingAs($owner);

        // Cek unread-count awal = 3
        $this->getJson('/api/notifications/unread-count')
            ->assertOk()
            ->assertJsonPath('data.count', 3);

        // Cek list notifikasi dengan unread=1
        $listRes = $this->getJson('/api/notifications?unread=1')
            ->assertOk()
            ->assertJsonCount(3, 'data');

        // Urutan terbaru dulu
        $this->assertSame($n3->id, $listRes->json('data.0.id'));

        // Tandai n1 dibaca
        $this->postJson("/api/notifications/{$n1->id}/read")
            ->assertOk()
            ->assertJsonPath('data.id', $n1->id);
        $this->assertNotNull($n1->fresh()->read_at);

        // unread-count berkurang menjadi 2
        $this->getJson('/api/notifications/unread-count')
            ->assertOk()
            ->assertJsonPath('data.count', 2);

        // User lain (otherOwner) mencoba membaca n1 milik $owner -> 404
        Sanctum::actingAs($otherOwner);
        $this->postJson("/api/notifications/{$n1->id}/read")
            ->assertNotFound();

        // Kasir yang di bisnis yang sama juga tidak bisa membaca notifikasi milik owner -> 404
        Sanctum::actingAs($cashier);
        $this->postJson("/api/notifications/{$n1->id}/read")
            ->assertNotFound();

        // Owner kembali dan panggil read-all
        Sanctum::actingAs($owner);
        $this->postJson('/api/notifications/read-all')
            ->assertOk();

        // unread-count menjadi 0
        $this->getJson('/api/notifications/unread-count')
            ->assertOk()
            ->assertJsonPath('data.count', 0);

        // list unread=1 sekarang kosong
        $this->getJson('/api/notifications?unread=1')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }
}
