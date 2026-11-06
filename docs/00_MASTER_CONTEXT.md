# MASTER CONTEXT: Kulak (UAS Individu Mobile)

Versi: 1.3 | Diperbarui: 2026-11-06 | Posisi: akhir Fase 2 (perancangan)
Bahasa kerja: Bahasa Indonesia.

Legenda status: [FINAL] sudah diputuskan pengguna/dosen | [USULAN] diusulkan Claude, belum dikonfirmasi | [BELUM DIKETAHUI] perlu dicari tahu

## 1. Identitas proyek

- Proyek akhir/UAS individu, mata kuliah mobile. Waktu pengerjaan 7 minggu. [FINAL]
- Aplikasi: **Kulak**, aplikasi Point of Sale (POS) mobile untuk satu outlet UMKM ritel, dengan prediksi restok. [FINAL]
- Nama sebelumnya yang ditinggalkan: TapTab, Laci (Laci sudah dipakai tiga aplikasi di Play Store). Pengecekan bentrok nama Kulak: aman (dinyatakan pengguna, D-033). [FINAL]
- Tagline usulan: "Kasir yang tahu kapan harus belanja ulang". [FINAL]
- Pengguna: Fatih, mahasiswa Sistem Informasi, bekerja sendiri (individu).

## 2. Aturan tugas dari dosen

- Aplikasi sesuai permasalahan sekitar atau ide inovatif. Dilarang memakai/memodifikasi source code milik orang lain. Topik tidak boleh sama dengan mahasiswa lain.
- Tidak boleh memakai database BaaS. Backend boleh Laravel atau Express.
- Penilaian menekankan kompleksitas fitur dan alur kerja, bukan dampak langsung.
- Topik POS sudah dicek: belum diambil mahasiswa lain. Kode hasil AI diperbolehkan. [FINAL]
- Deploy bersifat opsional dan menambah nilai.
- Demo aplikasi boleh memakai Chrome debug dengan layout disesuaikan.
- Tanggal pasti dan deadline diurus pengguna (D-035). Jawaban dosen: FCM diperbolehkan menurut penjelasan pengguna, tetapi tidak dipakai (D-036).

## 3. Output akhir

1. Video presentasi individu, selengkap mungkin, tanpa membahas kodingan.
2. Repository GitHub dengan commit dari awal sampai akhir (commit kecil dan rutin, jangan menumpuk di akhir).
3. Laporan: draft artikel ilmiah format JSI (template .docx dimiliki). [FINAL]

## 4. Lingkungan dan alat

- Laragon, PHP 8.3.35, Composer 2.8.12, MySQL 8.0.30 (via Laragon), HeidiSQL Portable. Laravel 13.39.0 terverifikasi.
- Flutter SDK terpasang dan terverifikasi. Repo GitHub monorepo `kulak/` aktif (path lokal D:\Flutter Project\kulak) berisi `backend/`, `mobile/`, `docs/`, `AGENTS.md`.
- Proyek uji `uji-laravel` dan database `laravel` sudah dihapus. Database kerja: `kulak` (dev) dan `kulak_test` (test).
- Editor: VS Code dengan ekstensi Antigravity. Pengkodean dibantu Claude + Antigravity; pengguna tetap terlibat di logika alur aplikasi. [FINAL]
- Target demo utama: Chrome (Flutter web). Uji HP fisik/Android emulator opsional bila waktu ada. [FINAL]
- Pengalaman: belum pernah memakai Laravel; pernah memakai Express + XAMPP di proyek kelompok lain.

## 5. Deskripsi aplikasi Kulak

Judul artikel (usulan): Perancangan dan Implementasi Aplikasi Point of Sale Mobile dengan Prediksi Kebutuhan Restok Adaptif pada UMKM Ritel (Studi Simulasi). [FINAL]

Aktor: Pemilik dan Kasir.

Fitur (D-037 s.d. D-039):

1. Akun dan akses: registrasi pemilik + OTP, profil usaha/pengguna dapat diedit, kelola karyawan dan peran, login kasir (mekanisme: lihat STATUS pertanyaan 1) + PIN, kunci layar PIN.
2. Produk: produk, kategori, harga jual/beli, stok minimum, pencarian dan filter kategori di layar kasir, pindai barcode.
3. Transaksi: keranjang, tunai dan QRIS manual, struk PDF, diskon/promo berbasis aturan, riwayat, transaksi tertunda, data pelanggan, void/refund dengan persetujuan pemilik.
4. Shift dan kas: buka/tutup kasir dengan modal awal, rekap kas masuk/keluar, rekonsiliasi selisih.
5. Stok: stok masuk dan supplier, faktur pembelian (draft/diterima), stok opname dengan alasan dan jejak, kurangi stok manual dengan alasan, nilai modal dan tanggal masuk, ringkasan inventaris, pengingat ambang minimum (baseline evaluasi).
6. Laporan: ringkasan penjualan dan laba kotor, hari ini vs kemarin, bulan ini vs bulan lalu, tren, per kategori, produk terjual, laporan diskon/void/kas kasir/pelanggan, audit log.
7. Pegawai: komisi kasir (D-030), absensi dan laporan absensi.
8. Notifikasi dalam aplikasi (tanpa push).
9. Modul prediksi (inti, D-039): laju harian, sisa hari stok, saran belanja berdasarkan target hari cakupan dan lead time supplier, estimasi biaya (harga beli), reorder point dinamis, stok pengaman, musiman mingguan, outlier/hari nol, produk baru, tingkat keyakinan, seleksi model per produk via uji mundur (moving average, exponential smoothing, naif musiman), prediksi vs realisasi, papan akurasi, ABC, draf faktur per supplier, peringatan prediksi vs ambang tetap.

