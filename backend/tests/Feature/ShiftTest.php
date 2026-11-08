<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\CashMovement;
use App\Models\Shift;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ShiftTest extends TestCase
{
    use RefreshDatabase;

    // ─── 1. Open Shift ──────────────────────────────────────────────────────────

    public function test_cashier_can_open_shift_and_opening_twice_returns_409(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        // Buka shift pertama -> 201
        $res = $this->postJson('/api/shifts/open', [
            'opening_cash' => 100000,
        ])->assertCreated();

        $this->assertSame(100000, $res->json('data.opening_cash'));
        $this->assertSame('open', $res->json('data.status'));

        // Coba buka shift lagi saat masih ada shift open -> 409
        $this->postJson('/api/shifts/open', [
            'opening_cash' => 50000,
        ])->assertStatus(409);
    }

    public function test_cashier_can_open_new_shift_after_closing_previous(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        // Buka shift
        $this->postJson('/api/shifts/open', ['opening_cash' => 100000])->assertCreated();

        // Tutup shift
        $this->postJson('/api/shifts/current/close', [
            'counted_cash' => 100000,
            'close_note'   => null,
        ])->assertOk();

        // Buka shift baru lagi -> 201 OK
        $this->postJson('/api/shifts/open', ['opening_cash' => 150000])->assertCreated();
        $this->assertSame(2, Shift::where('user_id', $cashier->id)->count());
    }

    public function test_owner_cannot_open_shift(): void
    {
        $owner = User::factory()->create();
        Sanctum::actingAs($owner);

        // Owner akses endpoint kasir -> 403
        $this->postJson('/api/shifts/open', [
            'opening_cash' => 100000,
        ])->assertForbidden();
    }

    // ─── 2. Hitung Expected & Selisih Kas ────────────────────────────────────────

    public function test_calculate_expected_cash_and_difference_with_sales_in_out_refund(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        $shift = Shift::create([
            'business_id'  => $cashier->business_id,
            'user_id'      => $cashier->id,
            'opened_at'    => now(),
            'opening_cash' => 100000,
            'status'       => 'open',
            'open_lock'    => 1,
        ]);

        // Sisipkan mutasi langsung: sale 50000, in 20000, out 10000, refund 5000
        // Expected = 100000 + 50000 + 20000 - 10000 - 5000 = 155000
        CashMovement::create([
            'business_id' => $shift->business_id,
            'shift_id'    => $shift->id,
            'type'        => 'sale',
            'amount'      => 50000,
        ]);
        CashMovement::create([
            'business_id' => $shift->business_id,
            'shift_id'    => $shift->id,
            'type'        => 'in',
            'amount'      => 20000,
            'reason'      => 'Tambah uang kembalian',
        ]);
        CashMovement::create([
            'business_id' => $shift->business_id,
            'shift_id'    => $shift->id,
            'type'        => 'out',
            'amount'      => 10000,
            'reason'      => 'Beli sabun pembersih',
        ]);
        CashMovement::create([
            'business_id' => $shift->business_id,
            'shift_id'    => $shift->id,
            'type'        => 'refund',
            'amount'      => 5000,
            'reason'      => 'Refund barang rusak',
        ]);

        // Kasir tutup shift dengan uang fisik 150000 (selisih -5000)
        // Tanpa close_note -> 422
        $this->postJson('/api/shifts/current/close', [
            'counted_cash' => 150000,
            'close_note'   => '',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('close_note');

        // Dengan close_note -> 200 OK
        $res = $this->postJson('/api/shifts/current/close', [
            'counted_cash' => 150000,
            'close_note'   => 'Selisih kurang 5000 karena salah kembalian',
        ])->assertOk();

        $res->assertJsonPath('data.expected_cash', 155000);
        $res->assertJsonPath('data.counted_cash', 150000);
        $res->assertJsonPath('data.difference', -5000);
    }

    public function test_closing_with_zero_difference_does_not_require_note(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        Shift::create([
            'business_id'  => $cashier->business_id,
            'user_id'      => $cashier->id,
            'opened_at'    => now(),
            'opening_cash' => 100000,
            'status'       => 'open',
            'open_lock'    => 1,
        ]);

        // Selisih 0 tanpa close_note -> 200 OK
        $res = $this->postJson('/api/shifts/current/close', [
            'counted_cash' => 100000,
        ])->assertOk();

        $res->assertJsonPath('data.difference', 0);
        $this->assertSame('closed', $res->json('data.status'));
    }

    // ─── 3. Cash Movement Validasi Saldo & Shift Aktif ──────────────────────────

    public function test_cash_out_exceeding_balance_returns_422(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        Shift::create([
            'business_id'  => $cashier->business_id,
            'user_id'      => $cashier->id,
            'opened_at'    => now(),
            'opening_cash' => 50000,
            'status'       => 'open',
            'open_lock'    => 1,
        ]);

        // Saldo kas hanya 50000, minta tarik 60000 -> 422
        $this->postJson('/api/cash-movements', [
            'type'   => 'out',
            'amount' => 60000,
            'reason' => 'Tarik tunai berlebih',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('amount');
    }

    public function test_cash_movement_without_open_shift_returns_409(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        // Belum buka shift -> 409
        $this->postJson('/api/cash-movements', [
            'type'   => 'in',
            'amount' => 20000,
            'reason' => 'Kas masuk tanpa shift',
        ])->assertStatus(409);
    }

    // ─── 4. Blind Close (Kasir vs Owner Saat Open & Closed) ──────────────────────

    public function test_blind_close_rules_for_cashier_and_owner(): void
    {
        $owner = User::factory()->create();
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

        CashMovement::create([
            'business_id' => $owner->business_id,
            'shift_id'    => $shift->id,
            'type'        => 'sale',
            'amount'      => 50000,
        ]);

        // 1. Kasir cek GET /shifts/current saat open -> TIDAK ada expected_cash & difference
        Sanctum::actingAs($cashier);
        $cashierRes = $this->getJson('/api/shifts/current')->assertOk();
        $this->assertArrayNotHasKey('expected_cash', $cashierRes->json('data'));
        $this->assertArrayNotHasKey('difference', $cashierRes->json('data'));

        // 2. Owner cek GET /shifts/{id} saat open -> ADA expected_cash
        Sanctum::actingAs($owner);
        $ownerRes = $this->getJson("/api/shifts/{$shift->id}")->assertOk();
        $this->assertArrayHasKey('expected_cash', $ownerRes->json('data'));
        $this->assertSame(150000, $ownerRes->json('data.expected_cash'));

        // 3. Setelah shift ditutup -> Kasir maupun Owner keduanya mendapat expected_cash, counted_cash, difference
        Sanctum::actingAs($cashier);
        $this->postJson('/api/shifts/current/close', [
            'counted_cash' => 150000,
        ])->assertOk();

        // Cek kembali oleh kasir pada detail shift
        $closedCashierRes = $this->getJson("/api/shifts/{$shift->id}")->assertOk();
        $this->assertSame(150000, $closedCashierRes->json('data.expected_cash'));
        $this->assertSame(150000, $closedCashierRes->json('data.counted_cash'));
        $this->assertSame(0, $closedCashierRes->json('data.difference'));

        // Cek kembali oleh owner pada detail shift
        Sanctum::actingAs($owner);
        $closedOwnerRes = $this->getJson("/api/shifts/{$shift->id}")->assertOk();
        $this->assertSame(150000, $closedOwnerRes->json('data.expected_cash'));
        $this->assertSame(150000, $closedOwnerRes->json('data.counted_cash'));
        $this->assertSame(0, $closedOwnerRes->json('data.difference'));
    }

    // ─── 5. Force Close (Owner Only & Validasi) ──────────────────────────────────

    public function test_force_close_validations_audit_log_and_non_open_rejection(): void
    {
        $owner = User::factory()->create();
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

        Sanctum::actingAs($owner);

        // Force close tanpa close_note -> 422
        $this->postJson("/api/shifts/{$shift->id}/force-close", [
            'counted_cash' => 100000,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('close_note');

        // Force close sukses -> status force_closed, open_lock null, catat audit log
        $this->postJson("/api/shifts/{$shift->id}/force-close", [
            'close_note'   => 'Kasir pulang darurat',
            'counted_cash' => 95000,
        ])->assertOk()->assertJsonPath('data.status', 'force_closed');

        $this->assertNull($shift->fresh()->open_lock);
        $this->assertSame('force_closed', $shift->fresh()->status);
        $this->assertSame(-5000, $shift->fresh()->difference);

        // Verifikasi audit log
        $log = AuditLog::where('action', 'shift.force_close')->latest()->first();
        $this->assertNotNull($log);
        $this->assertSame($shift->id, $log->subject_id);
        $this->assertSame('force_closed', $log->after['status']);

        // Mencoba force-close shift yang sudah tidak open -> 409
        $this->postJson("/api/shifts/{$shift->id}/force-close", [
            'close_note' => 'Coba lagi',
        ])->assertStatus(409);
    }

    // ─── 6. Isolasi Multi-Tenant & Antar Kasir ───────────────────────────────────

    public function test_shift_isolation_between_businesses_and_cashiers(): void
    {
        $ownerA = User::factory()->create();
        $cashierA1 = User::factory()->cashier()->create(['business_id' => $ownerA->business_id, 'must_change_pin' => false]);
        $cashierA2 = User::factory()->cashier()->create(['business_id' => $ownerA->business_id, 'must_change_pin' => false]);

        $ownerB = User::factory()->create();
        $cashierB = User::factory()->cashier()->create(['business_id' => $ownerB->business_id, 'must_change_pin' => false]);

        $shiftA1 = Shift::create([
            'business_id'  => $ownerA->business_id,
            'user_id'      => $cashierA1->id,
            'opened_at'    => now(),
            'opening_cash' => 50000,
            'status'       => 'open',
            'open_lock'    => 1,
        ]);

        $shiftB = Shift::create([
            'business_id'  => $ownerB->business_id,
            'user_id'      => $cashierB->id,
            'opened_at'    => now(),
            'opening_cash' => 50000,
            'status'       => 'open',
            'open_lock'    => 1,
        ]);

        // Kasir A2 mengakses shift milik Kasir A1 -> 404
        Sanctum::actingAs($cashierA2);
        $this->getJson("/api/shifts/{$shiftA1->id}")->assertNotFound();

        // Kasir A1 mengakses shift milik Bisnis B -> 404
        Sanctum::actingAs($cashierA1);
        $this->getJson("/api/shifts/{$shiftB->id}")->assertNotFound();

        // Owner A mengakses shift milik Bisnis B -> 404
        Sanctum::actingAs($ownerA);
        $this->getJson("/api/shifts/{$shiftB->id}")->assertNotFound();
        $this->postJson("/api/shifts/{$shiftB->id}/force-close", ['close_note' => 'Bajak'])->assertNotFound();
    }
}
