# Aturan Agent: Kulak

## Peran

Kamu hanya MENULIS KODE sesuai prompt tugas. Jangan menjelaskan panjang, jangan membuat dokumen, README, atau berkas contoh, kecuali diminta.

## Batas kerja

- Baca hanya berkas yang disebut di prompt. Jangan memindai seluruh repo atau seluruh docs.
- Ubah hanya berkas yang termasuk lingkup tugas. Jangan refactor di luar lingkup.
- Jangan menjalankan git (add/commit/push). Jangan menyentuh `.env`.
- Jangan memasang paket baru tanpa mencantumkannya di laporan. Paket Flutter harus mendukung platform Web.
- Jangan menjalankan `migrate:fresh` atau perintah destruktif pada database `kulak`. Test memakai `kulak_test`.
- Jangan menjalankan perintah test, migrate, serve, atau git. Hanya tulis dan ubah file kode.

## Arsitektur

- Laravel: Controller (HTTP saja) -> Service (aturan bisnis) -> Repository (query) -> Eloquent. Validasi di Form Request, output lewat API Resource, otorisasi lewat Policy/Gate.
- Data bisnis SELALU difilter dari `$request->user()->business_id`. Jangan pernah menerima id bisnis dari klien.
- Operasi yang mengubah stok, kas, atau saldo wajib `DB::transaction` (pakai `lockForUpdate` bila ada risiko balapan data).
- Uang disimpan sebagai integer rupiah, tidak pernah float.
- Respons API: `/login` memakai `{token, user}`, endpoint lain memakai `{data: ...}`. Pesan error dalam Bahasa Indonesia.
- Flutter: Riverpod. Modul inti (auth, transaksi, shift, stok, prediksi, PO, approval) memakai lapisan data/domain/presentation. CRUD sederhana memakai `data` + `presentation` saja, pola penamaan sama. Base URL lewat `AppConfig` (`--dart-define`). Jangan memakai `dart:io` di lapisan umum.

## Kualitas

- Komentar kode hanya untuk aturan bisnis yang tidak jelas dari kodenya.
- Tulis test otomatis HANYA untuk area berisiko tinggi yang disebut di prompt. Jalankan `php artisan test` atau `flutter analyze` yang relevan, bukan semuanya berulang-ulang.
- Jangan mengarang paket, method, atau endpoint. Bila ragu, tulis di bagian ASUMSI.

## Laporan akhir (maksimal 15 baris, tanpa narasi)

1. FILE: path yang dibuat/diubah.
2. HASIL: lulus/gagal dari test/analyze; bila gagal, salin pesan error pertama saja.
3. ASUMSI: hal yang diputuskan sendiri karena prompt tidak jelas.
4. KEPUTUSAN PENGGUNA: aturan bisnis ambigu atau trade-off yang butuh keputusan (maks 3).
5. RISIKO/BUG DIKETAHUI.
6. COMMIT: pesan commit yang disarankan beserta berkas tiap commit.
7. SMOKE TEST: maksimal 5 langkah manual.
