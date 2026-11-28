# 01_FOUNDATION

Diperbarui: 2026-11-28 | Fondasi (Fase 1) dirapikan setelah Fase 3 selesai. Kontrak API dan skema: 02_SYSTEM_DESIGN; status implementasi: 03_BACKEND; front-end: 05_FRONTEND.

## Struktur repo

kulak/ (monorepo, path lokal D:\Flutter Project\kulak)

- backend/ Laravel 13.39.0, PHP 8.3.35, MySQL 8.0.30 (Laragon)
- mobile/ Flutter (target utama Chrome/web); fondasi dan modul 0-6 sudah mengikuti kontrak terbaru (rincian: 05_FRONTEND)
- docs/ dokumen konteks proyek
- AGENTS.md aturan untuk AI Agent

## Menjalankan

- Backend: `cd backend; php artisan serve` (http://127.0.0.1:8000). Database `kulak`; test memakai `kulak_test`. Reset data dev: `php artisan migrate:fresh --seed`.
- Mobile: `cd mobile; flutter run -d chrome --web-port=5000`. Base URL lewat `--dart-define=API_BASE_URL=...` (default http://127.0.0.1:8000/api); emulator Android memakai `10.0.2.2`.
- Test: `cd backend; php artisan test` (MySQL `kulak_test`, bukan SQLite agar locking sama dengan produksi).
- Scheduler (prediksi harian) di dev: `php artisan schedule:work`, atau jalankan command manual (daftar di 03_BACKEND).
- Akun dev (seeder, hanya development): `owner1@kulak.test` / `password` (bisnis A), `owner2@kulak.test` (bisnis B); kasir `kasir1` (PIN 123456) dan `kasir2` (PIN 123456, wajib ganti PIN) di bisnis A. Detail data seeder: 03_BACKEND.

## Aturan arsitektur

- Controller -> Service -> Repository -> Eloquent; Form Request; API Resource; Policy/Gate; Sanctum Bearer.
- `business_id` selalu dari user terautentikasi, tidak dari klien; lintas bisnis dibalas 404.
- Uang integer rupiah; zona Asia/Jakarta; transaksi DB + lock untuk stok/kas.
- Respons: `{data}`, daftar `{data, meta}`, validasi 422.
- Kasir tidak menerima field modal/laba.

## Keputusan teknis (Flutter dan web)

- Riverpod; Clean Architecture penuh hanya di modul inti (auth, transaksi, shift, stok, prediksi, faktur, approval); CRUD sederhana versi ringkas.
- Token di shared_preferences (dukungan web). Keterbatasan: penyimpanan browser lebih rentan daripada Android; catat di artikel.
- CORS hanya mengizinkan localhost/127.0.0.1 pada port apa pun; tanpa cookie (Bearer token). Gambar produk diserve lewat `/api/media/...` agar ikut CORS.

## Keterbatasan yang diketahui

- Belum diuji di Android (opsional bila waktu ada).
- Front-end belum lengkap (Prediksi, Laporan/Dasbor, Notifikasi, Pegawai, Promo/pelanggan); status di 05_FRONTEND.
