# 05_FRONTEND: Kulak (Fase 5, Flutter)

Versi: 1.4 | Diperbarui: 2026-12-05 | Pedoman arsitektur + desain untuk AI Agent. Kontrak API: 02_SYSTEM_DESIGN. Implementasi back-end: 03_BACKEND.
Legenda: [FINAL] diputuskan | [USULAN] belum disetujui | [PERLU VERIFIKASI] belum terbukti.

## 1. Kondisi awal

- Kondisi saat ini: Fase 5 selesai, modul 0-12 (bagian 6); `core/{config,network,router,session,storage,theme,widgets,utils,shell}` dan `features/{auth,catalog,shift,transaction,stock,approval,prediction,report,dashboard,notification,employee,profile}` sudah ada. Galeri widget sudah dihapus. Kode lama kontrak Fase 1 sudah diganti.
- pubspec: flutter_riverpod, dio, go_router, shared_preferences. Tambahan (hanya saat dibutuhkan modul, harus mendukung Web): `intl` (format rupiah/tanggal), `flutter_svg` (logo), `fl_chart` (grafik laporan/prediksi), `image_picker` (foto produk), `url_launcher` (buka Blob URL struk). Pemindai barcode ditunda (prioritas rendah, lihat Master Context bagian 4). [FINAL]
- Target: Chrome (Flutter web) sebagai demo utama; Android opsional. Base URL lewat `--dart-define`.

## 2. Arsitektur [FINAL]

Per fitur: `features/<modul>/{data,domain,presentation}`.

- **Modul penuh** (data + domain + presentation): auth, transaksi, shift, stok (termasuk faktur pembelian), approval (void/refund), prediksi.
  - data: `*_api.dart` (dio), `models/` (DTO + fromJson), `*_repository_impl.dart`.
  - domain: entity (Dart murni), interface repository. `usecase` hanya dibuat bila ada logika bisnis nyata (mis. hitung keranjang, validasi sebelum checkout); selain itu controller memanggil repository langsung.
  - presentation: controller (Riverpod `AsyncNotifier`), `pages/`, `widgets/`.
- **Modul ringkas** (data + presentation, penamaan sama): katalog (produk, kategori, supplier, promo, pelanggan), notifikasi, laporan, pegawai/absensi, profil usaha. Repository konkret tanpa interface, tanpa usecase.
- `core/`: `config`, `network` (dio + interceptor), `router`, `storage`, `theme`, `widgets` (komponen bersama), `utils` (format rupiah, tanggal).
- Pengecualian yang diputuskan (2026-12): controller di modul penuh mengimpor provider repository dari `data/` (injeksi dependensi di lapisan data); domain tetap Dart murni. Dinyatakan apa adanya di artikel.
- Aturan: presentation tidak mengimpor `data/` (selain pengecualian di atas); DTO tidak bocor ke widget (pakai entity di modul penuh, model di modul ringkas); satu berkas satu tanggung jawab; tidak ada logika bisnis di widget.

## 3. State dan galat [FINAL]

- Riverpod `AsyncNotifier`/`AsyncValue`; setiap layar menangani tiga state: loading, error (dengan tombol coba lagi), kosong.
- `core/network` memetakan respons ke `ApiException` bertipe: `Unauthorized` (401), `Forbidden` (403), `NotFound` (404), `Conflict` (409; stok kurang membawa `code`, `product_id`, `available`), `Validation` (422, galat per field `Map<String,List<String>>`), `Network`, `Unknown`.
- 401: hapus token, arahkan ke login. 422: tampilkan di bawah field terkait. 409 stok: pesan jelas di keranjang. Tidak ada `catch` kosong; tidak ada `print`.
- Token di shared_preferences (keterbatasan web dicatat untuk artikel). Interceptor menambah `Authorization: Bearer`.
- Uang integer rupiah, stok integer; format lewat satu fungsi `formatRupiah`.
- Polling notifikasi: interval 30 detik saat aplikasi aktif, berhenti saat logout. [FINAL]

## 4. Routing dan peran [FINAL]

- go_router dengan `redirect` berbasis state auth: belum login -> `/login`; kasir dengan `must_change_pin` -> `/change-pin` (tidak bisa ke rute lain); pemilik -> shell pemilik; kasir -> shell kasir.
- Dua shell navigasi: **Pemilik** (Dasbor, Inventori [produk, stok, faktur, opname], Prediksi, Laporan, Lainnya [kasir, promo, pelanggan, pegawai, profil]; maksimal 5 tab) dan **Kasir** (Jual, Riwayat, Shift, Lainnya). Pemilik tidak membuka shift dan tidak bertransaksi.
- Kasir tidak pernah menampilkan field modal/laba (`avg_cost`, `cost_snapshot`, `unit_cost`, `cost_total`, laba) dan tidak memiliki rute prediksi/laporan/faktur/stok. Penyembunyian di UI hanya kenyamanan; penegakan tetap di back-end.

