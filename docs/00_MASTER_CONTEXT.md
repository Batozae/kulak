# MASTER CONTEXT: Kulak (UAS Individu Mobile)

Versi: 1.0 | Diperbarui: 2026-11-02 | Posisi: akhir Fase 0 (perencanaan)
Bahasa kerja: Bahasa Indonesia.

Legenda status: [FINAL] sudah diputuskan pengguna/dosen | [USULAN] diusulkan Claude, belum dikonfirmasi | [BELUM DIKETAHUI] perlu dicari tahu

## 1. Identitas proyek

- Proyek akhir/UAS individu, mata kuliah mobile. Waktu pengerjaan 7 minggu. [FINAL]
- Aplikasi: **Kulak**, aplikasi Point of Sale (POS) mobile untuk satu outlet UMKM ritel, dengan prediksi restok. [FINAL]
- Nama sebelumnya yang ditinggalkan: TapTab, Laci (Laci sudah dipakai tiga aplikasi di Play Store). Nama Kulak belum dicek bentrok di Play Store/App Store. [BELUM DIKETAHUI]
- Tagline usulan: "Kasir yang tahu kapan harus belanja ulang". [FINAL]
- Pengguna: Fatih, mahasiswa Sistem Informasi, bekerja sendiri (individu).

## 2. Aturan tugas dari dosen

- Aplikasi sesuai permasalahan sekitar atau ide inovatif. Dilarang memakai/memodifikasi source code milik orang lain. Topik tidak boleh sama dengan mahasiswa lain.
- Tidak boleh memakai database BaaS. Backend boleh Laravel atau Express.
- Penilaian menekankan kompleksitas fitur dan alur kerja, bukan dampak langsung.
- Topik POS sudah dicek: belum diambil mahasiswa lain. Kode hasil AI diperbolehkan. [FINAL]
- Deploy bersifat opsional dan menambah nilai.
- Demo aplikasi boleh memakai Chrome debug dengan layout disesuaikan.
- Dikumpulkan "minggu depan" (dari 2026-11-02): topik dan deskripsi aplikasi. Tanggal pasti dan tanggal akhir proyek: [BELUM DIKETAHUI], tanyakan ke dosen.

## 3. Output akhir

1. Video presentasi individu, selengkap mungkin, tanpa membahas kodingan.
2. Repository GitHub dengan commit dari awal sampai akhir (commit kecil dan rutin, jangan menumpuk di akhir).
3. Laporan berupa draft artikel ilmiah format JISEBI atau JSI. Pengguna sudah punya template .docx. Pilihan JISEBI vs JSI: [BELUM DIKETAHUI].

## 4. Lingkungan dan alat

- Laragon, PHP 8.3.35, Composer 2.8.12, MySQL 8.0.30 (via Laragon), HeidiSQL Portable. Terverifikasi: proyek uji Laravel 13.39.0 berjalan dan terhubung ke MySQL (php artisan about: Database mysql; tabel migration termasuk personal_access_tokens milik Sanctum).
- Proyek uji `uji-laravel` (D:\laragon\www) dan database `laravel` ditargetkan dihapus. Konfirmasi sudah dihapus: [BELUM DIKETAHUI].
- Editor: VS Code dengan ekstensi Antigravity. Pengkodean dibantu Claude + Antigravity; pengguna tetap terlibat di logika alur aplikasi. [FINAL]
- Belum dikerjakan: Flutter SDK (flutter doctor), repo GitHub. Ditunda ke Fase 1. [FINAL]
- Pengalaman: belum pernah memakai Laravel; pernah memakai Express + XAMPP di proyek kelompok lain. Perlu 2-3 hari belajar dasar Laravel di Fase 1.

## 5. Deskripsi aplikasi Kulak

Judul artikel (usulan): Perancangan dan Implementasi Aplikasi Point of Sale Mobile dengan Prediksi Kebutuhan Restok Berbasis Moving Average pada UMKM Ritel (Studi Simulasi). [USULAN]

Aktor: Pemilik dan Kasir.

Fitur:

1. Registrasi pemilik dengan verifikasi OTP sederhana, data usaha, profil pengguna dan usaha dapat diedit. [FINAL: OTP sederhana]
2. Autentikasi berbasis peran. Kasir dibuat oleh pemilik dan login dengan PIN (wajib ganti PIN saat login pertama). [FINAL]
3. Manajemen produk, kategori, harga jual, harga beli.
4. Transaksi penjualan: keranjang, promo/diskon berbasis aturan, pembayaran tunai dan QRIS manual, struk PDF.
5. Shift kasir: buka shift dengan modal awal, tutup shift dengan rekonsiliasi kas (selisih dihitung).
6. Void/refund dengan persetujuan pemilik.
7. Stok masuk, stock opname, buku besar pergerakan stok.
8. **Prediksi restok**: estimasi sisa hari stok dan saran jumlah belanja beserta estimasi biaya.
9. Peringatan stok berbasis ambang minimum (sekaligus baseline evaluasi) dan peringatan berbasis prediksi.
10. Dashboard dan laporan penjualan.
11. Audit log aksi sensitif.

