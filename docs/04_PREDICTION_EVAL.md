# 04_PREDICTION_EVAL

Sumber: `evaluation_1_2026-11-13.json` (`kulak:evaluate 1 --test-days=28 --as-of=2026-11-13`). Data simulasi seed 42, 120 hari (2026-07-16 s.d. 2026-11-12). Tests: 157 lulus. Status: **Fase 4 selesai.**

## 1. Setup dan parameter

| Komponen | Nilai |
|---|---|
| Cakupan | 10 dari 12 produk. Id 3 dan 12 dikecualikan: simulator sengaja membuat dua produk baru dengan 7 sampai 14 hari data. |
| Evaluasi | Latih 56 hari, uji kronologis 28 hari, 4 origin × horizon 7 hari, hanya hari non-stockout |
| Data latih | Hari stockout diimputasi (rata-rata 7 hari non-stockout sebelumnya), nilai dipotong di P95 |
| Cadangan | Kurang dari 14 hari non-stockout memakai `simple_rule` (tidak terpilih pada evaluasi ini) |
| Seleksi model | Backtest 4 origin (28, 21, 14, 7 hari sebelum as-of), WAPE terendah menang, seri jatuh ke moving average |
| Moving average | Rata-rata 7 hari terakhir |
| Exp smoothing | alpha 0,3 tetap, level datar |
| Seasonal naive | Rata-rata hari-sama-pekan dalam 28 hari terakhir |
| Stok pengaman | ceil(z · σ · √lead), z = 1,65 (≈ tingkat layanan 95%), σ = simpangan baku harian non-stockout |
| Reorder point | ceil(laju · lead) + stok pengaman |
| Lead / cover | Lead 2 atau 3 hari (pemasok), cover 4 sampai 10 hari (per produk). Bawaan config: 3 dan 7. |
| Keyakinan | Tinggi: ≥28 hari dan WAPE ≤ 0,35. Sedang: ≥14 hari dan WAPE ≤ 0,60. WAPE-nya adalah yang terbaik dari tiga model, jadi cenderung optimistis. |

**Simulator:**

- Laju dasar acak 1 sampai 20 unit per produk
- Tren +12% sepanjang periode
- Faktor akhir pekan ×1,35
- Noise seragam 0,65 sampai 1,35
- Lonjakan 5% (×2 atau ×3)
- Hari nol 3%
- Pekan stok habis berpeluang 13% (2 sampai 5 hari, penjualan tersensor)

Pola mingguan dibuat oleh penulis, sehingga model musiman diuntungkan sejak awal.

**Baseline:**

- Naif = penjualan hari terakhir yang ditahan 7 hari
- Rata-rata sederhana = rata-rata semua hari non-stockout sebelum origin (tanpa pemotongan P95)

## 2. Akurasi (271 observasi)

| Metode | MAE | WAPE |
|---|---|---|
| Adaptif | 3,30 | 28,2% |
| Naif | 5,05 | 43,1% |
| Rata-rata sederhana | 3,24 | 27,6% |

- Adaptif lebih baik dari naif di 9 dari 10 produk, tetapi dari rata-rata sederhana hanya di 2 (Gula, Beras). Total galat absolut adaptif sekitar 2% lebih besar. Selisih sekecil itu dari satu seed tidak bisa disebut lebih baik atau lebih buruk secara andal.
- Naif adalah baseline lemah, jadi mengalahkannya tidak banyak berarti.
- Pilihan model berganti antar origin pada 6 dari 10 produk (hanya produk 2, 6, 9, 11 yang konsisten). Dari 40 pilihan: seasonal 19, moving average 12, exp smoothing 9. Pilihan pada origin terakhir: moving average 4, seasonal 4, exp smoothing 2.
- Perkiraan kasar batas bawah WAPE untuk generator ini sekitar 23% (hitungan tangan, **perlu verifikasi**). Jika benar, ruang perbaikan model hanya sekitar 5 poin.

## 3. Kebijakan stok (simulasi kontinu 28 hari, stok awal sama)

| Metrik | Ambang tetap (`min_stock`) | Ambang adaptif (reorder point) | Kontrol: ambang tetap setara |
|---|---|---|---|
| Hari stok habis | 46 | 10 | 8 |
| Kejadian stok habis | 20 | 8 | 7 |
| Pesanan | 31 | 36 | 37 |
| Unit tak terpenuhi | 524 | 99 | 76 |
| Rata-rata stok akhir hari | 37,1 | 48,2 | 47,5 |

- **Adaptif vs `min_stock`:** hari stok habis turun 78% dan unit tak terpenuhi turun 81%. Biayanya pesanan naik 16% dan stok rata-rata naik 30%. Adaptif lebih baik di 8 produk dan seri di 2 (Floridina dan Aqua, yang `min_stock`-nya sudah mendekati reorder point). Tidak ada produk yang lebih buruk dalam hari stok habis.
- **Adaptif vs kontrol:** hasilnya hampir sama (10 vs 8 hari, 36 vs 37 pesanan). Sama atau hampir sama di 6 produk, kontrol lebih baik di 3, adaptif lebih baik di 1. Manfaatnya berasal dari level ambang (laju × lead + stok pengaman), bukan dari perubahan ambang tiap pekan. Kontrol memakai rata-rata ambang sepanjang uji (sedikit hindsight), jadi ia pembanding analitis, bukan kebijakan yang bisa dijalankan.
- Adaptif masih menyisakan 10 hari stok habis (3,6% dari 280 hari-produk).

## 4. Rumusan artikel

- "Pada data simulasi, model adaptif menurunkan WAPE dari 43,1% (naif) menjadi 28,2%, tetapi tidak lebih baik daripada rata-rata sederhana (27,6%)."
- "Pada `min_stock` seeder, pemicu pesan berbasis reorder point mengurangi hari stok habis 78% dengan 16% lebih banyak pesanan dan stok rata-rata 30% lebih tinggi. Tidak ada perbedaan berarti dibanding ambang tetap yang disetel ke level yang sama."
- Hindari: "seleksi model meningkatkan akurasi", "peramalan adaptif lebih baik dari ambang tetap" tanpa kualifikasi, dan klaim apa pun pada data nyata.

## 5. Keterbatasan

- Data simulasi dengan pola yang dibuat penulis, satu seed, 10 produk, tanpa ukuran ketidakpastian.
- `min_stock` seeder bukan baseline yang disetel pemilik toko sungguhan. Pada produk yang `min_stock`-nya sudah memadai, adaptif tidak menambah apa pun.
- Biaya simpan, harga, dan margin tidak dimodelkan, hanya jumlah unit.
- Satu pesanan terbuka per produk, jumlah pesan sama untuk semua kebijakan.
- Imputasi hari stockout dan baseline tidak setara jendelanya (lihat bagian 1).
