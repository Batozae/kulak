# 02_SYSTEM_DESIGN

Diperbarui: 2026-12-01 | Rancangan final sesuai back-end yang sudah selesai (Fase 3); penyesuaian kecil dari implementasi Fase 5. Dokumen ini satu-satunya sumber kontrak API, skema, dan aturan bisnis.

## 1. Use case

Pemilik: daftar+OTP, kelola usaha/profil, kelola kasir dan tarif upah/komisi, kelola produk/kategori/supplier/promo, setujui/tolak void-refund, tutup paksa shift, faktur pembelian (buat/terima), opname, kurangi stok, prediksi dan papan akurasi, laporan, audit log, absensi (lihat), notifikasi.
Kasir: login username+PIN (ganti PIN pertama), kunci layar, absen, buka/tutup shift, transaksi (keranjang, barcode, promo, tunai/QRIS, struk, tunda), kas masuk/keluar, ajukan void/refund, tambah pelanggan (ubah data: pemilik), riwayat, notifikasi.
Sistem (Scheduler): agregasi harian, prediksi, draf faktur otomatis, notifikasi prediksi.
Kasir TIDAK menerima field modal/laba (avg_cost, cost_snapshot, unit_cost, cost_total, laba) dan tidak mengakses prediksi/laporan/faktur/stok. Pemilik tidak membuka shift dan tidak bertransaksi.

## 2. ERD (28 tabel)

Semua tabel kecuali businesses punya business_id (otp_codes dikecualikan). Uang integer rupiah. Zona Asia/Jakarta.

- businesses: name, address, phone
- users: business_id, role(owner/cashier), name, email(nullable,unik), username(nullable,unik global, 3-30 karakter huruf kecil/angka/tanda baca terbatas; regex persis di Form Request), password, pin(hash), must_change_pin, is_active
- otp_codes: email, code_hash, payload(data pendaftaran tertunda), expires_at, attempts, used_at (tanpa business_id)
- cashier_pay_settings: user_id, hourly_rate, commission_pct, effective_from
- categories: name
- suppliers: name, phone, lead_time_days (default 3)
- products: category_id, supplier_id, barcode(unik per bisnis), name, sell_price, avg_cost, stock_qty(cache), unit(default pcs, label), image_path, min_stock, target_cover_days (default 7), first_stocked_at, is_active
- customers: name, phone (keduanya wajib; phone unik per bisnis)
- promos: name, type(percent/nominal), scope(product/transaction), product_id, value, min_purchase, starts_at, ends_at, is_active
- stock_movements: product_id, type(sale/return/purchase/opname/manual), qty_change(bertanda), unit_cost, stock_after, ref_type, ref_id, reason, user_id
- stock_opnames: user_id, note; stock_opname_items: opname_id, product_id, system_qty, counted_qty, diff, reason
- sales: shift_id, cashier_id, customer_id(nullable), promo_id, invoice_no, status(pending/completed/cancelled/voided), subtotal, discount_total, total, cost_total, paid_total, change_amount, completed_at, idempotency_key
- sale_items: sale_id, product_id, name_snapshot, qty, price, cost_snapshot, discount, promo_id
- sale_payments: sale_id, method(cash/qris), amount, reference
- sale_returns: sale_id, approval_request_id, type(void/refund), reason, refund_amount, refund_method(cash/qris), shift_id(nullable; shift kasir pengaju saat disetujui)
- sale_return_items: return_id, sale_item_id, qty, amount
- shifts: user_id, opened_at, closed_at, opening_cash, expected_cash, counted_cash, difference, status(open/closed/force_closed), closed_by, close_note, open_lock (unik user_id+open_lock)
- cash_movements: shift_id, type(in/out/refund/sale), amount, reason, ref_type, ref_id
- attendances: user_id, clock_in, clock_out, note, open_lock (satu absensi terbuka per kasir)
- product_daily_sales: product_id, date, qty_sold, revenue, stockout_flag, is_simulated (unik product_id+date)
- restock_predictions: product_id, computed_on, model, daily_rate, days_left, safety_stock, reorder_point, suggested_qty, est_cost, confidence, fallback_used
- forecast_backtests: product_id, computed_on, model, window_start, window_end, mae, wape, selected
- purchase_invoices: supplier_id, reference_no(opsional), status(draft/received), source(manual/auto), invoice_date, received_at, total, created_by; purchase_invoice_items: invoice_id, product_id, qty, unit_cost
- approval_requests: type(void/refund), requested_by, status(pending/approved/rejected), subject_type, subject_id(sale), payload, decided_by, decided_at, note
- audit_logs: user_id, action, subject_type, subject_id, before, after
- notifications: user_id(wajib; satu baris per penerima), type, title, body, data, read_at