Batasan (di luar scope):

- Katalog online, pesanan online, pengaturan meja. [FINAL]
- Satu outlet (tanpa multi-outlet dan pemindahan stok antar outlet), tanpa mode offline, tanpa integrasi printer fisik, tanpa payment gateway (QRIS manual; QRIS sandbox opsional di akhir), tanpa utang-piutang, tanpa PPOB/e-wallet/pendanaan. [USULAN, kecuali butir pertama]
- Tanpa Firebase/BaaS, termasuk FCM. Notifikasi berupa peringatan dalam aplikasi. Tanyakan dosen jika ingin push notification. [FINAL]

## 6. Pembeda dan klaim yang boleh dibuat

- Satu-satunya pembeda yang bisa dipertahankan: **prediksi restok berbasis laju penjualan**. Stok opname, shift, void, dan audit log adalah kelengkapan alur, bukan inovasi.
- Rumusan aman: "Pada fitur yang dapat diakses penulis di tiga aplikasi (tanggal, versi, tier tercantum), peringatan stok berbasis ambang minimum tetap yang ditetapkan pengguna; tidak ditemukan estimasi restok berbasis laju penjualan."
- Dilarang mengklaim: "belum ada aplikasi yang..." secara mutlak, atau "lebih baik dari aplikasi komersial".
- Kulak tidak unggul dalam kelengkapan fitur; ini harus diakui di batasan.

## 7. Riset banding

Tanggal pengamatan: 2026-11-02. Kasir Pintar 5.1.5 (Free), Qasir 6.1.0 (Pro, trial), Majoo 3.2.2 (Starter, trial). Tier berbeda, jadi hanya indikatif. "Tidak terlihat" berarti tidak ditemukan pada pengamatan, bukan terbukti tidak ada.

| Fitur                     | Kasir Pintar     | Qasir                     | Majoo                             | Kulak                         |
| ------------------------- | ---------------- | ------------------------- | --------------------------------- | ----------------------------- |
| Stok dengan nilai modal   | Terlihat         | Belum diperiksa           | Tersirat (laba kotor)             | Ada                           |
| Pembelian stok / supplier | Terkunci (Pro)   | Terlihat                  | Faktur Pembelian                  | Stok masuk + supplier minimal |
| Stok opname               | Terkunci (Pro)   | Tidak terlihat            | Terlihat                          | Ada                           |
| Mutasi/pemindahan stok    | Tidak terlihat   | Terlihat                  | Terima Mutasi Stok                | Tidak                         |
| Peringatan stok           | Belum diperiksa  | Ada, ambang minimum tetap | Belum diperiksa                   | Ambang tetap + prediksi       |
| Tren penjualan            | Laporan tersedia | Historis, tanpa proyeksi  | Ringkasan/grafik                  | Ada                           |
| Prediksi/saran restok     | Tidak terlihat   | Tidak terlihat            | Tidak terlihat                    | Ada                           |
| Shift / kas               | Shift (terkunci) | Rekap Kas                 | Buka/Keluar Kasir, Kas Kasir      | Shift + rekonsiliasi          |
| Void/refund               | Belum diperiksa  | Belum diperiksa           | Laporan Void, refund di dashboard | Void/refund + persetujuan     |
| Diskon/promo              | Terkunci (Pro)   | Laporan Diskon            | Menu Promo                        | Ada                           |
| Staf                      | Terkunci (Pro)   | Pegawai + Absensi         | Karyawan + Absensi + login PIN    | Pemilik + kasir (PIN)         |
| Multi-outlet              | Tidak terlihat   | Terlihat                  | Belum diperiksa                   | Tidak                         |
| Utang-piutang             | Terlihat         | Belum diperiksa           | Belum diperiksa                   | Tidak                         |
| Audit log                 | Tidak terlihat   | Tidak terlihat            | Tidak terlihat                    | Ada                           |

Catatan desain dari riset: Majoo menampilkan PIN bawaan di layar login (praktik lemah), sehingga PIN kasir Kulak wajib diganti saat login pertama. Kasir Pintar mencatat stok bersama nilai modal, tanggal masuk, dan opsi kurangi stok.

## 8. Metodologi evaluasi (diselesaikan di Fase 4) [FINAL]

