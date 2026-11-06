# 02_SYSTEM_DESIGN

Diperbarui: 2026-11-06 | Fase 2 selesai (D-028 s.d. D-045)

## 1. Use case

Pemilik: daftar+OTP, kelola usaha/profil, kelola kasir dan tarif upah/komisi, kelola produk/kategori/supplier/promo, setujui/tolak void-refund, tutup paksa shift, faktur pembelian (buat/terima), opname, kurangi stok, prediksi dan papan akurasi, laporan, audit log, absensi.
Kasir: login username+PIN (ganti PIN pertama), kunci layar, absen, buka/tutup shift, transaksi (keranjang, barcode, promo, tunai/QRIS, struk, tunda), kas masuk/keluar, ajukan void/refund, kelola pelanggan, riwayat, notifikasi.
Sistem (Scheduler): agregasi harian, seleksi model, snapshot prediksi, notifikasi, draf faktur.
Kasir TIDAK menerima field modal/laba (avg_cost, cost_snapshot, unit_cost, laba) dan tidak mengakses prediksi/laporan/faktur/stok (D-045).

## 2. ERD (28 tabel)

Semua tabel kecuali businesses punya business_id. Uang integer rupiah. Zona Asia/Jakarta.

- businesses: name, address, phone
- users: business_id, role(owner/cashier), name, email(nullable,unik), username(nullable,unik), password, pin(hash), must_change_pin, is_active
- otp_codes: email, code_hash, payload(data pendaftaran tertunda), expires_at, attempts, used_at
- cashier_pay_settings: user_id, hourly_rate, commission_pct, effective_from
- categories: name
- suppliers: name, phone, lead_time_days
- products: category_id, supplier_id, barcode(unik per bisnis), name, sell_price, avg_cost, stock_qty(cache), min_stock, target_cover_days, first_stocked_at, is_active
- customers: name, phone (keduanya NOT NULL; phone unik per bisnis)
- promos: name, type(percent/nominal), scope(product/transaction), product_id, value, min_purchase, starts_at, ends_at, is_active
- stock_movements: product_id, type(sale/return/purchase/opname/manual), qty_change(bertanda), unit_cost, stock_after, ref_type, ref_id, reason, user_id
- stock_opnames: user_id, note
- stock_opname_items: opname_id, product_id, system_qty, counted_qty, diff, reason
- sales: shift_id, cashier_id, customer_id(nullable), invoice_no, status(pending/completed/cancelled/voided), subtotal, discount_total, total, cost_total, paid_total, change_amount, completed_at, idempotency_key
- sale_items: sale_id, product_id, name_snapshot, qty, price, cost_snapshot, discount, promo_id
- sale_payments: sale_id, method(cash/qris), amount, reference
- sale_returns: sale_id, approval_request_id, type(void/refund), reason, refund_amount, refund_method, shift_id(shift saat disetujui)
- sale_return_items: return_id, sale_item_id, qty, amount
- shifts: user_id, opened_at, closed_at, opening_cash, expected_cash, counted_cash, difference, status(open/closed/force_closed), closed_by, close_note
- cash_movements: shift_id, type(in/out/refund), amount, reason, ref_type, ref_id
- attendances: user_id, clock_in, clock_out, note
- product_daily_sales: product_id, date, qty_sold, revenue, stockout_flag (unik product_id+date)
- restock_predictions: product_id, computed_on, model, daily_rate, days_left, safety_stock, reorder_point, suggested_qty, est_cost, confidence, fallback_used
- forecast_backtests: product_id, computed_on, model, window_start, window_end, mae, wape, selected
- purchase_invoices: supplier_id, status(draft/received), source(manual/auto), invoice_date, received_at, total, created_by
- purchase_invoice_items: invoice_id, product_id, qty, unit_cost
- approval_requests: type(void/refund), requested_by, status(pending/approved/rejected), subject_type, subject_id, payload, decided_by, decided_at, note
- audit_logs: user_id, action, subject_type, subject_id, before, after
- notifications: user_id(null=semua pemilik), type, title, body, data, read_at

## 3. Keputusan desain

1. Transaksi tertunda = sales status pending; stok baru berkurang saat dibayar dan dicek ulang saat itu. Tidak ada held_carts.
2. stock_movements = sumber kebenaran; products.stock_qty = cache diperbarui dalam transaksi DB yang sama (lock).
3. product_daily_sales.stockout_flag: hari stok habis membuat penjualan tersensor; hari berflag dikeluarkan/ditandai saat melatih model.
4. sale_returns hanya dibuat saat disetujui; permintaan menunggu hidup di approval_requests.payload.
5. sales.cost_total dan sale_items.cost_snapshot menyimpan modal saat jual (laba kotor stabil).
6. product_daily_sales berupa tabel nyata, diisi Scheduler (data simulasi Fase 4 diisi ke tabel yang sama).
7. Void dan refund satu mekanisme sale_returns (kolom type) lewat approval_requests.

## 4. Kontrak API

Prefix /api, Bearer (Sanctum). Sukses {data}; daftar {data, meta}; validasi 422 {message, errors}; 401 tanpa token; 403 peran salah; 409 konflik status/stok; 429 throttle. business_id tidak pernah dikirim klien (/business menggantikan /businesses/{id}). Endpoint uang/stok (POST /sales, /pay) menerima idempotency_key. Peran: O pemilik, K kasir.

