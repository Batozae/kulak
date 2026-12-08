# MASTER CONTEXT: Kulak (UAS Individu Mobile)

Versi: 2.4 | Diperbarui: 2026-12-08 | Posisi: Fase 0-6 selesai; Fase 7 (artikel ilmiah) berikutnya; rincian pengujian di 06_TESTING
Bahasa kerja: Bahasa Indonesia.
Set dokumen: 00_MASTER_CONTEXT, STATUS, 01_FOUNDATION, 02_SYSTEM_DESIGN, 03_BACKEND, 04_PREDICTION_EVAL, 05_FRONTEND, 06_TESTING. DECISIONS_LOG tidak dipakai lagi: keputusan hidup di dokumen ini dan 01-03; bila keputusan berubah, ubah teks di dokumen terkait (tanpa log).
Legenda: [FINAL] sudah diputuskan | [PERLU VERIFIKASI] belum terbukti.

## 1. Identitas proyek

- Proyek akhir/UAS individu, mata kuliah mobile, waktu pengerjaan 7 minggu. [FINAL]
- Aplikasi **Kulak**: Point of Sale (POS) mobile untuk satu outlet UMKM ritel, dengan prediksi restok. Tagline: "Kasir yang tahu kapan harus belanja ulang". Bentrok nama sudah dicek pengguna (aman). [FINAL]
- Pengguna: Fatih, mahasiswa Sistem Informasi, bekerja sendiri.

## 2. Aturan dosen dan output

- Aplikasi sesuai permasalahan sekitar atau ide inovatif. Dilarang memakai/memodifikasi source code milik orang lain. Topik tidak boleh sama dengan mahasiswa lain (POS sudah dicek, belum diambil). Kode hasil AI diperbolehkan.
- Tanpa database BaaS (Firebase dsb.); backend Laravel dengan REST API. Push/FCM tidak dipakai, notifikasi hanya dalam aplikasi.
- Penilaian menekankan kompleksitas fitur dan alur kerja. Deploy opsional dan menambah nilai. Demo boleh memakai Chrome debug dengan layout disesuaikan.
- Tanggal pasti dan deadline diurus pengguna.
- Output akhir: (1) video presentasi individu selengkap mungkin tanpa membahas kodingan; (2) repository GitHub dengan commit kecil dan rutin dari awal sampai akhir; (3) artikel ilmiah format JSI (template .docx dimiliki pengguna).

## 3. Lingkungan, alat, dan cara kerja

- Laragon, PHP 8.3.35, Composer 2.8.12, MySQL 8.0.30, HeidiSQL Portable, Laravel 13.39.0, Flutter SDK terpasang. Monorepo `kulak/` (D:\Flutter Project\kulak): `backend/`, `mobile/`, `docs/`, `AGENTS.md`. Database `kulak` (dev) dan `kulak_test` (test).
- Target demo dan pengujian: Chrome (Flutter web). Android hanya dicoba berjalan lewat Debug USB (tidak diuji sistematis); struk PDF dan ekspor laporan tidak berfungsi di Android. [FINAL]
- Kode ditulis AI Agent di VS Code (Codex, GitHub Copilot, Kilo Code, Antigravity, dll.) dari prompt ringkas yang disusun Claude. Bila token agent kurang, Claude menulis kode langsung di chat. Pengguna menjalankan test, migrasi, server, dan git, serta tetap terlibat di keputusan alur. Agent menulis test tetapi tidak menjalankannya. [FINAL]
- Verifikasi tiap modul: `php artisan test` + 3 request Thunder Client (versi gratis tidak menampilkan respons biner; PDF dicek lewat PowerShell `Invoke-WebRequest -OutFile`).
- Pengalaman pengguna: belum pernah Laravel; pernah Express + XAMPP.

## 4. Deskripsi aplikasi Kulak

Judul artikel: Perancangan dan Implementasi Aplikasi Point of Sale Mobile dengan Prediksi Kebutuhan Restok Adaptif pada UMKM Ritel (Studi Simulasi). [FINAL]
Aktor: Pemilik dan Kasir. Pemilik tidak membuka shift dan tidak bertransaksi.

Fitur (seluruh back-end dan front-end sudah selesai; detail di 02, 03, 05):

