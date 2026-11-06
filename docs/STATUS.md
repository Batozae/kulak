# STATUS

Diperbarui: 2026-11-06 | Fase aktif: transisi Fase 2 -> Fase 3

## Selesai

- Fase 0, 1 (01_FOUNDATION.md) dan Fase 2 (02_SYSTEM_DESIGN.md; D-028 s.d. D-045).

## Sedang berjalan

-

## Belum dimulai (Fase 3 back-end, berselang-seling dengan Fase 5 per modul)

- Urutan modul: Akun (+ penyesuaian Fase 1) -> Produk/Katalog -> Shift/Kas -> Transaksi -> Stok + Faktur pembelian -> Void/Refund + Approval -> Notifikasi/Audit -> Prediksi (Fase 4) -> Laporan -> Pegawai (komisi, absensi) -> pelanggan, barcode, kunci layar.

## Pekerjaan Fase 1 yang harus disesuaikan (di modul Akun)

- users: email nullable, tambah username; login kasir terpisah; PIN ter-hash (pemilik juga punya PIN).
- Respons login -> {data:{token,user}}; perbarui 14 test dan Flutter; /businesses/{id} -> /business.
- Verifikasi APP_TIMEZONE=Asia/Jakarta di .env.

## Pertanyaan terbuka

- Dukungan kamera barcode di Flutter web: perlu verifikasi saat modul dikerjakan (scanner USB aman).
- Tanggal pasti dan deadline: diurus pengguna (D-035).
- Batas maksimum durasi shift untuk upah (N jam): tentukan di modul Shift.

## Langkah berikutnya

1. Sesi Fase 3: modul Akun (prompt Antigravity code-only dari Claude).