## 5. Desain: Nordic Teal & Terracotta

Palet [FINAL]. Tema: hangat seperti kertas (linen), tegas, padat informasi; mode terang saja. Glass dipakai seminimal mungkin (bagian 5.2) [USULAN: mengurangi porsi glass dari rencana awal karena latar linen/beige tidak memberi apa-apa untuk diburamkan].

### 5.1 Token warna (`core/theme/app_colors.dart`)

| Token      | Hex       | Pemakaian                                                                |
| ---------- | --------- | ------------------------------------------------------------------------ |
| background | `#F7F5F0` | Latar utama (Warm Linen), ~60%                                           |
| surface    | `#ECE8DF` | Kartu data, panel daftar belanja (Sand Beige), ~30%                      |
| outline    | `#D9D3C7` | Garis tepi kartu/field, pemisah [FINAL]                                  |
| field      | `#FFFFFF` | Isi input field [FINAL]                                                  |
| primary    | `#C85A32` | Aksi utama (Burnt Terracotta): Bayar, Selesaikan, ~10%                   |
| secondary  | `#164E63` | Tombol sekunder, tab/ikon aktif, tautan, badge diskon (Deep Petrol Teal) |
| text       | `#1E242B` | Teks utama dan angka transaksi (Ink Slate)                               |
| textMuted  | `#5B6670` | Teks bantu [FINAL]                                                       |
| success    | `#2F6F4F` | Sukses, stok aman [FINAL]                                                |
| danger     | `#9F1D35` | Galat, void, stok habis [FINAL]                                          |

Aturan:

- Satu tombol primer (terracotta) per layar. Tombol sekunder = teal.
- Kontras (dihitung dengan rumus WCAG, 2026-12-05): putih di atas terracotta `#C85A32` = 4,23:1 (di bawah 4,5); terracotta di atas linen = 3,88:1, jadi **jangan dipakai untuk teks kecil**; putih di atas `#B24D28` = 5,27:1 (lulus); putih di atas teal = 9,11; teal di atas linen = 8,37; textMuted di atas linen/sand = 5,38/4,80; danger di atas linen = 7,13; success di atas linen = 5,50. Label tombol primer wajib bold dan >= 18,66 px (batas teks besar WCAG), atau gelapkan primary ke `#B24D28`. [KEPUTUSAN PENGGUNA: apakah primary diganti ke `#B24D28`]
- Surface sand nyaris tak terbedakan dari linen: kartu selalu memakai `outline` 1 px.
- Danger sengaja berbeda dari terracotta agar void/hapus tidak tertukar dengan aksi utama. Aksi destruktif memakai tombol outline danger + dialog konfirmasi, selalu dengan ikon dan teks (jangan hanya warna).
- Diskon/promo: badge teal (teks teal di atas tint teal 12%). Tidak ada warna amber lagi.

### 5.2 Glass (minimal)

- Hanya untuk bottom navigation dan bottom sheet/dialog: isi putih 70%, blur sigma 12-16, border putih 60% lebar 1. App bar, kartu, daftar, tabel, keranjang: solid.
- Tanpa gradien latar, tanpa bercak warna, tanpa gambar latar.
- Percobaan glass yang lebih kuat (latar berwarna, kartu semi-transparan, blur lebih banyak) sudah dicoba dan dibatalkan; glass tetap minimal seperti di atas.
- Maksimal 2 `BackdropFilter` aktif per layar. Pada Flutter web (CanvasKit) blur mahal; `GlassContainer` punya flag `blur`, bila lambat ganti ke putih 92% tanpa blur. [PERLU VERIFIKASI di Chrome]

### 5.3 Tipografi, spasi, bentuk

- Font: Plus Jakarta Sans via aset terdaftar di pubspec (bukan unduh saat runtime). Angka uang/jumlah memakai tabular figures, rata kanan. [FINAL]
- Skala: judul layar 22/700, judul seksi 16/600, isi 14/400, keterangan 12/400, total belanja 28/700.
- Spasi kelipatan 4. Radius: kartu 12, tombol 12, sheet 20, chip 999. Target sentuh >= 48 px.
- Pemisahan dengan garis (outline), bukan bayangan. Bayangan hanya untuk sheet dan FAB.
- Satu set ikon (Material Symbols outlined, bawaan Flutter `Icons.*_outlined`); tanpa emoji sebagai ikon, tanpa ilustrasi dekoratif.
- Responsif: konten maks 480 px di tengah untuk layar telepon; lebar > 900 px (Chrome) memakai dua panel untuk layar Jual (katalog | keranjang) dan Laporan. Semua ukuran lewat konstanta di `core/theme`.

