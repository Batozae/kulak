# 06_TESTING

Diperbarui: 2026-12-08 | Fase 6 (pengujian sederhana). Tidak ada fitur baru; hanya perbaikan bug. Kontrak dan aturan bisnis rujukan: 02_SYSTEM_DESIGN.

## 1. Lingkup dan batasan

- Yang dilakukan: rekap test otomatis, 12 skenario uji inti lintas peran, catatan bug.
- Yang tidak dilakukan: black box oleh pihak lain, SUS, uji konkurensi checkout, test struk PDF, ukuran cakupan (coverage). Uji sistematis di HP fisik tidak dilakukan (lihat bagian 5).
- Penguji = pengembang sendiri (bias; bukan pengujian independen). Lulus berarti skenario yang ditulis berjalan sesuai harapan, bukan sistem bebas bug.
- Data prediksi (skenario 10) berasal dari simulasi.

## 2. Rekap test otomatis

| Alat               | Hasil                                 | Keterangan                                                                           |
| ------------------ | ------------------------------------- | ------------------------------------------------------------------------------------ |
| `php artisan test` | 163 lulus, 863 assertion, 23,20 detik | MySQL `kulak_test`; 2 di antaranya ExampleTest bawaan Laravel                        |
| `flutter test`     | 88 lulus                              | Cakupan isi test: core (network, router, utils), features (all), format_rupiah_test. |
| `flutter analyze`  | No issues found                       | Analisis statis, bukan pengujian perilaku                                            |

Cakupan test back-end per area (nama kelas di `tests/Feature`): Auth/OTP, akses bisnis, kasir, katalog, data harian prediksi, pegawai, forecast, notifikasi, evaluasi prediksi, prediksi tahap C, laporan (A/B), ekspor laporan, seed demo, shift, stok+faktur, transaksi, void/refund+approval.

## 3. Skenario uji inti (manual)

Lingkungan: Chrome (Flutter web) + Laravel lokal; data dev dari seeder. Penguji: pengembang. Tanggal uji: 5 Desember 2026. Hasil aktual: sesuai harapan pada seluruh skenario; status Lulus.

| ID  | Peran            | Langkah                                                                                                         | Hasil diharapkan                                                                                                                                                                                                 | Status |
| --- | ---------------- | --------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| S01 | Pemilik          | Daftar dengan email, masukkan OTP 6 digit, lalu login email+password                                            | Akun dan bisnis terbuat setelah OTP benar; login mengembalikan token; OTP salah/kedaluwarsa/terpakai ditolak (422)                                                                                               | Lulus  |
| S02 | Pemilik, Kasir   | Pemilik membuat kasir (PIN sementara tampil sekali); kasir login username+PIN; coba buka fitur lain; ganti PIN  | Kasir diblokir (`pin_change_required`) sampai PIN diganti; setelah ganti PIN fitur kasir terbuka                                                                                                                 | Lulus  |
| S03 | Pemilik          | Buat faktur pembelian draft (supplier, item, harga beli), lalu terima                                           | Stok bertambah sekali; avg_cost = rata-rata tertimbang (02 §6.3); faktur berstatus diterima dan tidak bisa diubah; tercatat di audit log                                                                         | Lulus  |
| S04 | Kasir            | Buka shift (modal awal), checkout tunai, buka struk PDF, kas masuk/keluar, tutup shift dengan kas fisik berbeda | Stok berkurang; invoice `INV-YYYYMMDD-####`; struk PDF terbuka; saldo/selisih tersembunyi saat shift open lalu tampil di respons penutupan; catatan wajib bila selisih != 0; pemilik menerima notifikasi selisih | Lulus  |
| S05 | Kasir            | Checkout dengan promo aktif, bayar QRIS                                                                         | Diskon dihitung server sesuai aturan promo (02 §6.2); QRIS harus pas; tanpa kembalian                                                                                                                            | Lulus  |
| S06 | Kasir            | Checkout dengan qty melebihi stok                                                                               | Ditolak 409 `insufficient_stock` (memuat `available`); stok dan kas tidak berubah                                                                                                                                | Lulus  |
| S07 | Kasir, Pemilik   | Kasir ajukan refund/void; pemilik menyetujui (dan satu kali menolak dengan catatan)                             | Setuju: stok kembali, kas refund tercatat (tunai), status transaksi sesuai; tolak: catatan wajib dan tidak ada perubahan stok/kas; kasir menerima notifikasi keputusan                                           | Lulus  |
| S08 | Kasir            | Buka daftar produk; akses menu laporan/prediksi/stok/faktur (UI dan API)                                        | Produk hanya 9 field (tanpa modal); tidak ada akses ke laporan/prediksi/stok/faktur (403); `cost_total` dan `cost_snapshot` tidak muncul                                                                         | Lulus  |
| S09 | Pemilik bisnis B | Akses data bisnis A lewat ID (produk, kasir, faktur, transaksi)                                                 | Dibalas 404                                                                                                                                                                                                      | Lulus  |
| S10 | Pemilik          | Jalankan `kulak:predict`; buka tab Perlu Belanja; buat draf faktur dari saran; cek notifikasi                   | Saran muncul untuk produk dengan stok <= reorder point; draf per supplier (source=auto); notifikasi stok rendah/draf terkirim sekali per hari                                                                    | Lulus  |
| S11 | Pemilik          | Ekspor laporan Penjualan dan Produk terjual (PDF dan CSV) untuk rentang yang sama dengan tampilan laporan       | Berkas terunduh dengan nama `laporan-...`; angka sama dengan laporan di layar dan transaksi sumber                                                                                                               | Lulus  |
| S12 | Kasir, Pemilik   | Kasir clock in/out; pemilik membuka laporan absensi dan upah/komisi                                             | Clock in dua kali -> 409; jam, upah, dan komisi sesuai rumus 02 §6.7 (dari shift, dibatasi 12 jam)                                                                                                               | Lulus  |