1. Akun: registrasi pemilik + OTP email; pemilik login email+password (PIN opsional hanya untuk kunci layar); kasir dibuat pemilik, login username+PIN 6 digit (wajib ganti PIN pertama); profil usaha/pengguna; kelola kasir dan tarif upah.
2. Produk: produk, kategori, supplier, harga jual/beli, stok minimum, satuan (label), foto, pencarian/filter, pindai barcode (pemindai USB aman di web; kamera tidak dibangun).
3. Transaksi: keranjang, tunai dan QRIS manual, struk PDF 80 mm, promo berbasis aturan, riwayat, transaksi tertunda, pelanggan (nama+telepon), void/refund dengan persetujuan pemilik.
4. Shift dan kas: modal awal, kas masuk/keluar, rekonsiliasi selisih, blind close, tutup paksa pemilik.
5. Stok: faktur pembelian (draft/diterima), opname dengan alasan, kurangi stok manual, nilai modal rata-rata tertimbang, ringkasan inventaris.
6. Laporan: ringkasan dan laba kotor, pembanding periode, tren, per kategori, produk terjual, diskon, void/refund, kas, pelanggan, audit log; ekspor PDF dan CSV untuk laporan Penjualan dan Produk terjual (tanpa Excel).
7. Pegawai: absensi clock in/out, laporan absensi, upah per jam + komisi persen omzet (dari shift).
8. Notifikasi dalam aplikasi (polling).
9. Prediksi (inti pembeda): laju harian, sisa hari stok, reorder point dan stok pengaman dinamis, saran belanja, estimasi biaya, seleksi model per produk lewat uji mundur (moving average, exponential smoothing, naif musiman), tingkat keyakinan, produk baru (aturan sederhana), ABC, prediksi vs realisasi, papan akurasi, draf faktur otomatis per supplier, peringatan prediksi.

Tidak dibangun/ditunda di front-end: PIN kunci layar pemilik (ditunda), kamera untuk pindai barcode dan foto produk (tidak dibangun; pemindai USB didukung di web).

Di luar scope: katalog/pesanan online, meja, multi-outlet, mode offline, printer fisik, payment gateway (QRIS manual), utang-piutang, PPOB/e-wallet/pendanaan, slip gaji/potongan/pajak/pembayaran gaji, pembayaran campuran, push/FCM, terima barang sebagian, stok mati/margin per produk, stok desimal.

Urutan pemotongan Fase 5 (ekspor laporan, data/laporan pelanggan, absensi + laporan, komisi, pindai barcode, kunci layar PIN, transaksi tertunda) tidak berlaku lagi: seluruh fitur sudah dibangun kecuali dua butir di atas. Fase 5 ditutup; mulai Fase 6 tidak ada fitur baru, hanya perbaikan bug [USULAN]. Fitur inti: akun, produk, transaksi, shift/kas, stok, prediksi, faktur pembelian, void/refund, notifikasi, dashboard. Tanggal feature freeze dan deadline diurus pengguna.

## 5. Pembeda dan klaim yang boleh dibuat

- Pembeda: prediksi restok adaptif yang terintegrasi dengan alur POS. Metode di dalamnya (reorder point, stok pengaman, exponential smoothing) adalah teori standar; klaim hanya pada integrasi dan evaluasinya. Faktur pembelian, opname, shift, void, audit log, barcode, pelanggan, absensi adalah kelengkapan, bukan inovasi.
- Rumusan aman: "Pada fitur yang dapat diakses penulis di tiga aplikasi (tanggal, versi, tier tercantum), peringatan stok berbasis ambang minimum tetap yang ditetapkan pengguna; tidak ditemukan estimasi restok berbasis laju penjualan."
- Dilarang mengklaim "belum ada aplikasi yang..." secara mutlak atau "lebih baik dari aplikasi komersial". Kulak tidak unggul dalam kelengkapan fitur; akui di batasan.

## 6. Riset banding

Pengamatan 2026-11-02: Kasir Pintar 5.1.5 (Free), Qasir 6.1.0 (Pro, trial), Majoo 3.2.2 (Starter, trial). Tier berbeda, hanya indikatif. "Tidak terlihat" = tidak ditemukan pada pengamatan, bukan terbukti tidak ada.

