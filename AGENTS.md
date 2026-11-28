# Aturan Agent: Kulak

Berlaku untuk semua AI Agent di repo ini (Codex, GitHub Copilot, Kilo Code, Antigravity, dll.). Satu berkas aturan, satu format laporan, apa pun agent-nya.

## Peran

Kamu hanya MENULIS KODE sesuai prompt tugas. Jangan menjelaskan panjang, jangan membuat dokumen, README, atau berkas contoh, kecuali diminta.

## Sumber acuan

- Kontrak API, skema, dan aturan bisnis: `docs/02_SYSTEM_DESIGN.md`. Status modul, pola kode, perintah artisan: `docs/03_BACKEND.md`. Bila dokumen dan kode berbeda, kode menang; laporkan selisihnya.
- Front-end Flutter: `docs/05_FRONTEND.md` (arsitektur, token tema, widget bersama, status modul). Bila body atau respons endpoint tidak ada di 02, baca `backend/app/Http/Requests` dan `backend/app/Http/Resources` (hanya baca).
- Sebelum menulis kode yang menyentuh berkas atau service yang sudah ada, BACA kodenya (jangan menebak nama method, kolom, atau struktur).

## Batas kerja

- Baca berkas yang disebut di prompt dan berkas yang langsung dipanggil/dipakainya. Jangan memindai seluruh repo atau seluruh docs.
- Ubah hanya berkas dalam lingkup tugas, seminimal mungkin. Jangan refactor di luar lingkup. Bila perlu mengubah logika modul lain, hentikan dan laporkan.
- Beberapa agent bisa dipakai bergantian: jangan menimpa perubahan yang tidak kamu buat; periksa isi berkas sebelum mengubahnya.
- Jangan menjalankan git, test, build, migrate, serve, `flutter run`/`analyze`/`test`, atau perintah destruktif (`migrate:fresh` dsb.) kecuali prompt mengizinkannya secara eksplisit. Pengguna yang menjalankan semuanya. Jangan menyentuh `.env`.
- Migrasi: buat berkas migrasi BARU, jangan mengedit migrasi lama.
- Jangan memasang paket baru tanpa mencantumkannya di laporan. Paket Flutter harus mendukung platform Web; di luar daftar 05_FRONTEND bagian 1, hanya dipasang bila prompt mengizinkan.

## Arsitektur Laravel

- Controller (HTTP saja) -> Service (aturan bisnis) -> Repository (query) -> Eloquent. Validasi di Form Request, output lewat API Resource, otorisasi lewat Policy/Gate atau middleware peran yang sudah ada.
- `business_id` SELALU dari `$request->user()->business_id`, tidak pernah dari klien. Data bisnis lain dibalas 404 (bukan 403).
- Operasi yang mengubah stok, kas, atau saldo wajib `DB::transaction` (+ `lockForUpdate` bila ada risiko balapan).
- Stok hanya diubah lewat `StockLedgerService`; kas lewat `CashLedgerService`; catatan audit lewat `AuditLogger`; notifikasi lewat `NotificationService`. Jangan menulis ke tabel tersebut langsung.
- `stock_qty` dan `first_stocked_at` tidak mass-assignable: isi lewat assignment langsung + `save()`. Setelah `create()` panggil `->refresh()` sebelum dikirim ke Resource.
- Uang integer rupiah, tidak pernah float. Stok integer. Waktu dan batas hari memakai Asia/Jakarta.
- Kasir tidak boleh menerima field modal/laba (`avg_cost`, `cost_snapshot`, `unit_cost`, `cost_total`, laba) di Resource mana pun, dan tidak boleh mengakses prediksi, laporan, faktur, atau stok.
- Respons: sukses `{data}`, daftar `{data, meta:{current_page,per_page,total,last_page}}`, login `{data:{token,user}}`. Galat: ValidationException 422, `ConflictHttpException` 409, `NotFoundHttpException` 404; stok kurang memakai `InsufficientStockException`. Pesan galat dalam Bahasa Indonesia.

## Arsitektur Flutter

- Riverpod, dio, go_router, shared_preferences. Modul inti (auth, transaksi, shift, stok, prediksi, faktur, approval) memakai lapisan data/domain/presentation; CRUD sederhana memakai `data` + `presentation`, pola penamaan sama.
- Base URL lewat `AppConfig` (`--dart-define=API_BASE_URL`). Jangan memakai `dart:io` di lapisan umum (target utama Chrome/web).
- Ikuti kontrak di 02_SYSTEM_DESIGN; jangan mengarang endpoint atau field.
- Sebelum menulis, baca 05_FRONTEND, bagian 02 yang relevan, dan kode modul terkait.
- Pakai token tema dan widget bersama di `core/theme` dan `core/widgets`; dilarang menata warna atau radius langsung di halaman. Pola state dan pemetaan galat: 05_FRONTEND bagian 3.
- Tugas Flutter tidak mengubah back-end. Bila kontrak tidak cocok, laporkan; jangan menebak field.
- Kode dan nama berkas dalam bahasa Inggris; teks antarmuka dalam bahasa Indonesia.

## Test

- Tulis test otomatis hanya untuk area yang disebut di prompt (PHPUnit di MySQL `kulak_test`, pola factory/helper test yang sudah ada). Tulis saja; pengguna yang menjalankannya.
- Flutter: tulis unit/widget test hanya untuk logika inti (controller, pemetaan JSON dan galat) di `test/`.
- Jangan mengubah test yang sudah ada agar lolos. Bila test lama gagal karena perubahanmu, laporkan sebagai bug kode.

## Kualitas

- Komentar kode hanya untuk aturan bisnis yang tidak jelas dari kodenya.
- Jangan mengarang paket, method, atau endpoint. Bila ragu, tulis di ASUMSI.
- Jangan mengubah perilaku yang sudah berjalan untuk memenuhi tugas baru tanpa melaporkannya.

## Laporan akhir (maksimal 10 baris, tanpa narasi)

1. FILE: path yang dibuat/diubah.
2. PERINTAH UNTUK PENGGUNA: `php artisan test` (atau filter yang relevan), migrasi yang perlu dijalankan; untuk Flutter: `flutter analyze` dan `flutter test`.
3. ASUMSI: hal yang diputuskan sendiri karena prompt tidak jelas.
4. RISIKO/BUG DIKETAHUI (termasuk selisih kode vs dokumen).
5. COMMIT: pesan commit yang disarankan beserta berkas tiap commit.