## 3. Konvensi API

Prefix `/api`, Bearer (Sanctum, token 24 jam). Sukses `{data}`; daftar `{data, meta:{current_page,per_page,total,last_page}}`; login `{data:{token,user}}`; validasi 422 `{message, errors}`; 401 tanpa token; 403 peran salah; 404 data tidak ada atau milik bisnis lain; 409 konflik status/stok (stok: `{message, code:"insufficient_stock", product_id, available}`); 429 throttle. Kasir dengan `must_change_pin=true` diblokir (403 kode `pin_change_required`) kecuali GET /me, POST /me/pin, POST /logout. Peran: O pemilik, K kasir.

## 4. Kontrak API

- Publik: POST /register, /register/verify, /register/resend, /login (email+password), /login/cashier (username+PIN, throttle); GET /media/products/{business_id}/{filename}.
- Akun: POST /logout; GET,PUT /me; POST /me/pin (body kasir: current_pin, pin, pin_confirmation), /me/pin/verify (kunci layar; PIN pemilik opsional); GET /business (semua), PUT /business (O); GET,POST /cashiers; PUT /cashiers/{id}; POST /cashiers/{id}/reset-pin (PIN sementara tampil sekali, mencabut token); GET,PUT /cashiers/{id}/pay-setting (semua O).
- Katalog: /categories, /suppliers, /promos (GET semua; POST/PUT/DELETE O; kategori/supplier 409 bila dipakai produk; promo dinonaktifkan); /customers (GET, POST semua; PUT O; tanpa DELETE); /products?q=&category_id=&barcode= (GET semua; POST/PUT/DELETE O, DELETE=nonaktifkan; stock_qty read-only; avg_cost via PUT hanya saat stok 0); POST,DELETE /products/{id}/image (O; jpg/png/webp maks 2 MB). POST/PUT /categories menerima product_ids[]. Kasir melihat produk hanya 9 field: id, category_id, barcode, name, sell_price, stock_qty, unit, image_url, is_active.
- Shift/Kas: K: POST /shifts/open, GET /shifts/current, POST /shifts/current/close, POST /cash-movements; O: POST /shifts/{id}/force-close (catatan wajib); semua: GET /shifts, /shifts/{id}, /shifts/{id}/cash.
- Transaksi: K: POST /sales (checkout atau status=pending; idempotency_key), POST /sales/{id}/pay, POST /sales/{id}/cancel (pending saja); semua: GET /sales, /sales/{id}, /sales/{id}/receipt (PDF 80 mm, completed saja). Kasir melihat transaksi miliknya + semua pending bisnis. Resource sale memuat `return_request` (type, status, reason, note keputusan) dan `returns` (type, refund_amount, refund_method); `cost_total` dan `items[].cost_snapshot` hanya untuk pemilik.
- Void/refund: K: POST /sales/{id}/return-requests (body: type void|refund, reason, items[{sale_item_id, qty}] untuk refund); O: GET /approvals?status=pending|approved|rejected, POST /approvals/{id}/approve (note opsional), POST /approvals/{id}/reject (note wajib).
- Stok (O): GET /stock/movements; POST /stock/adjustments (hanya mengurangi, alasan wajib); GET,POST /stock/opnames; GET /stock/opnames/{id}; GET /inventory/summary.
- Faktur pembelian (O): GET,POST /purchase-invoices; GET,PUT,DELETE /purchase-invoices/{id} (PUT/DELETE draft saja); POST /purchase-invoices/{id}/receive; POST /purchase-invoices/from-suggestions (body opsional supplier_id, product_ids[]).
- Prediksi (O): GET /predictions?needs_restock=1&supplier_id=&abc=&page=; GET /predictions/{product} (prediksi terbaru + backtests + history 30 hari); GET /predictions/vs-actual?product_id=&days= (maks 60); GET /predictions/accuracy; GET /abc; POST /predictions/recompute.
- Laporan (O; parameter from, to format Y-m-d, default 30 hari terakhir, maks 366 hari): GET /reports/{summary, comparison, trend?granularity=day|week|month, by-category, products-sold?sort=qty|revenue|profit&limit=, discounts, voids, cash, customers?sort=spend|transactions&limit=, attendance, commissions}; GET /audit-logs?action=&user_id=&from=&to=&page=.
- Ekspor laporan (O; param from, to, maks 366 hari seperti laporan JSON; format=pdf|csv wajib): GET /reports/summary/export (Penjualan: KPI + per kategori) dan GET /reports/products-sold/export?sort=qty|revenue|profit. Respons berkas (application/pdf atau text/csv) dengan Content-Disposition `laporan-penjualan_{from}_{to}.{ext}` / `laporan-produk-terjual_{from}_{to}.{ext}`; kasir 403; format salah atau rentang >366 hari 422. Angka berasal dari Service laporan JSON yang sama.
- Notifikasi (semua peran, milik sendiri): GET /notifications?unread=1, GET /notifications/unread-count, POST /notifications/{id}/read, POST /notifications/read-all (klien polling).
- Absensi: K: POST /attendance/clock-in, /attendance/clock-out; semua: GET /attendance?user_id=&from=&to= (kasir hanya miliknya).