- Auth: POST /register, /register/verify, /register/resend, /login (email+password), /login/cashier (username+PIN, throttle), /logout; GET,PUT /me; POST /me/pin, /me/pin/verify
- Usaha: GET,PUT /business (GET: OK)
- Kasir: GET,POST /cashiers; PUT /cashiers/{id}; POST /cashiers/{id}/reset-pin; GET,PUT /cashiers/{id}/pay-setting (O)
- Katalog: /categories, /suppliers, /promos, /customers (CRUD; kasir baca saja, kecuali customers boleh tambah)
- Produk: GET /products?q=&category_id=&barcode= (OK); POST,PUT /products/{id}, DELETE=nonaktifkan (O)
- Transaksi (OK): POST /sales (checkout atau status=pending); GET /sales, /sales/{id}; POST /sales/{id}/pay, /sales/{id}/cancel (pending saja); GET /sales/{id}/receipt (PDF)
- Void/refund: POST /sales/{id}/return-requests (OK); GET /approvals?status=; POST /approvals/{id}/approve|reject (O)
- Shift: POST /shifts/open; GET /shifts/current; POST /shifts/current/close; POST /shifts/{id}/force-close (O); GET /shifts, /shifts/{id}
- Kas: POST /cash-movements (in/out); GET /shifts/{id}/cash
- Absensi: POST /attendance/clock-in, /attendance/clock-out; GET /attendance
- Stok (O): GET /stock/movements; POST /stock/adjustments (alasan wajib); POST,GET /stock/opnames; GET /inventory/summary
- Faktur pembelian (O): GET,POST /purchase-invoices; PUT /purchase-invoices/{id} (draft); POST /purchase-invoices/{id}/receive; POST /purchase-invoices/from-suggestions
- Prediksi (O): GET /predictions, /predictions/{product}, /predictions/vs-actual, /predictions/accuracy, /abc; POST /predictions/recompute
- Laporan (O): GET /reports/{summary,comparison,trend,by-category,products-sold,discounts,voids,cash,customers,attendance,commissions}; GET /audit-logs
- Notifikasi (OK): GET /notifications, /notifications/unread-count; POST /notifications/{id}/read, /notifications/read-all (klien polling)

## 5. Diagram status

Shift: open --close--> closed | open --force-close (pemilik, catatan wajib)--> force_closed. Satu shift open per kasir; durasi dihitung maksimum N jam.
Sale: [POS] --bayar--> completed --approval void--> voided | [POS] --tunda--> pending --pay--> completed | pending --cancel--> cancelled | completed --refund sebagian--> tetap completed (ada sale_returns).
Faktur: draft --receive--> received (tidak bisa diubah/dibatalkan).
Approval: pending --approve--> approved (membuat sale_returns) | pending --reject--> rejected.

## 6. Aturan lintas modul

1. Checkout (satu transaksi DB): cek shift open; kunci baris produk; stok kurang -> 409 (D-045); promo dihitung server (harga/diskon klien diabaikan); simpan cost_snapshot; tulis stock_movements, sale_payments, cash_movements (tunai); total bayar >= total.
2. Receive faktur: avg_cost = (stok_lama*avg_lama + qty*harga_baru)/(stok_lama+qty), dibulatkan rupiah; isi first_stocked_at bila kosong.
3. Approve return: transaksi DB; stok kembali (type=return); cash_movements type=refund di shift terbuka; sales.status=voided bila penuh; refund tunai tanpa shift terbuka -> 409.
4. Rekonsiliasi: expected_cash = opening + tunai penjualan + kas masuk - kas keluar - refund tunai; difference = counted - expected.
5. Upah/komisi (laporan, tidak disimpan): hourly_rate*durasi shift + commission_pct*omzet shift; tarif dari baris cashier_pay_settings berlaku pada opened_at.
6. Audit log wajib: ganti harga/modal, opname, kurangi stok, approve/reject, force-close, reset PIN, ubah tarif upah, terima faktur.
7. Notifikasi dibuat server: pengajuan approval, hasil approval, stok <= minimum, peringatan prediksi, selisih kas != 0, auto-draft faktur.
8. Login: pemilik email+password (PIN hanya kunci layar); kasir username+PIN, wajib ganti PIN pertama. OTP 6 digit ter-hash, 5 menit, sekali pakai, maks 5 percobaan, via email (dev: driver log).
9. Pelanggan opsional di transaksi; data pelanggan tersimpan wajib nama + telepon.

## 7. Wireframe layar kritis (Chrome, landscape)

Checkout: kiri grid produk (nama, harga, stok) + pencarian/scan + filter kategori; kanan keranjang (item, qty, pelanggan opsional, promo, total) + [Tunda] [Bayar]. Bayar: Tunai/QRIS, nominal, kembalian, struk PDF. Tanpa shift terbuka -> ajakan buka shift. Daftar tertunda di header.
Shift: belum buka = modal awal + [Buka Shift]; buka = ringkasan (modal, tunai, kas masuk/keluar, refund, kas seharusnya) + [Kas masuk] [Kas keluar] [Tutup Shift]; tutup = isi kas fisik, selisih tampil, konfirmasi. Pemilik: daftar shift + Tutup paksa.
Prediksi (pemilik): tab Perlu Belanja / Semua / Prediksi vs Realisasi / Akurasi; filter supplier, ABC, status; kolom produk, stok, sisa hari, ROP, saran qty, est. biaya, keyakinan, ABC, ambang; baris merah bila stok <= ROP; badge "aturan sederhana" bila data sedikit; detail = grafik + model terpilih; aksi buat draf faktur per supplier.
Faktur pembelian: daftar (no, supplier, tanggal, total, status, sumber); detail draft (supplier, tanggal, item qty+harga beli, total, [Simpan draft] [Terima barang]); diterima = baca saja.
Approval: tab Menunggu/Disetujui/Ditolak; kartu (no. transaksi, kasir, waktu, alasan, item+nominal, metode refund) + [Tolak (catatan)] [Setujui]; peringatan bila refund tunai tanpa shift terbuka.
Layar lain: spesifikasi field dari ERD dan kontrak API.
