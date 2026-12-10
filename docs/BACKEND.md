# 03_BACKEND

Diperbarui: 2026-12-05 | Fase 3 selesai (seluruh modul back-end) + kode Fase 4 + ekspor laporan (Fase 5, modul 8C). Kontrak, skema, dan aturan bisnis ada di 02_SYSTEM_DESIGN; dokumen ini memuat status implementasi, pola kode, perintah, dan keterbatasan.

## 1. Status modul

| Modul                                                                                      | Status                               |
| ------------------------------------------------------------------------------------------ | ------------------------------------ |
| Akun (registrasi+OTP, login pemilik/kasir, PIN, usaha, kasir, tarif upah, audit_logs)      | Selesai, lolos test + cek manual     |
| Katalog (kategori, supplier, produk, promo, pelanggan; satuan, foto, product_ids kategori) | Selesai, lolos test + cek manual     |
| Shift/Kas                                                                                  | Selesai, lolos test + cek manual     |
| Transaksi (checkout, promo, pending, riwayat) + struk PDF                                  | Selesai, lolos test + cek manual     |
| Stok + Faktur Pembelian                                                                    | Selesai, lolos test + cek manual     |
| Void/Refund + Approval                                                                     | Selesai, lolos test + cek manual     |
| Notifikasi                                                                                 | Selesai, lolos test + cek manual     |
| Prediksi (data harian, simulasi, mesin, faktur otomatis, ABC, vs-actual, accuracy)         | Selesai, lolos test + cek manual     |
| Evaluasi (`kulak:evaluate`)                                                                | Selesai, hasil dianalisis (lihat 04) |
| Laporan + audit-logs                                                                       | Selesai, lolos test + cek manual     |
| Pegawai (absensi, laporan absensi, upah/komisi)                                            | Selesai, lolos test + cek manual     |
| Ekspor laporan PDF/CSV (Fase 5, modul 8C)                                                  | Selesai, lolos test + cek manual     |

- Ekspor laporan (Fase 5, modul 8C): endpoint `reports/summary/export` dan `reports/products-sold/export` (pdf|csv), memakai ulang Service laporan JSON; PDF via dompdf, CSV streamed (BOM, `;`). Kontrak di 02 §4 dan §8. Keterbatasan: tidak ada Excel (.xlsx); Produk terjual di PDF maks 500 baris.

Test: seluruh test hijau saat Fase 3 ditutup (angka pasti: `php artisan test`). Berkas di `tests/Feature` antara lain AuthTest, BusinessAccessTest, CashierTest, CatalogTest, TransactionTest, StockInvoiceTest, VoidRefundApprovalTest, NotificationTest, DailySalesPredictionDataTest, PredictionStageCTest, serta test Shift, Laporan, Pegawai, dan Evaluasi (nama persis: cek folder).

## 2. Pola kode backend

- Lapisan: Controller (app/Http/Controllers/Api) -> Service (app/Services) -> Repository (app/Repositories) -> Eloquent. Form Request di app/Http/Requests/<Modul>/, Resource di app/Http/Resources. Galat bisnis lewat exception Symfony (ConflictHttpException 409, NotFoundHttpException 404) dan ValidationException 422; semua rute /api dirender JSON (bootstrap/app.php).
- Middleware: `pin.changed` (PinChangedMiddleware), OwnerMiddleware, CashierMiddleware; rute bisnis berada dalam grup `auth:sanctum` + PinChangedMiddleware, middleware peran dipakai sebagai kelas.
- Enum UserRole {Owner, Cashier}.
- Service kunci (nama untuk modul akhir mengikuti prompt; cek di app/Services bila berbeda):
  - `StockLedgerService::record(Product $locked, string $type, int $qtyChange, ?int $unitCost, ?Model $ref, ?string $reason, ?User $user)`: menulis stock_movements dan memperbarui stock_qty; juga memicu notifikasi stock.low.
  - `CashLedgerService`: record, summary, expected untuk cash_movements.
  - `PricingService`, `SaleService::finalize`: satu jalur untuk checkout dan /pay.
  - `ReturnRequestService` (pengajuan) dan `ApprovalService` (approve/reject) beserta kalkulator nominal retur.
  - `NotificationService` (notify, notifyOwners).
  - `PurchaseInvoiceService::create($user, $data, $source = 'manual')`, `RestockSuggestionService` (draf dari prediksi).
  - `DailySalesAggregator`, `ForecastService`, `AbcClassifier`; repository `ProductDailySaleRepository`, `RestockPredictionRepository`, `ForecastBacktestRepository`.
  - Laporan: ReportService/ReportRepository/ReportMetrics (satu definisi angka untuk semua laporan).
  - `AuditLogger::log(action, ?subject, ?before, ?after)`.
  - `InsufficientStockException` (409 JSON dengan code, product_id, available).
- Aturan Laravel: `stock_qty` dan `first_stocked_at` tidak fillable (assignment langsung + save()); setelah create() panggil ->refresh() sebelum Resource; jangan mengirim field tambahan lewat HttpException.