Batasan (di luar scope): katalog/pesanan online, meja, multi-outlet, mode offline, printer fisik, payment gateway (QRIS manual), utang-piutang, PPOB/e-wallet/pendanaan, slip gaji/potongan/pajak/pembayaran gaji, pembayaran campuran, push notification/FCM, terima barang sebagian, stok mati/margin per produk. Tanpa BaaS.

Urutan pemotongan: lihat D-041. Feature freeze paling lambat awal minggu ke-5. [FINAL]

## 6. Pembeda dan klaim yang boleh dibuat

- Pembeda: prediksi restok adaptif yang terintegrasi dengan alur POS. Metode di dalamnya (reorder point, stok pengaman, exponential smoothing) adalah teori standar; klaim hanya pada integrasi dan evaluasinya. Faktur pembelian, opname, shift, void, audit log, barcode, pelanggan, absensi adalah kelengkapan, bukan inovasi.
- Rumusan aman: "Pada fitur yang dapat diakses penulis di tiga aplikasi (tanggal, versi, tier tercantum), peringatan stok berbasis ambang minimum tetap yang ditetapkan pengguna; tidak ditemukan estimasi restok berbasis laju penjualan."
- Dilarang mengklaim: "belum ada aplikasi yang..." secara mutlak, atau "lebih baik dari aplikasi komersial".
- Kulak tidak unggul dalam kelengkapan fitur; ini harus diakui di batasan.

## 7. Riset banding

Tanggal pengamatan: 2026-11-02. Kasir Pintar 5.1.5 (Free), Qasir 6.1.0 (Pro, trial), Majoo 3.2.2 (Starter, trial). Tier berbeda, jadi hanya indikatif. "Tidak terlihat" berarti tidak ditemukan pada pengamatan, bukan terbukti tidak ada.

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

Catatan desain dari riset: Majoo menampilkan PIN bawaan di layar login (praktik lemah), sehingga PIN kasir Kulak wajib diganti saat login pertama. Kasir Pintar mencatat stok bersama nilai modal, tanggal masuk, dan opsi kurangi stok.

## 8. Metodologi evaluasi (diselesaikan di Fase 4) [FINAL]

- Data simulasi penjualan beberapa bulan dengan pola harian/mingguan, noise, lonjakan acak, dan hari tanpa penjualan. Nyatakan terang-terangan di laporan bahwa ini simulasi.
- Algoritma utama: kandidat model (moving average, exponential smoothing, naif musiman) dipilih per produk di jendela latih; baseline: ambang tetap, naif, rata-rata sederhana; evaluasi di data uji kronologis terpisah.
- Pembagian data kronologis (latih awal, uji akhir), bukan acak.
- Metrik: MAE/WAPE untuk model vs baseline naif dan rata-rata sederhana; model vs ambang tetap lewat jumlah kejadian stok habis dan selisih waktu peringatan.
- Validasi tambahan: dataset ritel publik (perlu dicari dan diverifikasi), pengujian fungsional black box, SUS dengan 5-10 responden.

## 9. Arsitektur [FINAL kecuali ditandai]

- Flutter: Riverpod, dio, go_router, shared_preferences (token; dukungan web flutter_secure_storage belum diverifikasi, keterbatasan dicatat di artikel). Clean Architecture penuh (data/domain/presentation) hanya di modul inti (auth, transaksi, shift, stok, prediksi, PO, approval); CRUD sederhana memakai versi ringkas (data + presentation) dengan penamaan sama. Base URL lewat --dart-define. Paket harus mendukung Web.
- Laravel: REST API, lapisan Controller -> Service -> Repository -> Eloquent, Form Request, API Resource, Sanctum, Policy/Gate, Scheduler untuk hitung ulang prediksi, PHPUnit. business_id selalu dari user terautentikasi, tidak dari klien. Uang integer rupiah. [USULAN, dikunci Fase 2]
- Format respons API: Semua endpoint {data}; login {data:{token,user}}; daftar {data, meta}. [FINAL, D-028]
- MySQL: database `kulak` (dev), `kulak_test` (test), APP_TIMEZONE=Asia/Jakarta.
- Tabel inti usulan:
  1. Akun: businesses, users, otp_codes, cashier_pay_settings
  2. Katalog: categories, products, suppliers, promos, customers
  3. Stok: stock_movements, stock_opnames, stock_opname_items
  4. Penjualan: sales, sale_items, sale_payments, sale_returns, sale_return_items
  5. Shift & kas: shifts, cash_movements, attendances
  6. Prediksi: product_daily_sales, restock_predictions, forecast_backtests
  7. Pembelian: purchase_invoices, purchase_invoice_items
  8. Kontrol: approval_requests, audit_logs, notifications (- 30 tabel; hitungan "27" sebelumnya keliru.) [USULAN, dikunci setelah ERD]