## 5. Diagram status

Shift: open --close--> closed | open --force-close (pemilik, catatan wajib)--> force_closed. Satu shift open per kasir.
Sale: [POS] --bayar--> completed --approval void--> voided | [POS] --tunda--> pending --pay--> completed | pending --cancel--> cancelled | completed --refund sebagian--> tetap completed (ada sale_returns); voided bila seluruh qty semua item sudah kembali.
Faktur: draft --receive--> received (tidak bisa diubah/dibatalkan).
Approval: pending --approve--> approved (membuat sale_returns) | pending --reject--> rejected.

## 6. Aturan lintas modul

1. **Checkout** (satu DB::transaction): shift open wajib (409); produk dikunci urut id; stok kurang -> 409; harga dan promo dihitung server (harga/diskon klien diabaikan); simpan cost_snapshot = avg_cost; invoice `INV-YYYYMMDD-####` (WIB); movement type sale; cash_movements type sale = total (tunai). Tunai >= total (kembalian), QRIS harus pas. POST /sales idempoten lewat idempotency_key (replay 200); /pay idempoten berdasarkan status. Transaksi pending: tanpa potong stok/shift/invoice, harga dan promo dihitung ulang saat dibayar, kasir mana pun boleh membayar. Tidak ada endpoint pratinjau harga: layar Bayar membuat pending lebih dulu, memakai total/promo dari respons, lalu /pay; menutup sheet memanggil /cancel.
2. **Promo**: satu terbaik per cakupan (produk, transaksi), kedua cakupan bertumpuk. Promo produk: min_purchase vs subtotal baris; persen = floor(subtotal*value/100); nominal = min(value,harga)*qty. Promo transaksi: min_purchase vs subtotal sebelum diskon, dihitung atas subtotal setelah diskon produk. Seri dimenangkan id terkecil. Diskon transaksi tidak dialokasikan ke item.
3. **Faktur**: receive menghitung avg_cost = round((stok_lama*avg_lama + qty*harga_baru)/(stok_lama+qty)), movement purchase, first_stocked_at bila kosong, audit log. Satu produk sekali per faktur (422); harga jual tidak berubah otomatis.
4. **Opname**: system_qty diambil saat pengiriman; alasan wajib bila selisih != 0; boleh sebagian; final; selisih dicatat sebagai movement type opname bernilai avg_cost.
5. **Shift/kas**: expected_cash = opening + sale + in - out - refund; difference = counted - expected; catatan wajib bila selisih != 0; kas keluar <= saldo kas. Blind close: kasir tidak melihat expected/difference selama shift open (muncul di respons penutupan); pemilik selalu melihat. Maks durasi untuk upah 12 jam (`config('kulak.shift_max_hours')`), bukan penutupan otomatis.
6. **Void/refund**: pengajuan hanya oleh kasir pemilik sale completed; satu pengajuan pending per sale; void hanya bila belum ada return; refund_method = metode bayar asli. Approve (satu transaksi DB): validasi ulang sisa qty; stok kembali (type return, unit_cost = cost_snapshot, avg_cost tetap); refund tunai butuh shift open milik kasir pengaju (tidak ada -> 409) dan nominal <= saldo kas shift itu (409), dicatat cash_movements type refund; refund QRIS tanpa cash movement; sale voided bila seluruh qty kembali. Nominal parsial = nilai bersih item (setelah diskon baris) dikurangi porsi proporsional diskon transaksi (floor); sisa pembulatan di item terakhir; kumulatif <= sales.total; void penuh = sales.total. Approve note opsional; reject note wajib; keputusan ulang -> 409.
7. **Upah/komisi** (laporan, dihitung saat diminta, tidak disimpan): dari shift, bukan absensi. Jam = durasi shift dibatasi 12 jam (shift open dihitung sampai sekarang); tarif = baris cashier_pay_settings terbaru dengan effective_from <= opened_at; omzet = net_sales shift; upah = round(hourly_rate*jam); komisi = round(commission_pct/100*omzet); tanpa tarif -> 0 + flag `no_pay_setting`.
8. **Audit log wajib**: cashier.reset_pin, pay_setting.update, product.price_update, shift.force_close, stock.adjust, stock.opname, purchase_invoice.receive, approval.approve, approval.reject. AuditLogger membuang pin/password/code_hash/temp_pin.
9. **Notifikasi** (satu baris per penerima): approval.requested (pemilik), approval.decided (kasir pengaju), stock.low (pemilik; hanya saat stok melintas dari di atas ke <= min_stock > 0, dipicu di StockLedgerService), cash.difference (pemilik; tutup shift berselisih), invoice.auto_draft dan prediction.warning (pemilik; satu per bisnis per hari).
10. **Login**: pemilik email+password (PIN hanya kunci layar, opsional); kasir username+PIN, wajib ganti PIN pertama. OTP 6 digit ter-hash, 5 menit, sekali pakai, maks 5 percobaan, via email (dev: driver log). Reset PIN dan nonaktifkan kasir mencabut token.
11. **Pelanggan** opsional di transaksi; data tersimpan wajib nama + telepon; tanpa poin/loyalti.

