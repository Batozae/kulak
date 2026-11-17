# STATUS

Diperbarui: 2026-11-17 | Fase 3 (back-end) selesai | Fase 4: kode selesai, analisis evaluasi belum | Fase 5 (Flutter) belum dimulai sejak Fase 1

## Selesai (lolos `php artisan test` + cek manual oleh pengguna)

- Fase 0, 1, 2.
- Fase 3: Akun, Katalog, Shift/Kas, Transaksi + struk PDF, Stok + Faktur Pembelian, Void/Refund + Approval, Notifikasi, Laporan + audit-logs, Pegawai (absensi, upah/komisi). Rincian: 03_BACKEND.md; kontrak: 02_SYSTEM_DESIGN.md.
- Fase 4 (kode): agregasi harian, simulasi penjualan, mesin prediksi, faktur otomatis, ABC, vs-actual, accuracy, command evaluasi (`kulak:evaluate`).

## Sisa pekerjaan

1. **Fase 4:** analisis berkas JSON hasil `kulak:evaluate` (sudah dihasilkan, belum dibaca di sesi chat) lalu buat 04_PREDICTION_EVAL.md. Hasil dilaporkan apa adanya (jangan menyetel parameter agar model menang). Salin nilai parameter prediksi aktual dari kode (config/ForecastService) untuk artikel.
2. **Fase 5 (Flutter):** seluruhnya belum disentuh sejak Fase 1; aplikasi masih memakai kontrak lama (login `{token,user}`, `/businesses/{id}`, tanpa login kasir). Adaptasi ke kontrak di 02. Urutan usulan: login pemilik/kasir -> katalog -> shift -> checkout -> stok/faktur -> approval -> prediksi -> laporan -> pegawai; notifikasi polling.
3. Fase 6-8 sesuai Master Context bagian 9 (pengujian, artikel, finalisasi).

## Risiko jadwal (butuh keputusan pengguna)

- Back-end lengkap, front-end belum ada. Mulai Fase 5 sekarang tanpa menambah fitur back-end baru. Bila waktu mepet, potong sesuai urutan di Master Context bagian 4. Feature freeze paling lambat awal minggu ke-5; tanggal pasti diurus pengguna.

## Pertanyaan terbuka

- Foto produk di Flutter web (CanvasKit): apakah gambar lintas origin termuat lewat `/api/media/...` (verifikasi di Fase 5).
- Kamera barcode di Flutter web (pemindai USB aman).
- `kulak:seed-demo-sales` belum terkonfirmasi membuat void/refund; bila diperlukan untuk demo, buat lewat alur approval asli.
- Commit: pastikan tiap modul di-commit terpisah dan rutin.

## Cara kerja sesi

Lihat Master Context bagian 3 dan 10. Ringkas: kode oleh AI Agent dari prompt Claude (Claude menulis langsung bila token agent kurang); pengguna menjalankan test/migrasi/server/git; verifikasi modul = `php artisan test` + 3 request Thunder Client.

## Langkah berikutnya

Putuskan urutan: (a) analisis evaluasi dulu (lampirkan JSON hasil + 00 + STATUS + 03), lalu (b) Fase 5. Rekomendasi: (a) kecil, kerjakan dulu, lalu fokus penuh ke Fase 5 (lampirkan 00 + STATUS + 02 + 03 + kode mobile).
