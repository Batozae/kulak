# 01_FOUNDATION

Diperbarui: 2026-11-04 | Fase 1 selesai

## Struktur repo

kulak/ (monorepo, path lokal: D:\Flutter Project\kulak)

- backend/ Laravel 13.39.0, PHP 8.3.35, MySQL 8.0.30 (Laragon)
- mobile/ Flutter (target utama: Chrome/web)
- docs/context/ berkas konteks proyek
- AGENTS.md aturan agent

## Menjalankan

- Backend: `cd backend; php artisan serve` (http://127.0.0.1:8000). Database `kulak`; test memakai `kulak_test`.
- Mobile: `cd mobile; flutter run -d chrome --web-port=5000`. Base URL: `--dart-define=API_BASE_URL=...` (default http://127.0.0.1:8000/api). Emulator Android memakai `10.0.2.2`.
- Test: `cd backend; php artisan test` (14 test hijau saat Fase 1 ditutup).
- Akun dev (seeder, hanya development): owner1@kulak.test, owner2@kulak.test, kasir1@kulak.test, password `password`.

## Endpoint terverifikasi

POST /api/login | GET /api/me | POST /api/logout | GET,PUT /api/businesses/{business}
Login: `{token, user}`. Lainnya: `{data}`. Validasi gagal: 422. Tanpa token: 401. Tidak berhak: 403.

## Aturan arsitektur

Lihat AGENTS.md. Intinya: Controller -> Service -> Repository; business_id dari user terautentikasi; transaksi DB untuk stok/kas; uang integer rupiah.

## Keputusan teknis

- Riverpod; Clean Architecture penuh hanya di modul inti.
- Token disimpan di shared_preferences (dukungan web). Keterbatasan: penyimpanan browser lebih rentan daripada Android.
- CORS hanya mengizinkan localhost/127.0.0.1 pada port apa pun; tanpa cookie (Bearer token).

## Terverifikasi di Fase 1

Login end-to-end Flutter (Chrome) -> Laravel -> MySQL, pemulihan sesi setelah refresh, logout, isolasi antar bisnis (Policy + test), preflight CORS (origin lain ditolak).

## Keterbatasan yang diketahui

- /businesses/{id} membalas 403 untuk bisnis lain (membocorkan keberadaan id); endpoint produksi tidak menerima id bisnis dari klien.
- Pengenal login kasir (PIN) belum ditentukan; kolom `pin`, `must_change_pin` baru disiapkan.
- Belum diuji di Android (opsional bila waktu ada).