## 7. Prediksi (ringkas; nilai aktual parameter ada di kode)

- **Data harian**: Scheduler mengisi product_daily_sales dari sale completed (voided dikecualikan, refund parsial dikurangi), termasuk hari 0 penjualan untuk produk aktif sejak first_stocked_at. stockout_flag = ada movement hari itu dengan stock_after 0 atau stok akhir hari 0 (penjualan tersensor, bukan permintaan nol). Baris simulasi (is_simulated=true) tidak ditimpa agregator; simulator tidak menimpa baris nyata.
- **Model per produk**: jendela latih 56 hari; kandidat moving average (7 hari), exponential smoothing (alpha 0.3), naif musiman (4 minggu); seleksi lewat uji mundur rolling-origin 28 hari (WAPE terendah, hari stockout dikeluarkan); hari stockout pada data latih diimputasi (rata-rata 7 hari non-stockout sebelumnya); lonjakan di-winsorize persentil 95; produk < 14 hari data non-stockout memakai aturan sederhana (confidence low, fallback_used).
- **Hasil**: daily_rate (rata-rata ramalan 7 hari); safety_stock = ceil(z*sigma*sqrt(lead_time)), z=1.65; reorder_point = ceil(daily_rate*lead_time)+safety_stock; days_left = stok/daily_rate; suggested_qty = max(0, ceil(daily_rate*(lead_time+target_cover))+safety_stock-stok); est_cost = suggested_qty\*avg_cost. Confidence: high (>= 28 hari dan WAPE <= 0.35), medium (>= 14 hari dan WAPE <= 0.6), selain itu low. needs_restock = stock_qty <= reorder_point.
- **Faktur otomatis** (from-suggestions dan `kulak:auto-draft`): per supplier, source=auto, draft; melewati produk tanpa supplier dan produk yang sudah ada di faktur draft.
- **ABC**: dari revenue 90 hari; A kumulatif <= 80%, B <= 95%, sisanya C.
- **vs-actual**: membandingkan daily_rate dengan rata-rata aktual 7 hari setelah computed_on (agregat, bukan per hari); memakai data simulasi karena data nyata sedikit. **accuracy**: backtest terpilih terbaru per produk.