### 5.4 Logo

Logo buatan pengguna: `assets/brand/kulak_mark.svg` (satu berkas; varian mono tidak dipakai). Jangan dibuat ulang atau diubah. Batasan flutter_svg: tanpa filter/mask/CSS/text di SVG. Wordmark "Kulak" (bila perlu) dirender lewat `Text` (font aplikasi), bukan di SVG.

### 5.5 Widget bersama (`core/widgets`, dibuat sebelum modul pertama)

`GlassContainer` (nav/sheet saja), `KButton` (primary/secondary/danger/text, state loading), `KTextField` (label, galat per field, varian PIN dan rupiah), `KCard` (surface sand + outline), `KBadge` (stok, status, diskon), `StateView` (loading / error+coba lagi / kosong), `KBottomSheet`, `KConfirmDialog`, `MoneyText`, `KLogo`, `AppScaffold` (latar linen + app bar solid). Tambahan setelah Fase 5: `showAppSnack` (`core/widgets/app_snack.dart`, SnackBar galat/sukses seragam) dan `KFilterChip` (`core/widgets/k_filter_chip.dart`, chip filter seragam; varian solid/danger lewat parameter). Isian uang terformat otomatis (pemisah ribuan titik) lewat satu formatter bersama; nilai dikirim ke API sebagai integer. Modul memakai komponen ini; dilarang menata warna/radius langsung di halaman.

## 6. Urutan modul dan status (per 2026-12-05; Fase 5 selesai)

| #   | Modul                                                                                                           | Status                           |
| --- | --------------------------------------------------------------------------------------------------------------- | -------------------------------- |
| 0   | Fondasi (tema, widget bersama, ApiException, session, router peran, shell)                                      | Selesai                          |
| 1   | Auth (registrasi + OTP, login pemilik/kasir, ganti PIN wajib, pemulihan sesi)                                   | Selesai; PIN kunci layar ditunda |
| 2   | Katalog (produk, kategori, supplier)                                                                            | Selesai                          |
| 3   | Shift dan kas                                                                                                   | Selesai                          |
| 4   | Transaksi (Jual, riwayat, tertunda, struk)                                                                      | Selesai                          |
| 5   | Stok + Faktur pembelian                                                                                         | Selesai                          |
| 6   | Approval void/refund                                                                                            | Selesai                          |
| 7   | Prediksi (inti pembeda; termasuk draf faktur otomatis; peringatan prediksi ikut modul 9)                        | Selesai                          |
| 8   | Laporan + Dasbor pemilik (+ audit log); 8A Laporan, 8B Dasbor                                                   | Selesai                          |
| 8C  | Ekspor laporan PDF/CSV (Penjualan, Produk terjual); ditambahkan di luar rencana awal, bagian pemotongan pertama | Selesai                          |
| 9   | Notifikasi (polling; penanda persetujuan pending)                                                               | Selesai                          |
| 10  | Pegawai: absensi, laporan absensi, upah/komisi, kelola kasir, tarif upah, profil usaha                          | Selesai                          |
| 11  | Promo + data/laporan pelanggan                                                                                  | Selesai                          |
| 12  | Penutup Fase 5: hapus `widget_gallery_page` dan rute `/gallery`, bersihkan sisa kode, `flutter analyze` bersih  | Selesai                          |

Peringatan prediksi (notifikasi `prediction.warning`, `invoice.auto_draft`) dan penanda persetujuan pending dikerjakan di modul 9.
Menu tab Lainnya: pemilik (Persetujuan, Shift, Riwayat transaksi, Notifikasi, Pegawai, Promo, Pelanggan, Profil usaha, Profil, Keluar); kasir (Absensi, Notifikasi, Profil, Keluar).
Definisi selesai satu modul: `flutter analyze` bersih, `flutter test` hijau, dan maksimal 3 cek manual inti di Chrome. Commit terpisah per modul.
Fase 5 ditutup; mulai Fase 6 tidak ada fitur baru, hanya perbaikan bug (tanggal diurus pengguna).

## 7. Wireframe dan Hi-Fi (Google Stitch)