| Fitur                     | Kasir Pintar     | Qasir                     | Majoo                             | Kulak                           |
| ------------------------- | ---------------- | ------------------------- | --------------------------------- | ------------------------------- |
| Stok dengan nilai modal   | Terlihat         | Belum diperiksa           | Tersirat (laba kotor)             | Ada                             |
| Pembelian stok / supplier | Terkunci (Pro)   | Terlihat                  | Faktur Pembelian                  | Faktur pembelian + supplier     |
| Stok opname               | Terkunci (Pro)   | Tidak terlihat            | Terlihat                          | Ada                             |
| Mutasi/pemindahan stok    | Tidak terlihat   | Terlihat                  | Terima Mutasi Stok                | Tidak                           |
| Peringatan stok           | Belum diperiksa  | Ada, ambang minimum tetap | Belum diperiksa                   | Ambang tetap + prediksi dinamis |
| Tren penjualan            | Laporan tersedia | Historis, tanpa proyeksi  | Ringkasan/grafik                  | Ada                             |
| Prediksi/saran restok     | Tidak terlihat   | Tidak terlihat            | Tidak terlihat                    | Ada                             |
| Shift / kas               | Shift (terkunci) | Rekap Kas                 | Buka/Keluar Kasir, Kas Kasir      | Shift + rekonsiliasi            |
| Void/refund               | Belum diperiksa  | Belum diperiksa           | Laporan Void, refund di dashboard | Void/refund + persetujuan       |
| Diskon/promo              | Terkunci (Pro)   | Laporan Diskon            | Menu Promo                        | Ada                             |
| Staf                      | Terkunci (Pro)   | Pegawai + Absensi         | Karyawan + Absensi + login PIN    | Pemilik + kasir + absensi       |
| Multi-outlet              | Tidak terlihat   | Terlihat                  | Belum diperiksa                   | Tidak                           |
| Utang-piutang             | Terlihat         | Belum diperiksa           | Belum diperiksa                   | Tidak                           |
| Audit log                 | Tidak terlihat   | Tidak terlihat            | Tidak terlihat                    | Ada                             |

Catatan desain: Majoo menampilkan PIN bawaan di layar login (praktik lemah), maka PIN kasir Kulak wajib diganti saat login pertama.

## 7. Metodologi evaluasi (kode: `kulak:evaluate`, lihat 03) [FINAL]

- Data simulasi penjualan beberapa bulan (pola mingguan, noise, lonjakan acak, hari nol, periode stok habis). Wajib dinyatakan terang-terangan sebagai simulasi/keterbatasan.
- Seleksi model hanya di jendela latih (uji mundur rolling-origin); evaluasi di data uji kronologis terpisah (bukan acak), tanpa kebocoran data.
- Akurasi: MAE/WAPE model adaptif vs baseline naif dan rata-rata sederhana (hanya hari non-stockout).
- Kebijakan stok: ambang tetap (min_stock) vs adaptif (reorder point) yang hanya berbeda pada pemicu pesan, dibandingkan lewat hari/kejadian stok habis, jumlah pesanan, dan selisih waktu peringatan. Bukan MAE/WAPE.
- Hasil dilaporkan apa adanya; parameter tidak disetel agar model menang.
- Validasi tambahan (opsional): dataset ritel publik (perlu dicari dan diverifikasi). Black box dan SUS tidak dilakukan (tidak diinstruksikan dosen). Pengujian Fase 6 sederhana tetapi bermakna untuk artikel: rekap test otomatis (PHPUnit, flutter test), skenario uji inti lintas peran, dan catatan bug yang ditemukan lalu diperbaiki; semuanya dilaporkan apa adanya. Hasil Fase 6 (06_TESTING): 163 test PHPUnit (863 assertion), 88 flutter test, flutter analyze bersih, 12 skenario manual di Chrome lulus; seluruhnya diuji pengembang sendiri. [FINAL]

## 8. Arsitektur dan keputusan teknis kunci

- Flutter: Riverpod, dio, go_router, shared_preferences (token; flutter_secure_storage untuk web belum diverifikasi, keterbatasan dicatat di artikel). Clean Architecture penuh (data/domain/presentation) hanya di modul inti (auth, transaksi, shift, stok, prediksi, faktur, approval); CRUD sederhana memakai versi ringkas (data + presentation) dengan penamaan sama. Base URL lewat `--dart-define`. Paket harus mendukung Web. Controller modul penuh mengimpor provider repository dari `data/` (injeksi dependensi di lapisan data; domain tetap Dart murni); dinyatakan apa adanya di artikel. [FINAL]
- Laravel: REST API, Controller -> Service -> Repository -> Eloquent, Form Request, API Resource, Sanctum (token 24 jam), Policy/Gate, Scheduler, PHPUnit di MySQL `kulak_test`. APP_TIMEZONE=Asia/Jakarta.
- business_id selalu dari user terautentikasi (tidak dari klien); akses lintas bisnis dibalas 404. Uang integer rupiah, stok integer.
- Kasir tidak menerima field modal/laba (avg_cost, cost_snapshot, unit_cost, cost_total, laba) dan tidak mengakses prediksi/laporan/faktur/stok.
- Stok: buku besar `stock_movements` sebagai sumber kebenaran, `products.stock_qty` cache; modal rata-rata tertimbang (bukan FIFO). Checkout atomik (DB::transaction + lockForUpdate); stok kurang -> 409.
- Format respons: `{data}`; login `{data:{token,user}}`; daftar `{data, meta}`; validasi 422.
- Kontrak API, ERD, aturan lintas modul: 02_SYSTEM_DESIGN. Implementasi dan keterbatasan: 03_BACKEND.