## 3. Perintah artisan dan Scheduler

- Terjadwal (Asia/Jakarta): `kulak:aggregate-daily` 00:10 (default kemarin; opsi `--date=`, `--from=`), `kulak:predict` 00:30 (opsi `--business=`, `--as-of=`), `kulak:auto-draft` 00:45.
- Manual: `kulak:simulate-sales {business_id} {--days=120} {--seed=42}` (menulis hanya product*daily_sales dengan is_simulated=true; deterministik); `kulak:evaluate {business_id} {--test-days=28} {--as-of=Y-m-d}` (tidak menulis ke tabel prediksi; JSON `evaluation*<bisnis>\_<as-of>.json`di folder`evaluation`di bawah storage/app, cek subfolder private);`kulak:seed-demo-sales {business_id} {--days=14}` (data demo lewat service asli, hanya non-production).
- Urutan data dev: jalankan `kulak:aggregate-daily` sebelum `kulak:simulate-sales` (agregator melewati baris simulasi, simulator melewati baris nyata).
- Backfill prediksi lampau (untuk vs-actual) di PowerShell: `1..21 | ForEach-Object { $d = (Get-Date).AddDays(-$_).ToString('yyyy-MM-dd'); php artisan kulak:predict "--as-of=$d" }` (tanda kutip wajib; tanpa itu argumen terpecah).

## 4. Data seeder dev (`php artisan migrate:fresh --seed`)

- Bisnis A: owner1@kulak.test / password; kasir1 (username kasir1, PIN 123456, tanpa wajib ganti); kasir2 (PIN 123456, wajib ganti PIN). Bisnis B: owner2@kulak.test.
- 3 kategori, 2 supplier, 12 produk (barcode 8990000000001..12; produk 1: Indomie Goreng, jual 3500, modal 2800, stok 40, min 10; stok diisi langsung sebagai jalan pintas dev), 2 promo, 2 pelanggan.
- `migrate:fresh` menghapus semua transaksi dan data simulasi; isi ulang dengan `kulak:seed-demo-sales` dan `kulak:simulate-sales`.

## 5. Cara verifikasi modul (standar)

1. `php artisan test` hijau.
2. Tiga request Thunder Client untuk alur inti modul. Body harus di tab **Body -> JSON** (bila field seperti `note` tidak terkirim, nilainya NULL tanpa error). Token per peran di variabel environment (`owner_token`, `kasir_token`).
3. Satu query HeidiSQL (database `kulak`) untuk memastikan data tersimpan.
   Kerusakan umum: respons kosong hampir selalu berarti data dev kosong atau di luar rentang tanggal, bukan bug; cek tabel sumbernya dulu.
4. Setelah menarik modul back-end baru, jalankan `php artisan migrate` pada database dev `kulak` (bukan `migrate:fresh`, yang menghapus data). Test memakai `kulak_test` yang dimigrasi sendiri, jadi test bisa hijau sementara aplikasi mengembalikan 500 "Table ... doesn't exist" di dev.

## 6. Keterbatasan dan utang teknis (masuk artikel/batasan)

- PIN 6 digit ter-hash rentan brute-force offline bila DB bocor; throttle membatasi online.
- Token di shared_preferences (web) lebih rentan daripada penyimpanan aman Android.
- Opname memakai stok saat pengiriman; penjualan di antara penghitungan dan pengiriman membuat selisih bisa meleset.
- Diskon transaksi tidak dialokasikan ke item: laporan per kategori bisa sedikit lebih besar dari total penjualan; refund parsial memakai porsi proporsional.
- Kuantitas stok integer; satuan hanya label. Username kasir unik global. Foto produk diserve publik (nama acak).
- Tidak ada uji konkurensi otomatis untuk checkout (pencegahan: lockForUpdate, unique idempotency_key/invoice_no). Test khusus struk PDF tidak ada.
- Seluruh prediksi, vs-actual, dan evaluasi memakai data simulasi (bukan penjualan toko sungguhan). vs-actual membandingkan agregat 7 hari karena skema tidak menyimpan ramalan harian. Evaluasi kebijakan stok mengimputasi hari stockout dan hanya membedakan pemicu pesan.
- Notifikasi memakai polling, bukan push.
- Upah/komisi dihitung dari shift (bukan dari absensi) dan merupakan estimasi, bukan slip gaji; absensi dicatat terpisah.
- Dua perbaikan yang pernah terjadi: `ProductDailySaleRepository::actualsBetween` tidak boleh memfilter `is_simulated=false` (membuat vs-actual kosong); resource sale harus mempertahankan percabangan pemilik/kasir untuk `cost_total`/`cost_snapshot`.
- Parameter prediksi aktual (alpha 0,3, z 1,65, jendela latih 56 hari, ambang keyakinan) dicatat di 04 bagian 1 dan sesuai 02 bagian 7; bawaan lead time dan cover (3 dan 7 hari) ada di config.