- Data simulasi penjualan beberapa bulan dengan pola harian/mingguan, noise, lonjakan acak, dan hari tanpa penjualan. Nyatakan terang-terangan di laporan bahwa ini simulasi.
- Algoritma utama: moving average laju penjualan per produk. Baseline: (1) aturan ambang minimum tetap (meniru aplikasi komersial), (2) naif "sama dengan minggu lalu", (3) rata-rata sederhana.
- Pembagian data kronologis (latih awal, uji akhir), bukan acak.
- Metrik: MAE dan WAPE (hindari MAPE karena ada hari nol), ditambah jumlah kejadian stok habis dan selisih waktu peringatan antara prediksi vs ambang tetap.
- Validasi tambahan: dataset ritel publik (perlu dicari dan diverifikasi), pengujian fungsional black box, SUS dengan 5-10 responden.

## 9. Arsitektur (dikunci di Fase 2) [FINAL]

- Flutter: Clean Architecture per fitur (presentation / domain / data), repository pattern, dio, get_it. State management belum diputuskan (BLoC atau Riverpod).
- Laravel: REST API, lapisan Controller -> Service/UseCase -> Repository -> Eloquent, Form Request, API Resource, Sanctum, Policy/Gate, Scheduler untuk hitung ulang prediksi, PHPUnit/Pest.
- MySQL: database khusus proyek (nama usulan `kulak`), APP_TIMEZONE=Asia/Jakarta.
- Tabel inti usulan: users, businesses (users punya business_id agar kelak bisa multi-bisnis), products, categories, suppliers, stock_movements (buku besar: jenis, jumlah, alasan, harga beli, pelaku, waktu), sales, sale_items, shifts, void_requests, promos, otp_codes, audit_logs.
- Checkout atomik (DB::transaction + lockForUpdate). Modal stok dengan rata-rata tertimbang, bukan FIFO.
- OTP: kode 6 digit disimpan ter-hash, kedaluwarsa 5 menit, sekali pakai, batas percobaan, dikirim via email (dev: driver log/Mailtrap). WhatsApp Business tidak dipakai.

## 10. Peta fase dan berkas

| Fase | Isi                                                                            | Berkas keluaran                                   |
| ---- | ------------------------------------------------------------------------------ | ------------------------------------------------- |
| 0    | Perencanaan (selesai)                                                          | 00_MASTER_CONTEXT.md, STATUS.md, DECISIONS_LOG.md |
| 1    | Fondasi: repo, Flutter SDK, dasar Laravel, struktur, alur kerja Antigravity    | 01_FOUNDATION.md                                  |
| 2    | Perancangan sistem: use case, ERD, kontrak API, alur per peran, wireframe      | 02_SYSTEM_DESIGN.md                               |
| 3    | Back-end inti                                                                  | 03_BACKEND.md                                     |
| 4    | Prediksi, data simulasi, evaluasi                                              | 04_PREDICTION_EVAL.md                             |
| 5    | Front-end                                                                      | 05_FRONTEND.md                                    |
| 6    | Pengujian dan perbaikan                                                        | 06_TESTING.md                                     |
| 7    | Artikel ilmiah (tahap A boleh mulai dari Fase 2; tahap B setelah Fase 4 dan 6) | 07_ARTICLE.md                                     |
| 8    | Finalisasi: video, README, deploy opsional, audit commit                       | 08_FINALIZATION.md                                |

Fase 3 dan 5 dijalankan berselang-seling per modul, bukan berurutan penuh.
Lampiran per sesi: selalu 00_MASTER_CONTEXT.md + STATUS.md + DECISIONS_LOG.md + berkas fase-fase sebelumnya yang relevan + file kode yang sedang dikerjakan. Template artikel .docx hanya di Fase 7.

## 11. Aturan sesi (berlaku untuk Claude)

1. Anggap hanya berkas yang dilampirkan sebagai konteks; jangan mengandalkan ingatan sesi lain.
2. Jangan mengklaim fakta tentang aplikasi komersial, versi, atau aturan dosen di luar berkas ini. Jika perlu verifikasi, katakan "perlu verifikasi".
3. Di akhir sesi, saat diminta: berikan STATUS.md terbaru, entri baru DECISIONS_LOG.md, berkas fase terkait, dan nyatakan apakah Master Context perlu diubah.
4. Jika sebuah keputusan mengubah isi bagian 1-10 secara signifikan (stack, scope, fitur, pembeda, metodologi, aturan), Claude wajib menyarankan perubahan Master Context dengan menulis "USULAN PERUBAHAN MASTER CONTEXT" berisi bagian dan teks barunya.
5. DECISIONS_LOG hanya ditambah. Keputusan yang berubah dicatat sebagai entri baru yang menggantikan entri lama.
6. Jaga Master Context tetap ringkas; detail teknis masuk ke berkas fase.

## 12. Risiko utama

1. Belum pernah Laravel + pengkodean berbantuan AI: debugging dan pertanyaan dosen tentang alur.
2. Commit menumpuk di akhir.
3. Evaluasi pada data simulasi buatan sendiri: wajib dinyatakan sebagai keterbatasan.
4. Scope melebar (printer, offline, payment gateway, multi-outlet).
5. Berkas konteks usang bila tidak diperbarui di akhir sesi.