### 3.1 Bukti screenshot

Simpan di `docs/testing/` dengan nama `S04-a.png`, `S04-b.png`, dst. Tutup/blur token, PIN, dan email pribadi. Wajib = harus ada sebelum artikel ditulis; Disarankan = ambil bila sempat; Opsional = cukup teks.

| ID            | Prioritas  | Yang ditangkap                                                                                                                            |
| ------------- | ---------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| S04           | Wajib      | (a) struk PDF terbuka; (b) layar shift saat open (saldo/selisih tersembunyi bagi kasir); (c) hasil tutup shift dengan selisih dan catatan |
| S07           | Wajib      | (a) kartu approval di sisi pemilik; (b) transaksi berstatus void/refund; (c) catatan kas refund atau stok kembali                         |
| S08           | Wajib      | (a) Cukup halaman produk kasir, sisanya bisa dijelaskan langsung di artikel saja tanpa screnshot.                                         |
| S10           | Wajib      | (a) tab Perlu Belanja; (b) draf faktur otomatis; (c) notifikasi. Ini inti pembeda Kulak                                                   |
| S03           | Disarankan | Stok dan avg_cost produk sebelum dan sesudah faktur diterima; faktur berstatus diterima                                                   |
| S06           | Disarankan | Pesan galat stok tidak cukup                                                                                                              |
| S09           | Disarankan | Respons 404 akses lintas bisnis                                                                                                           |
| S11           | Disarankan | Layar laporan berdampingan dengan PDF/CSV hasil ekspor (angka sama)                                                                       |
| S02           | Disarankan | Layar wajib ganti PIN pada login pertama kasir                                                                                            |
| S01, S05, S12 | Opsional   | Cukup teks; ambil bila sudah ada dari bahan video                                                                                         |

## 4. Catatan bug

Hanya bug yang benar-benar ditemukan dan diperbaiki yang dicantumkan.

| No  | Bug                                                                         | Dampak                                       | Perbaikan                       | Diuji ulang                                                                                            |
| --- | --------------------------------------------------------------------------- | -------------------------------------------- | ------------------------------- | ------------------------------------------------------------------------------------------------------ |
| B1  | `ProductDailySaleRepository::actualsBetween` memfilter `is_simulated=false` | Prediksi vs realisasi kosong                 | Filter dihapus                  | Halaman Prediksi vs Realisasi tidak tampil dengan jelas karena filter, sehingga fungsi filter dihapus. |
| B2  | Resource sale kehilangan percabangan pemilik/kasir                          | Risiko `cost_total`/`cost_snapshot` ke kasir | Percabangan peran dipertahankan | Test "cashier cannot see cost total and cost snapshot"                                                 |
| B3+ | [ISI bila ada bug lain dari Fase 5/6]                                       |                                              |                                 |                                                                                                        |

## 5. Percobaan di HP Android (bukan pengujian sistematis)

Aplikasi berhasil dibangun (debug) dan dijalankan di satu HP Android lewat Debug USB. Tidak ada skenario uji sistematis di HP; seluruh hasil uji di bagian 3 berasal dari Chrome. Temuan: struk PDF dan ekspor laporan tidak berfungsi di Android (diduga karena mekanisme khusus web; belum dianalisis). Dinyatakan sebagai batasan: struk dan ekspor hanya pada versi web. Kamera (pindai barcode, foto dari kamera) tidak dibangun; pemindai USB didukung di web.

## 6. Pernyataan keterbatasan untuk artikel

- Seluruh skenario dijalankan pengembang; tidak ada penguji independen.
- Test otomatis tidak mengukur cakupan kode; angka lulus tidak berarti bebas bug.
- Tidak ada uji konkurensi checkout; perlindungan stok (`lockForUpdate`, idempotency_key) belum dibuktikan oleh test paralel.
- Struk PDF hanya dicek manual.
- Evaluasi dan prediksi memakai data simulasi.
- Versi Android hanya dijalankan, tidak diuji sistematis; struk PDF dan ekspor laporan tidak berfungsi di Android. Target pengujian dan demo: Chrome.
