<?php

namespace Tests\Feature;

use App\Enums\ReturnType;
use App\Models\ApprovalRequest;
use App\Models\Attendance;
use App\Models\Business;
use App\Models\CashierPaySetting;
use App\Models\Sale;
use App\Models\SaleReturn;
use App\Models\Shift;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class EmployeeTest extends TestCase
{
    use RefreshDatabase;

    // ─── 1. Clock-in & Clock-out ────────────────────────────────────────────────

    public function test_cashier_can_clock_in_and_clocking_in_twice_returns_409(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        // Clock in pertama -> 201
        $res = $this->postJson('/api/attendance/clock-in', [
            'note' => 'Hadir pagi',
        ])->assertCreated();

        $res->assertJsonPath('data.note', 'Hadir pagi');
        $this->assertNotNull($res->json('data.clock_in'));
        $this->assertNull($res->json('data.clock_out'));

        // Clock in lagi saat masih terbuka -> 409
        $this->postJson('/api/attendance/clock-in', [
            'note' => 'Coba lagi',
        ])->assertStatus(409);
    }

    public function test_cashier_clock_out_without_open_attendance_returns_409_and_can_clock_out_successfully(): void
    {
        $cashier = User::factory()->cashier()->create(['must_change_pin' => false]);
        Sanctum::actingAs($cashier);

        // Clock-out tanpa ada absensi aktif -> 409
        $this->postJson('/api/attendance/clock-out')->assertStatus(409);

        // Clock-in
        $this->postJson('/api/attendance/clock-in')->assertCreated();

        // Clock-out berhasil
        $res = $this->postJson('/api/attendance/clock-out')->assertOk();
        $this->assertNotNull($res->json('data.clock_out'));
        $this->assertNotNull($res->json('data.duration_minutes'));

        // Clock-out lagi -> 409
        $this->postJson('/api/attendance/clock-out')->assertStatus(409);
    }

    public function test_owner_cannot_clock_in_or_clock_out(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        Sanctum::actingAs($owner);

        // Owner bukan kasir -> 403
        $this->postJson('/api/attendance/clock-in')->assertForbidden();
        $this->postJson('/api/attendance/clock-out')->assertForbidden();
    }

    // ─── 2. List Attendance & Role Filtering ─────────────────────────────────────

    public function test_cashier_sees_only_own_attendance_and_owner_sees_all_with_filter(): void
    {
        $businessA = Business::factory()->create();
        $ownerA = User::factory()->create(['business_id' => $businessA->id, 'must_change_pin' => false]);
        $cashierA1 = User::factory()->cashier()->create(['business_id' => $businessA->id, 'must_change_pin' => false]);
        $cashierA2 = User::factory()->cashier()->create(['business_id' => $businessA->id, 'must_change_pin' => false]);

        $businessB = Business::factory()->create();
        $cashierB = User::factory()->cashier()->create(['business_id' => $businessB->id, 'must_change_pin' => false]);

        Attendance::create([
            'business_id' => $businessA->id,
            'user_id' => $cashierA1->id,
            'clock_in' => Carbon::now()->subHours(4),
            'clock_out' => Carbon::now()->subHours(1),
            'open_lock' => null,
        ]);

        Attendance::create([
            'business_id' => $businessA->id,
            'user_id' => $cashierA2->id,
            'clock_in' => Carbon::now()->subHours(2),
            'clock_out' => null,
            'open_lock' => 1,
        ]);

        Attendance::create([
            'business_id' => $businessB->id,
            'user_id' => $cashierB->id,
            'clock_in' => Carbon::now()->subHours(3),
            'clock_out' => null,
            'open_lock' => 1,
        ]);

        // Kasir A1 hanya melihat miliknya sendiri (meski query user_id kasir A2)
        Sanctum::actingAs($cashierA1);
        $resA1 = $this->getJson("/api/attendance?user_id={$cashierA2->id}")->assertOk();
        $this->assertCount(1, $resA1->json('data'));
        $this->assertSame($cashierA1->id, $resA1->json('data.0.user.id'));

        // Owner A melihat semua kasir di bisnis A
        Sanctum::actingAs($ownerA);
        $resOwner = $this->getJson('/api/attendance')->assertOk();
        $this->assertCount(2, $resOwner->json('data'));

        // Owner A memfilter kasir A1
        $resOwnerFiltered = $this->getJson("/api/attendance?user_id={$cashierA1->id}")->assertOk();
        $this->assertCount(1, $resOwnerFiltered->json('data'));
        $this->assertSame($cashierA1->id, $resOwnerFiltered->json('data.0.user.id'));

        // Owner A memfilter kasir dari bisnis B -> 404
        $this->getJson("/api/attendance?user_id={$cashierB->id}")->assertNotFound();
    }

    // ─── 3. Laporan Absensi ──────────────────────────────────────────────────────

    public function test_attendance_report(): void
    {
        $business = Business::factory()->create();
        $owner = User::factory()->create(['business_id' => $business->id, 'must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create(['business_id' => $business->id, 'must_change_pin' => false]);

        $todayJakarta = Carbon::now('Asia/Jakarta')->startOfDay();
        $yesterdayJakarta = $todayJakarta->copy()->subDay();

        // Absensi hari kemarin (tutup) - 180 menit
        Attendance::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'clock_in' => $yesterdayJakarta->copy()->addHours(8),
            'clock_out' => $yesterdayJakarta->copy()->addHours(11),
            'open_lock' => null,
        ]);

        // Absensi hari ini (tutup) - 120 menit
        Attendance::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'clock_in' => $todayJakarta->copy()->addHours(8),
            'clock_out' => $todayJakarta->copy()->addHours(10),
            'open_lock' => null,
        ]);

        // Absensi hari ini (masih buka)
        Attendance::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'clock_in' => $todayJakarta->copy()->addHours(13),
            'clock_out' => null,
            'open_lock' => 1,
        ]);

        Sanctum::actingAs($owner);
        $from = $yesterdayJakarta->toDateString();
        $to = $todayJakarta->toDateString();

        $res = $this->getJson("/api/reports/attendance?from={$from}&to={$to}")->assertOk();

        $rows = $res->json('data');
        $cashierRow = collect($rows)->firstWhere('user.id', $cashier->id);
        $this->assertNotNull($cashierRow);

        $this->assertSame(2, $cashierRow['days_present']);
        $this->assertSame(300, $cashierRow['total_minutes']); // 180 + 120
        $this->assertSame(1, $cashierRow['open_count']);
    }

    // ─── 4. Laporan Upah & Komisi ────────────────────────────────────────────────

    public function test_commission_calculation_exact_formula(): void
    {
        $business = Business::factory()->create();
        $owner = User::factory()->create(['business_id' => $business->id, 'must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create(['business_id' => $business->id, 'must_change_pin' => false]);

        $baseDate = Carbon::now('Asia/Jakarta')->startOfDay();

        // Pay setting effective sebelum shift dibuka
        CashierPaySetting::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'hourly_rate' => 10000,
            'commission_pct' => 2.0,
            'effective_from' => $baseDate->copy()->addHours(7),
        ]);

        // Shift 3 jam: 08:00 - 11:00
        $shift = Shift::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'opened_at' => $baseDate->copy()->addHours(8),
            'closed_at' => $baseDate->copy()->addHours(11),
            'opening_cash' => 50000,
            'status' => 'closed',
            'open_lock' => null,
        ]);

        // Penjualan terkait shift: omzet 500.000
        Sale::create([
            'business_id' => $business->id,
            'shift_id' => $shift->id,
            'cashier_id' => $cashier->id,
            'invoice_no' => 'INV-001',
            'status' => 'completed',
            'subtotal' => 500000,
            'discount_total' => 0,
            'total' => 500000,
            'cost_total' => 300000,
            'paid_total' => 500000,
            'change_amount' => 0,
            'completed_at' => $baseDate->copy()->addHours(9),
            'idempotency_key' => 'idem-shift-1',
        ]);

        Sanctum::actingAs($owner);
        $dateStr = $baseDate->toDateString();
        $res = $this->getJson("/api/reports/commissions?from={$dateStr}&to={$dateStr}&user_id={$cashier->id}")->assertOk();

        $rows = $res->json('data');
        $cashierData = collect($rows)->firstWhere('user.id', $cashier->id);
        $this->assertNotNull($cashierData);

        // Hand calculation:
        // hours = 3.0
        // wage = 10000 * 3 = 30000
        // commission = round(2.0/100 * 500000) = 10000
        // total_pay = 40000
        $this->assertEquals(3.0, $cashierData['hours']);
        $this->assertSame(500000, $cashierData['omzet']);
        $this->assertSame(30000, $cashierData['wage']);
        $this->assertSame(10000, $cashierData['commission']);
        $this->assertSame(40000, $cashierData['total_pay']);
        $this->assertSame(40000, $res->json('meta.total_pay_all'));
    }

    public function test_shift_hours_capped_at_max_hours(): void
    {
        $business = Business::factory()->create();
        $owner = User::factory()->create(['business_id' => $business->id, 'must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create(['business_id' => $business->id, 'must_change_pin' => false]);

        $baseDate = Carbon::now('Asia/Jakarta')->startOfDay();

        CashierPaySetting::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'hourly_rate' => 10000,
            'commission_pct' => 0.0,
            'effective_from' => $baseDate->copy()->addHours(5),
        ]);

        // Shift 15 jam: 06:00 - 21:00
        Shift::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'opened_at' => $baseDate->copy()->addHours(6),
            'closed_at' => $baseDate->copy()->addHours(21),
            'opening_cash' => 50000,
            'status' => 'closed',
            'open_lock' => null,
        ]);

        Sanctum::actingAs($owner);
        $dateStr = $baseDate->toDateString();
        $res = $this->getJson("/api/reports/commissions?from={$dateStr}&to={$dateStr}")->assertOk();

        $cashierData = collect($res->json('data'))->firstWhere('user.id', $cashier->id);
        // Jam kerja dibatasi 12.0
        $this->assertEquals(12.0, $cashierData['hours']);
        $this->assertSame(120000, $cashierData['wage']);
        $this->assertSame(120000, $cashierData['total_pay']);
    }

    public function test_rate_change_after_opened_at_does_not_affect_old_shift(): void
    {
        $business = Business::factory()->create();
        $owner = User::factory()->create(['business_id' => $business->id, 'must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create(['business_id' => $business->id, 'must_change_pin' => false]);

        $baseDate = Carbon::now('Asia/Jakarta')->startOfDay();

        // Setting lama: 10.000 / jam
        CashierPaySetting::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'hourly_rate' => 10000,
            'commission_pct' => 0.0,
            'effective_from' => $baseDate->copy()->addHours(6),
        ]);

        // Shift dibuka 08:00, tutup 10:00 (2 jam)
        Shift::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'opened_at' => $baseDate->copy()->addHours(8),
            'closed_at' => $baseDate->copy()->addHours(10),
            'opening_cash' => 50000,
            'status' => 'closed',
            'open_lock' => null,
        ]);

        // Setting baru dibuat efektif jam 12:00 (setelah shift dibuka): 25.000 / jam
        CashierPaySetting::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'hourly_rate' => 25000,
            'commission_pct' => 0.0,
            'effective_from' => $baseDate->copy()->addHours(12),
        ]);

        Sanctum::actingAs($owner);
        $dateStr = $baseDate->toDateString();
        $res = $this->getJson("/api/reports/commissions?from={$dateStr}&to={$dateStr}")->assertOk();

        $cashierData = collect($res->json('data'))->firstWhere('user.id', $cashier->id);
        // Tetap menggunakan rate lama 10.000, bukan 25.000
        $this->assertSame(20000, $cashierData['wage']);
        $this->assertSame(10000, $cashierData['rows'][0]['hourly_rate']);
    }

    public function test_no_pay_setting_returns_zero_and_flag_true(): void
    {
        $business = Business::factory()->create();
        $owner = User::factory()->create(['business_id' => $business->id, 'must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create(['business_id' => $business->id, 'must_change_pin' => false]);

        $baseDate = Carbon::now('Asia/Jakarta')->startOfDay();

        // Shift tanpa ada cashier_pay_settings
        Shift::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'opened_at' => $baseDate->copy()->addHours(8),
            'closed_at' => $baseDate->copy()->addHours(12),
            'opening_cash' => 50000,
            'status' => 'closed',
            'open_lock' => null,
        ]);

        Sanctum::actingAs($owner);
        $dateStr = $baseDate->toDateString();
        $res = $this->getJson("/api/reports/commissions?from={$dateStr}&to={$dateStr}")->assertOk();

        $cashierData = collect($res->json('data'))->firstWhere('user.id', $cashier->id);
        $this->assertSame(0, $cashierData['wage']);
        $this->assertSame(0, $cashierData['commission']);
        $this->assertSame(0, $cashierData['total_pay']);
        $this->assertTrue($cashierData['rows'][0]['no_pay_setting']);
    }

    public function test_refund_reduces_omzet_for_commission(): void
    {
        $business = Business::factory()->create();
        $owner = User::factory()->create(['business_id' => $business->id, 'must_change_pin' => false]);
        $cashier = User::factory()->cashier()->create(['business_id' => $business->id, 'must_change_pin' => false]);

        $baseDate = Carbon::now('Asia/Jakarta')->startOfDay();

        CashierPaySetting::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'hourly_rate' => 0,
            'commission_pct' => 2.0,
            'effective_from' => $baseDate->copy()->addHours(5),
        ]);

        $shift = Shift::create([
            'business_id' => $business->id,
            'user_id' => $cashier->id,
            'opened_at' => $baseDate->copy()->addHours(8),
            'closed_at' => $baseDate->copy()->addHours(11),
            'opening_cash' => 50000,
            'status' => 'closed',
            'open_lock' => null,
        ]);

        $sale = Sale::create([
            'business_id' => $business->id,
            'shift_id' => $shift->id,
            'cashier_id' => $cashier->id,
            'invoice_no' => 'INV-REF-1',
            'status' => 'completed',
            'subtotal' => 500000,
            'discount_total' => 0,
            'total' => 500000,
            'cost_total' => 300000,
            'paid_total' => 500000,
            'change_amount' => 0,
            'completed_at' => $baseDate->copy()->addHours(9),
            'idempotency_key' => 'idem-ref-1',
        ]);

        $approval = ApprovalRequest::forceCreate([
            'business_id' => $business->id,
            'type' => ReturnType::Refund,
            'requested_by' => $cashier->id,
            'status' => 'approved',
            'subject_type' => $sale->getMorphClass(),
            'subject_id' => $sale->id,
            'payload' => [],
            'decided_by' => $owner->id,
            'decided_at' => $baseDate->copy()->addHours(10),
        ]);

        SaleReturn::forceCreate([
            'business_id' => $business->id,
            'sale_id' => $sale->id,
            'approval_request_id' => $approval->id,
            'type' => ReturnType::Refund,
            'reason' => 'Refund barang rusak',
            'refund_amount' => 100000,
            'refund_method' => 'cash',
        ]);

        Sanctum::actingAs($owner);
        $dateStr = $baseDate->toDateString();
        $res = $this->getJson("/api/reports/commissions?from={$dateStr}&to={$dateStr}")->assertOk();

        $cashierData = collect($res->json('data'))->firstWhere('user.id', $cashier->id);
        // Omzet = 500.000 - 100.000 = 400.000
        // Commission = 2% * 400.000 = 8.000
        $this->assertSame(400000, $cashierData['omzet']);
        $this->assertSame(8000, $cashierData['commission']);
        $this->assertSame(8000, $cashierData['total_pay']);
    }

    // ─── 5. Isolasi Bisnis & Otorisasi ──────────────────────────────────────────

    public function test_business_isolation_and_cashier_forbidden_for_reports(): void
    {
        $businessA = Business::factory()->create();
        $ownerA = User::factory()->create(['business_id' => $businessA->id, 'must_change_pin' => false]);
        $cashierA = User::factory()->cashier()->create(['business_id' => $businessA->id, 'must_change_pin' => false]);

        $businessB = Business::factory()->create();
        $cashierB = User::factory()->cashier()->create(['business_id' => $businessB->id, 'must_change_pin' => false]);

        $baseDate = Carbon::now('Asia/Jakarta')->startOfDay();

        // Absensi dan shift milik Bisnis B
        Attendance::create([
            'business_id' => $businessB->id,
            'user_id' => $cashierB->id,
            'clock_in' => $baseDate->copy()->addHours(8),
            'clock_out' => $baseDate->copy()->addHours(12),
            'open_lock' => null,
        ]);

        Shift::create([
            'business_id' => $businessB->id,
            'user_id' => $cashierB->id,
            'opened_at' => $baseDate->copy()->addHours(8),
            'closed_at' => $baseDate->copy()->addHours(12),
            'opening_cash' => 50000,
            'status' => 'closed',
            'open_lock' => null,
        ]);

        // Owner A tidak melihat absensi dan komisi Bisnis B
        Sanctum::actingAs($ownerA);
        $dateStr = $baseDate->toDateString();

        $attRes = $this->getJson("/api/reports/attendance?from={$dateStr}&to={$dateStr}")->assertOk();
        $this->assertEmpty(collect($attRes->json('data'))->where('user.id', $cashierB->id));

        $commRes = $this->getJson("/api/reports/commissions?from={$dateStr}&to={$dateStr}")->assertOk();
        $this->assertEmpty(collect($commRes->json('data'))->where('user.id', $cashierB->id));

        // Kasir dilarang mengakses kedua laporan -> 403
        Sanctum::actingAs($cashierA);
        $this->getJson("/api/reports/attendance?from={$dateStr}&to={$dateStr}")->assertForbidden();
        $this->getJson("/api/reports/commissions?from={$dateStr}&to={$dateStr}")->assertForbidden();
    }

    public function test_date_range_greater_than_366_days_returns_422(): void
    {
        $owner = User::factory()->create(['must_change_pin' => false]);
        Sanctum::actingAs($owner);

        $from = '2024-01-01';
        $to = '2025-02-01'; // 397 hari

        $this->getJson("/api/reports/attendance?from={$from}&to={$to}")->assertStatus(422);
        $this->getJson("/api/reports/commissions?from={$from}&to={$to}")->assertStatus(422);
    }

    public function test_cashier_get_attendance_without_and_with_empty_user_id_returns_only_own_records(): void
    {
        $business = Business::factory()->create();
        $cashierA = User::factory()->cashier()->create([
            'business_id' => $business->id,
            'must_change_pin' => false,
        ]);
        $cashierB = User::factory()->cashier()->create([
            'business_id' => $business->id,
            'must_change_pin' => false,
        ]);

        Attendance::create([
            'business_id' => $business->id,
            'user_id' => $cashierA->id,
            'clock_in' => Carbon::now('Asia/Jakarta')->subHours(2),
        ]);
        Attendance::create([
            'business_id' => $business->id,
            'user_id' => $cashierB->id,
            'clock_in' => Carbon::now('Asia/Jakarta')->subHour(),
        ]);

        Sanctum::actingAs($cashierA);

        foreach ([
            '/api/attendance?page=1',
            '/api/attendance?page=1&user_id',
            "/api/attendance?page=1&user_id={$cashierB->id}",
        ] as $uri) {
            $res = $this->getJson($uri)->assertOk();
            $items = $res->json('data');
            $this->assertCount(1, $items);
            $this->assertSame($cashierA->id, $items[0]['user']['id']);
        }
    }

    public function test_owner_get_attendance_filters_by_valid_user_id(): void
    {
        $business = Business::factory()->create();
        $owner = User::factory()->create([
            'business_id' => $business->id,
            'must_change_pin' => false,
        ]);
        $cashierA = User::factory()->cashier()->create([
            'business_id' => $business->id,
            'must_change_pin' => false,
        ]);
        $cashierB = User::factory()->cashier()->create([
            'business_id' => $business->id,
            'must_change_pin' => false,
        ]);

        Attendance::create([
            'business_id' => $business->id,
            'user_id' => $cashierA->id,
            'clock_in' => Carbon::now('Asia/Jakarta')->subHours(2),
        ]);
        Attendance::create([
            'business_id' => $business->id,
            'user_id' => $cashierB->id,
            'clock_in' => Carbon::now('Asia/Jakarta')->subHour(),
        ]);

        Sanctum::actingAs($owner);

        $res = $this->getJson("/api/attendance?page=1&user_id={$cashierB->id}")->assertOk();
        $items = $res->json('data');
        $this->assertCount(1, $items);
        $this->assertSame($cashierB->id, $items[0]['user']['id']);
    }
}
