# 05_FRONTEND: Kulak (Fase 5, Flutter)

Versi: 1.1 | Diperbarui: 2026-11-19 | Pedoman arsitektur + desain untuk AI Agent. Kontrak API: 02_SYSTEM_DESIGN. Implementasi back-end: 03_BACKEND.
Legenda: [FINAL] diputuskan | [USULAN] belum disetujui | [PERLU VERIFIKASI] belum terbukti.

## 1. Kondisi awal

- Kode ada: `main.dart`, `core/{config,network,router,storage}`, `features/auth` (data/domain/presentation) dan `features/home`. Semua memakai kontrak lama (login `{token,user}`, tanpa login kasir). Tulis ulang auth mengikuti 02; pertahankan struktur folder dan pola Riverpod.
- pubspec: flutter_riverpod, dio, go_router, shared_preferences. Tambahan (hanya saat dibutuhkan modul, harus mendukung Web): `intl` (format rupiah/tanggal), `flutter_svg` (logo), `fl_chart` (grafik laporan/prediksi), `image_picker` (foto produk), `url_launcher` (buka struk PDF). Pemindai barcode ditunda (prioritas rendah, lihat Master Context bagian 4). [USULAN]
- Target: Chrome (Flutter web) sebagai demo utama; Android opsional. Base URL lewat `--dart-define`.

## 2. Arsitektur [FINAL]

Per fitur: `features/<modul>/{data,domain,presentation}`.

- **Modul penuh** (data + domain + presentation): auth, transaksi, shift, stok (termasuk faktur pembelian), approval (void/refund), prediksi.
  - data: `*_api.dart` (dio), `models/` (DTO + fromJson), `*_repository_impl.dart`.
  - domain: entity (Dart murni), interface repository. `usecase` hanya dibuat bila ada logika bisnis nyata (mis. hitung keranjang, validasi sebelum checkout); selain itu controller memanggil repository langsung.
  - presentation: controller (Riverpod `AsyncNotifier`), `pages/`, `widgets/`.
- **Modul ringkas** (data + presentation, penamaan sama): katalog (produk, kategori, supplier, promo, pelanggan), notifikasi, laporan, pegawai/absensi, profil usaha. Repository konkret tanpa interface, tanpa usecase.
- `core/`: `config`, `network` (dio + interceptor), `router`, `storage`, `theme`, `widgets` (komponen bersama), `utils` (format rupiah, tanggal).
- Aturan: presentation tidak mengimpor `data/`; DTO tidak bocor ke widget (pakai entity di modul penuh, model di modul ringkas); satu berkas satu tanggung jawab; tidak ada logika bisnis di widget.

## 3. State dan galat [FINAL]

- Riverpod `AsyncNotifier`/`AsyncValue`; setiap layar menangani tiga state: loading, error (dengan tombol coba lagi), kosong.
- `core/network` memetakan respons ke `ApiException` bertipe: `Unauthorized` (401), `Forbidden` (403), `NotFound` (404), `Conflict` (409; stok kurang membawa `code`, `product_id`, `available`), `Validation` (422, galat per field `Map<String,List<String>>`), `Network`, `Unknown`.
- 401: hapus token, arahkan ke login. 422: tampilkan di bawah field terkait. 409 stok: pesan jelas di keranjang. Tidak ada `catch` kosong; tidak ada `print`.
- Token di shared_preferences (keterbatasan web dicatat untuk artikel). Interceptor menambah `Authorization: Bearer`.
- Uang integer rupiah, stok integer; format lewat satu fungsi `formatRupiah`.
- Polling notifikasi: interval 30 detik saat aplikasi aktif, berhenti saat logout. [USULAN]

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
| outline    | `#D9D3C7` | Garis tepi kartu/field, pemisah [USULAN]                                 |
| field      | `#FFFFFF` | Isi input field [USULAN]                                                 |
| primary    | `#C85A32` | Aksi utama (Burnt Terracotta): Bayar, Selesaikan, ~10%                   |
| secondary  | `#164E63` | Tombol sekunder, tab/ikon aktif, tautan, badge diskon (Deep Petrol Teal) |
| text       | `#1E242B` | Teks utama dan angka transaksi (Ink Slate)                               |
| textMuted  | `#5B6670` | Teks bantu [USULAN]                                                      |
| success    | `#2F6F4F` | Sukses, stok aman [USULAN]                                               |
| danger     | `#9F1D35` | Galat, void, stok habis [USULAN]                                         |

Aturan:

- Satu tombol primer (terracotta) per layar. Tombol sekunder = teal.
- Kontras (perkiraan saya, verifikasi dengan alat WCAG): teks putih di atas terracotta sekitar 4,2:1, di bawah 4,5:1. Label tombol primer wajib bold dan >= 18 px; bila tidak memadai, gelapkan primary (mis. `#B24D28`). Terracotta di atas linen sekitar 3,9:1, jadi **jangan dipakai untuk teks kecil**. Teal di atas linen/putih aman. [PERLU VERIFIKASI]
- Surface sand nyaris tak terbedakan dari linen: kartu selalu memakai `outline` 1 px.
- Danger sengaja berbeda dari terracotta agar void/hapus tidak tertukar dengan aksi utama. Aksi destruktif memakai tombol outline danger + dialog konfirmasi, selalu dengan ikon dan teks (jangan hanya warna).
- Diskon/promo: badge teal (teks teal di atas tint teal 12%). Tidak ada warna amber lagi.

### 5.2 Glass (minimal)