- Checkout atomik (DB::transaction + lockForUpdate). Modal stok dengan rata-rata tertimbang, bukan FIFO. [USULAN]
- OTP: kode 6 digit disimpan ter-hash, kedaluwarsa 5 menit, sekali pakai, batas percobaan, dikirim via email (dev: driver log/Mailtrap). WhatsApp Business tidak dipakai.
- Perhitungan prediksi dijalankan Laravel Scheduler. Void dan refund memakai satu mekanisme sale_returns (kolom type) lewat approval_requests.” [USULAN]
- Kontrak API, ERD, diagram status ada di 02_SYSTEM_DESIGN.md. Kasir tidak menerima field modal/laba (D-045).

## 10. Peta fase dan berkas

| Fase | Isi                                                                                 | Berkas keluaran                                   |
| ---- | ----------------------------------------------------------------------------------- | ------------------------------------------------- |
| 0    | Perencanaan (selesai)                                                               | 00_MASTER_CONTEXT.md, STATUS.md, DECISIONS_LOG.md |
| 1    | Fondasi (selesai)                                                                   | 01_FOUNDATION.md, AGENTS.md                       |
| 2    | Perancangan sistem: use case, ERD, kontrak API, diagram status, wireframe (selesai) | 02_SYSTEM_DESIGN.md                               |
| 3    | Back-end inti                                                                       | 03_BACKEND.md                                     |
| 4    | Prediksi, data simulasi, evaluasi                                                   | 04_PREDICTION_EVAL.md                             |
| 5    | Front-end                                                                           | 05_FRONTEND.md                                    |
| 6    | Pengujian dan perbaikan                                                             | 06_TESTING.md                                     |
| 7    | Artikel ilmiah (tahap A boleh mulai dari Fase 2; tahap B setelah Fase 4 dan 6)      | 07_ARTICLE.md                                     |
| 8    | Finalisasi: video, README, deploy opsional, audit commit                            | 08_FINALIZATION.md                                |

Fase 3 dan 5 dijalankan berselang-seling per modul dengan urutan: inti (produk, transaksi, shift, stok) -> prediksi -> PO (fitur 12) -> approval (fitur 6) -> fitur 13 -> 14 -> 15 -> 16.
Lampiran per sesi: selalu 00_MASTER_CONTEXT.md + STATUS.md + DECISIONS_LOG.md + berkas fase-fase sebelumnya yang relevan + file kode yang sedang dikerjakan. Template artikel .docx hanya di Fase 7.

## 11. Aturan sesi (berlaku untuk Claude)

1. Anggap hanya berkas yang dilampirkan sebagai konteks; jangan mengandalkan ingatan sesi lain.
2. Jangan mengklaim fakta tentang aplikasi komersial, versi, atau aturan dosen di luar berkas ini. Jika perlu verifikasi, katakan "perlu verifikasi".
3. Di akhir sesi, saat diminta: berikan STATUS.md terbaru, entri baru DECISIONS_LOG.md, berkas fase terkait, dan nyatakan apakah Master Context perlu diubah.
4. Jika sebuah keputusan mengubah isi bagian 1-10 secara signifikan, Claude wajib menyarankan perubahan Master Context dengan menulis "USULAN PERUBAHAN MASTER CONTEXT" berisi bagian dan teks barunya.
5. DECISIONS_LOG hanya ditambah. Keputusan yang berubah dicatat sebagai entri baru yang menggantikan entri lama.
6. Jaga Master Context tetap ringkas; detail teknis masuk ke berkas fase.
7. Antigravity hanya menulis kode. Pengecekan, menjalankan test/migrasi/server, dan git dilakukan pengguna.
8. Setiap modul diawali ringkasan alur untuk disetujui dan diakhiri briefing modul satu halaman.
9. Langkah harian ringkas dan inti saja.

## 12. Risiko utama

1. Belum pernah Laravel + pengkodean berbantuan AI: debugging dan pertanyaan dosen tentang alur.
2. Commit menumpuk di akhir.
3. Evaluasi pada data simulasi buatan sendiri: wajib dinyatakan sebagai keterbatasan.
4. Scope melebar (printer, offline, payment gateway, multi-outlet) dan penambahan fitur 12-16 yang menekan jadwal.
5. Berkas konteks usang bila tidak diperbarui di akhir sesi.
6. Kode hasil AI tidak dipahami pemilik proyek sehingga sulit dijelaskan ke dosen.
7. Keterbatasan Flutter web (paket, penyimpanan token, PDF).
8. Cakupan v1.2 jauh lebih besar dari v1.1 (terutama modul prediksi); pemotongan mengikuti D-041.