## 8. Laporan (definisi baku)

- Penjualan = sale completed atau voided berdasarkan completed_at. gross_sales = Σ total; refunds_total = Σ refund_amount dikaitkan ke tanggal penjualan; net_sales = gross_sales - refunds_total (void sudah termasuk, jangan kurangi dua kali).
- cogs = Σ cost_total - Σ(qty retur × cost_snapshot); gross_profit = net_sales - cogs; margin_pct = gross_profit/net_sales×100.
- transactions = jumlah completed; voided_count = jumlah voided; avg_basket = net_sales/transactions.
- Laporan by-category memuat catatan bahwa jumlah kategori bisa sedikit melebihi net_sales (diskon transaksi tidak dialokasikan). Laporan voids berdasarkan created_at retur.
- Ekspor laporan: PDF A4 (nama usaha, periode, waktu cetak Asia/Jakarta; Produk terjual maks 500 baris + catatan bila terpotong). CSV: UTF-8 BOM, pemisah `;`, uang bilangan bulat rupiah polos, persen berdesimal koma. Tidak ada format Excel (.xlsx) dan tidak ada paket tambahan.

## 9. Wireframe layar kritis (Chrome, landscape)

- Checkout: kiri grid produk (nama, harga, stok) + pencarian/scan + filter kategori; kanan keranjang (item, qty, pelanggan opsional, promo, total) + [Tunda] [Bayar]. Bayar: Tunai/QRIS, nominal, kembalian, struk PDF. Tanpa shift terbuka -> ajakan buka shift. Daftar tertunda di tab Riwayat (segmen Tertunda).
- Shift: belum buka = modal awal + [Buka Shift]; buka = ringkasan (modal awal, kas masuk/keluar/refund; saldo kas yang diharapkan dan selisih disembunyikan dari kasir sampai shift ditutup) + [Kas masuk] [Kas keluar] [Tutup Shift]; tutup = isi kas fisik, selisih tampil, konfirmasi. Pemilik: daftar shift + Tutup paksa.
- Prediksi (pemilik): tab Perlu Belanja / Semua / Prediksi vs Realisasi / Akurasi; filter supplier, ABC, status; kolom produk, stok, sisa hari, ROP, saran qty, est. biaya, keyakinan, ABC; baris merah bila stok <= ROP; badge "aturan sederhana" bila data sedikit; detail = grafik history + model terpilih + backtest; aksi buat draf faktur per supplier.
- Faktur pembelian: daftar (no, supplier, tanggal, total, status, sumber); detail draft (supplier, tanggal, item qty+harga beli, total, [Simpan draft] [Terima barang]); diterima = baca saja.
- Approval: tab Menunggu/Disetujui/Ditolak; kartu (no. transaksi, kasir, waktu, alasan, item+nominal, metode refund) + [Tolak (catatan)] [Setujui]; peringatan bila refund tunai dan kasir pengaju tidak punya shift terbuka.
- Layar lain: spesifikasi field dari ERD dan kontrak API.