## 9. Peta fase

| Fase | Isi                                                              | Status / berkas                      |
| ---- | ---------------------------------------------------------------- | ------------------------------------ |
| 0    | Perencanaan                                                      | Selesai (00, STATUS)                 |
| 1    | Fondasi                                                          | Selesai (01_FOUNDATION)              |
| 2    | Perancangan sistem                                               | Selesai (02_SYSTEM_DESIGN)           |
| 3    | Back-end                                                         | Selesai (03_BACKEND)                 |
| 4    | Prediksi, data simulasi, evaluasi                                | Selesai (04_PREDICTION_EVAL)         |
| 5    | Front-end Flutter                                                | Selesai (05_FRONTEND.md; modul 0-12) |
| 6    | Pengujian sederhana yang bermakna untuk artikel                  | Selesai (06_TESTING.md)              |
| 7    | Artikel ilmiah (tahap A bisa lebih awal; B setelah Fase 4 dan 6) | 07_ARTICLE.md                        |
| 8    | Finalisasi: video, README, deploy opsional, audit commit         | 08_FINALIZATION.md                   |

Lampiran per sesi: 00_MASTER_CONTEXT + STATUS + dokumen fase yang relevan (Fase 5: 05_FRONTEND + 02, 03 hanya bila perlu perilaku back-end, kode mobile hanya untuk debug; analisis evaluasi: 03 + JSON hasil; Fase 6: 06_TESTING + 02 + 03 + ringkasan keluaran test) + berkas kode yang dikerjakan. Template artikel .docx hanya di Fase 7. Fase 7: 00 + STATUS + 04_PREDICTION_EVAL + 06_TESTING (+ screenshot) + 02/03 bila perlu detail teknis.

## 10. Aturan sesi (untuk Claude)

1. Anggap hanya berkas yang dilampirkan sebagai konteks; jangan mengandalkan ingatan sesi lain.
2. Jangan mengklaim fakta tentang aplikasi komersial, versi, atau aturan dosen di luar berkas ini; jika perlu verifikasi, katakan "perlu verifikasi".
3. Balasan ringkas: prompt untuk AI Agent + instruksi singkat (`php artisan test` + 3 request Thunder Client). Tanyakan hanya keputusan penting. Bila ada keputusan desain, awali dengan ringkasan alur untuk disetujui.
4. Prompt agent memuat: berkas yang harus dibaca, aturan, daftar test, dan larangan menjalankan test/migrasi/git. Bila Claude menulis kode sendiri dan perlu berkas lama, minta dump (PowerShell `Get-ChildItem ... | Out-File dump.txt`), jangan menebak struktur.
5. Aturan Laravel: `stock_qty`, `first_stocked_at` (juga `avg_cost` di jalur faktur) diisi lewat assignment langsung + `save()`; setelah `create()` panggil `->refresh()` sebelum ke Resource; galat 409 stok memakai `InsufficientStockException` (jangan mengirim field tambahan lewat HttpException).
6. Di akhir sesi (bila diminta): berikan STATUS terbaru dan revisi dokumen yang berubah; keputusan baru langsung ditulis ke dokumen terkait.
7. Jaga dokumen ringkas; detail teknis di 02/03.

## 11. Risiko utama

1. Fase 7-8 (artikel, video/README/deploy) belum dikerjakan; tanggal pasti diurus pengguna.
2. Evaluasi pada data simulasi buatan sendiri: wajib dinyatakan sebagai keterbatasan.
3. Keterbatasan Flutter web (paket, penyimpanan token, gambar lintas origin, kamera barcode, PDF); Android hanya dicoba berjalan, struk dan ekspor tidak berfungsi di sana.
4. Dokumen konteks usang bila tidak diperbarui di akhir sesi.