- Stitch menghasilkan referensi visual, bukan kode produksi. Agent menerjemahkan ke Flutter memakai token di bagian 5, bukan menyalin HTML/CSS Stitch.
- Simpan hasil di `docs/design/` (tangkapan layar `NN_layar_wireframe.png` dan `NN_layar_hifi.png`) untuk artikel; nyatakan bahwa desain dibuat dengan alat generatif lalu ditinjau manual.
- Tangkapan layar docs/design diambil dari UI final saat menyiapkan artikel/video.
- Layar kunci saja (6): login, Jual (kasir), sheet Bayar, tutup shift, dasbor pemilik, saran belanja (prediksi). Layar lain mengikuti komponen yang sama.
- Daftar periksa anti "AI slop" sebelum hasil diterima: tanpa gradien, tanpa emoji sebagai ikon, tanpa bayangan pada kartu, tanpa ilustrasi dekoratif, data realistis (bukan lorem/John Doe), satu tombol primer per layar, hanya warna dari bagian 5.1. Bila melanggar, ulangi dengan koreksi spesifik.
- Bila hasil Stitch bertentangan dengan bagian 5, bagian 5 yang berlaku.

## 8. Pertanyaan terbuka

- Kamera barcode di web (pemindai USB sudah didukung: Enter di kolom cari memanggil `?barcode=`).
- Kinerja `BackdropFilter` di Chrome (bagian 5.2) belum diukur sungguh-sungguh.
- `kulak:seed-demo-sales` belum terkonfirmasi membuat void/refund; untuk demo buat lewat alur approval asli.
- PIN kunci layar pemilik tidak dibangun (ditunda).

## 9. Catatan implementasi (pelajaran; ikuti)

- Tombol: tema memakai `minimumSize: Size(0, 48)`, bukan `Size.fromHeight/infinity` (menyebabkan "BoxConstraints forces an infinite width" di dalam Row). `KButton.fullWidth` default true; di Row/tempat lebar tak terbatas pakai false.
- Pencarian: debounce 400 ms; kolom cari di luar bagian yang dibangun ulang AsyncValue; tampilkan data lama saat memuat ulang.
- Model terpisah: produk kasir (9 field, tanpa modal) vs produk pemilik. Kasir tidak pernah memakai field modal/laba.
- Bayar (kontrak tidak punya pratinjau harga): `POST /sales` status=pending, total/promo dari server, lalu `POST /sales/{id}/pay`; menutup sheet Bayar memanggil `/cancel`. Tidak ada hitung harga di Flutter; server menghitung ulang saat dibayar.
- Struk PDF: unduh byte lewat dio (Bearer), buka sebagai Blob URL di tab baru.
- Ganti PIN: `POST /api/me/pin` dengan `current_pin`, `pin`, `pin_confirmation`; setelah sukses `mustChangePin=false`. 429 dipetakan ke pesan Indonesia.
- Refund tunai hanya bisa disetujui bila kasir pengaju punya shift terbuka dan saldo cukup (409); jangan menutup shift kasir sebelum demo approval.
- Tab login: `TabBar` dengan `indicatorSize: tab`, indikator teal (terracotta hanya untuk satu aksi utama).
- Cara debug dengan Claude: kirim galat merah teratas di Console DevTools dan permintaan Network (Payload + Response); tangkapan layar saja sering tidak cukup.
- Isi body request yang tidak ada di 02: agent membaca `backend/app/Http/Requests` dan `Resources` (kode menang bila beda dengan 02).
- Dasbor memakai ulang provider/repository modul report, prediction, dan approval; tidak ada panggilan API ganda. Tiap kartu menangani state sendiri (satu galat tidak mengosongkan dasbor).
- Ekspor laporan: berkas diunduh sebagai byte lewat dio (Bearer); PDF dibuka sebagai Blob URL seperti struk, CSV diunduh sebagai berkas lewat mekanisme kompatibel Web. Angka tidak dihitung di Flutter.
- Notifikasi: polling `GET /notifications/unread-count` tiap 30 detik; berhenti saat logout, jeda saat aplikasi tidak aktif; lonceng di app bar kedua peran; jumlah approval pending (pemilik) diperbarui pada tick yang sama dengan memakai ulang provider approval.
- Ganti PIN wajib: setelah sukses, state session harus diperbarui (instance baru) dan router mengevaluasi ulang redirect agar kasir masuk shell dan tidak menetap di `/change-pin`.
- Provider berstatus per-pengguna (profil, notifikasi, dan sejenisnya) harus di-reset saat logout; profil kasir pernah menampilkan data pemilik pada browser yang sama.
- Galat 500 "Table ... doesn't exist" di Laravel log: migrasi belum dijalankan di database dev `kulak` (test memakai `kulak_test` terpisah). Jalankan `php artisan migrate` (bukan `migrate:fresh`) setelah menarik modul back-end baru.
- Android: aplikasi berhasil dijalankan lewat Debug USB tetapi tidak diuji sistematis. Struk PDF dan ekspor laporan tidak berfungsi di Android (diduga karena mekanisme khusus web, belum dianalisis). Kamera untuk pindai barcode dan foto tidak dibangun. Target demo: Chrome.
