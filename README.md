# Kulak

Kasir yang tahu kapan harus belanja ulang.

Aplikasi Point of Sale untuk satu outlet UMKM ritel dengan prediksi restok. Proyek akhir mata kuliah mobile.

## Fitur

- Akun pemilik (email + OTP) dan kasir (username + PIN)
- Produk, kategori, supplier, promo, pelanggan
- Transaksi tunai dan QRIS manual, struk PDF, void/refund dengan persetujuan pemilik
- Shift dan rekonsiliasi kas
- Stok, stok opname, faktur pembelian
- Prediksi restok: sisa hari stok, titik pesan ulang, saran belanja, draf faktur
- Laporan, absensi, upah dan komisi, notifikasi dalam aplikasi

## Teknologi

- Mobile: Flutter (Riverpod, dio, go_router)
- Back-end: Laravel 13 REST API (Sanctum)
- Database: MySQL 8

## Menjalankan

Kebutuhan: PHP 8.3, Composer, MySQL 8, Flutter SDK, Chrome.

### Back-end

Buat database `kulak`, lalu:

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
```

Sesuaikan `DB_USERNAME` dan `DB_PASSWORD` di `.env`, lalu:

```bash
php artisan migrate --seed
php artisan serve
```

Email tidak benar-benar dikirim pada konfigurasi bawaan (`MAIL_MAILER=log`). Kode OTP registrasi dicatat di `storage/logs/laravel.log`.

### Aplikasi

```bash
cd mobile
flutter pub get
flutter run -d chrome
```

Alamat API bawaan adalah `http://127.0.0.1:8000/api`. Untuk menggantinya:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://ALAMAT:8000/api
```

## Akun contoh (hanya untuk pengembangan)

| Peran                   | Login               | Rahasia      |
| ----------------------- | ------------------- | ------------ |
| Pemilik                 | `owner1@kulak.test` | `password`   |
| Kasir                   | `kasir1`            | PIN `123456` |
| Kasir (wajib ganti PIN) | `kasir2`            | PIN `123456` |

Data contoh belum berisi riwayat penjualan, sehingga prediksi belum bermakna sebelum ada data. Perintah terkait dapat dilihat dengan `php artisan list kulak`.

## Pengujian

```bash
cd backend && php artisan test    # memakai database kulak_test
cd mobile && flutter test
```

## Batasan

- Diuji di Chrome. Di Android aplikasi hanya dicoba berjalan; struk PDF dan ekspor laporan tidak berfungsi.
- Pindai barcode lewat pemindai USB atau ketik; kamera tidak didukung.
- Satu outlet, tanpa mode offline, printer fisik, atau payment gateway.
- Evaluasi prediksi memakai data penjualan simulasi, bukan data toko nyata.

## Dokumentasi

- [Perancangan sistem](docs/02_SYSTEM_DESIGN.md)
- [Back-end](docs/03_BACKEND.md)
- [Front-end](docs/05_FRONTEND.md)