- Hanya untuk bottom navigation dan bottom sheet/dialog: isi putih 70%, blur sigma 12-16, border putih 60% lebar 1. App bar, kartu, daftar, tabel, keranjang: solid.
- Tanpa gradien latar, tanpa bercak warna, tanpa gambar latar.
- Maksimal 2 `BackdropFilter` aktif per layar. Pada Flutter web (CanvasKit) blur mahal; `GlassContainer` punya flag `blur`, bila lambat ganti ke putih 92% tanpa blur. [PERLU VERIFIKASI di Chrome]

### 5.3 Tipografi, spasi, bentuk

- Font: Plus Jakarta Sans via aset terdaftar di pubspec (bukan unduh saat runtime). Angka uang/jumlah memakai tabular figures, rata kanan. [USULAN] [PERLU VERIFIKASI ketersediaan aset]
- Skala: judul layar 22/700, judul seksi 16/600, isi 14/400, keterangan 12/400, total belanja 28/700.
- Spasi kelipatan 4. Radius: kartu 12, tombol 12, sheet 20, chip 999. Target sentuh >= 48 px.
- Pemisahan dengan garis (outline), bukan bayangan. Bayangan hanya untuk sheet dan FAB.
- Satu set ikon (Material Symbols outlined, bawaan Flutter `Icons.*_outlined`); tanpa emoji sebagai ikon, tanpa ilustrasi dekoratif.
- Responsif: konten maks 480 px di tengah untuk layar telepon; lebar > 900 px (Chrome) memakai dua panel untuk layar Jual (katalog | keranjang) dan Laporan. Semua ukuran lewat konstanta di `core/theme`.

### 5.4 Logo

Logo buatan pengguna: `assets/brand/kulak_mark.svg` (satu berkas; varian mono tidak dipakai). Jangan dibuat ulang atau diubah. Batasan flutter_svg: tanpa filter/mask/CSS/text di SVG. Wordmark "Kulak" (bila perlu) dirender lewat `Text` (font aplikasi), bukan di SVG.

### 5.5 Widget bersama (`core/widgets`, dibuat sebelum modul pertama)

`GlassContainer` (nav/sheet saja), `KButton` (primary/secondary/danger/text, state loading), `KTextField` (label, galat per field, varian PIN dan rupiah), `KCard` (surface sand + outline), `KBadge` (stok, status, diskon), `StateView` (loading / error+coba lagi / kosong), `KBottomSheet`, `KConfirmDialog`, `MoneyText`, `KLogo`, `AppScaffold` (latar linen + app bar solid). Modul memakai komponen ini; dilarang menata warna/radius langsung di halaman.

## 6. Urutan modul dan definisi selesai [USULAN]

0. Fondasi: `core/theme`, `core/widgets`, `ApiException`, interceptor, router berbasis peran, shell dua peran.
1. Auth: registrasi + OTP, login pemilik, login kasir (username+PIN), ganti PIN wajib, profil.
2. Katalog (produk, kategori, supplier) -> 3. Shift -> 4. Transaksi (keranjang, bayar tunai/QRIS, struk, riwayat, tertunda) -> 5. Stok + faktur -> 6. Approval void/refund -> 7. Prediksi (inti pembeda; prioritaskan sebelum laporan) -> 8. Laporan + dasbor -> 9. Pegawai + notifikasi + promo/pelanggan.

Satu modul dianggap selesai bila: `flutter analyze` bersih, dan 3 langkah cek manual di Chrome (alur utama, satu kasus galat, satu cek peran). Commit terpisah per modul.
Bila waktu mepet, potong sesuai Master Context bagian 4; feature freeze awal minggu ke-5.

## 7. Aturan untuk agent

1. Baca 05_FRONTEND, 02 (kontrak modul terkait), dan berkas kode modul sebelum menulis.
2. Ikuti token dan widget bersama; jangan menambah paket di luar bagian 1 tanpa izin.
3. Jangan mengubah back-end. Bila kontrak tidak cocok, laporkan, jangan menebak field.
4. Jangan menjalankan test, build, atau git; tulis widget test hanya untuk logika inti (controller, pemetaan galat).
5. Kode dan nama berkas dalam bahasa Inggris, teks antarmuka dalam bahasa Indonesia.

## 8. Wireframe dan Hi-Fi (Google Stitch)

- Stitch menghasilkan referensi visual, bukan kode produksi. Agent menerjemahkan ke Flutter memakai token di bagian 5, bukan menyalin HTML/CSS Stitch.
- Simpan hasil di `docs/design/` (tangkapan layar `NN_layar_wireframe.png` dan `NN_layar_hifi.png`) untuk artikel; nyatakan bahwa desain dibuat dengan alat generatif lalu ditinjau manual.
- Layar kunci saja (6): login, Jual (kasir), sheet Bayar, tutup shift, dasbor pemilik, saran belanja (prediksi). Layar lain mengikuti komponen yang sama.
- Daftar periksa anti "AI slop" sebelum hasil diterima: tanpa gradien, tanpa emoji sebagai ikon, tanpa bayangan pada kartu, tanpa ilustrasi dekoratif, data realistis (bukan lorem/John Doe), satu tombol primer per layar, hanya warna dari bagian 5.1. Bila melanggar, ulangi dengan koreksi spesifik.
- Bila hasil Stitch bertentangan dengan bagian 5, bagian 5 yang berlaku.

## 9. Pertanyaan terbuka

- Foto produk lintas origin di Flutter web (`/api/media/...`).
- Kamera barcode di web (pemindai USB aman).
- Tampilan struk PDF di web (buka tab baru via `url_launcher`).
- Kinerja `BackdropFilter` di Chrome (bagian 5.2).
