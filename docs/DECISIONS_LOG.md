# DECISIONS LOG (hanya ditambah, jangan ditulis ulang)

Format: ID | Tanggal | Keputusan | Alasan | Status (FINAL / USULAN)
Keputusan yang berubah: tambah entri baru dengan "Menggantikan D-xxx".

D-001 | 2026-11-02 | Aplikasi yang dibuat adalah POS (nama kerja sebelumnya TapTab). | Topik belum diambil mahasiswa lain; kode AI diperbolehkan; cocok untuk menilai kompleksitas alur. | FINAL

D-002 | 2026-11-02 | Backend memakai Laravel (bukan Express), dengan Laragon + MySQL. | Transaksi database dan locking lebih rapi, banyak fitur bawaan (migration, seeder, Form Request, Policy, Sanctum, Scheduler, testing). Pengguna telah memasang dan memverifikasi Laravel. | FINAL

D-003 | 2026-11-02 | Nama final aplikasi: Kulak. | Laci sudah dipakai tiga aplikasi di Play Store; TapTab dinilai ambigu; Kulak ("kulakan") berhubungan dengan fitur restok. Cek bentrok nama belum dilakukan. | FINAL (cek bentrok pending)

D-004 | 2026-11-02 | Pembeda tunggal: prediksi restok berbasis laju penjualan. Stok opname, shift, void, audit log hanya kelengkapan alur. | Hasil riset: peringatan stok di Qasir berbasis ambang tetap, tren historis tanpa proyeksi; Majoo sudah punya stok opname dan laporan void. | FINAL

D-005 | 2026-11-02 | Ruang lingkup di luar scope: katalog online, pesanan online, pengaturan meja. | Pengguna menyatakan tidak penting dan di luar scope. | FINAL

D-006 | 2026-11-02 | Batasan lain: satu outlet, tanpa mode offline, tanpa printer fisik, tanpa payment gateway (QRIS manual), tanpa utang-piutang, tanpa PPOB/e-wallet/pendanaan. | Mengendalikan scope proyek 7 minggu individu. | USULAN

D-007 | 2026-11-02 | Tanpa Firebase/BaaS termasuk FCM; notifikasi dalam aplikasi. | Aturan dosen melarang BaaS; status FCM belum jelas. | USULAN (tanyakan dosen)

D-008 | 2026-11-02 | Registrasi: pemilik mendaftar dengan OTP sederhana; kasir dibuat pemilik dan login PIN (wajib ganti PIN pertama); skema DB memakai businesses + business_id agar bisa diperluas. OTP via email, bukan WhatsApp Business. | Pengguna memutuskan memakai OTP sederhana; saluran email, PIN kasir, dan skema DB adalah rekomendasi Claude. WhatsApp Business API berisiko biaya dan waktu. | OTP: FINAL; sisanya USULAN

D-009 | 2026-11-02 | Stok memakai buku besar stock_movements; modal dengan rata-rata tertimbang (bukan FIFO). | Jejak audit, dasar data prediksi, lebih sederhana dari FIFO. | USULAN (dikunci di Fase 2)

D-010 | 2026-11-02 | Evaluasi: baseline mencakup aturan ambang tetap, naif, dan rata-rata sederhana; split kronologis; metrik MAE/WAPE + jumlah kejadian stok habis + selisih waktu peringatan; data simulasi dinyatakan sebagai keterbatasan. | Ambang tetap meniru aplikasi komersial; menghindari kelemahan evaluasi pada data buatan sendiri. | USULAN (dikunci di Fase 4)

D-011 | 2026-11-02 | Pengerjaan dibagi ke fase dengan berkas konteks .md; Fase 3 dan 5 berselang-seling per modul; artikel dua tahap (A awal, B setelah evaluasi). | Mengurangi drift antar sesi dan menunda risiko integrasi. | FINAL

D-012 | 2026-11-02 | Kode dibuat dengan bantuan Claude dan Antigravity; pengguna tetap terlibat di logika alur. | Diizinkan dosen; pertanyaan dosen tentang alur harus bisa dijawab. | FINAL

D-013 | 2026-11-02 | Flutter SDK dan repo GitHub dikerjakan di Fase 1, bukan Fase 0. | Pengguna menunda. | FINAL

D-014 | 2026-11-02 | Database proyek asli bernama khusus (usulan: kulak) dan APP_TIMEZONE=Asia/Jakarta. | Hindari tercampur proyek uji; laporan harian dan rekonsiliasi shift butuh waktu lokal. | USULAN
