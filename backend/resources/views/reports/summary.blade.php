@php
    $rp = fn ($n) => 'Rp ' . number_format((int) $n, 0, ',', '.');
@endphp
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<style>
    @page { margin: 24px; }
    body { font-family: 'DejaVu Sans', sans-serif; font-size: 10px; color: #1E242B; }
    h1 { font-size: 16px; margin: 0 0 4px 0; }
    .meta { font-size: 9px; color: #5B6670; margin-bottom: 14px; }
    h2 { font-size: 12px; margin: 14px 0 6px 0; }
    table { width: 100%; border-collapse: collapse; margin-bottom: 10px; }
    th, td { border: 1px solid #D9D3C7; padding: 5px 6px; }
    th { background: #ECE8DF; text-align: left; }
    .r { text-align: right; }
</style>
</head>
<body>
    <h1>Laporan Penjualan</h1>
    <div class="meta">
        Usaha: <strong>{{ $businessName }}</strong> |
        Periode: {{ $from }} s/d {{ $to }} |
        Dicetak: {{ $printedAt }}
    </div>

    <h2>Ringkasan KPI</h2>
    <table>
        <tr><th>Metrik</th><th class="r">Nilai</th></tr>
        <tr><td>Penjualan Kotor (Gross)</td><td class="r">{{ $rp($summary['gross_sales']) }}</td></tr>
        <tr><td>Total Refund / Void</td><td class="r">{{ $rp($summary['refunds_total']) }}</td></tr>
        <tr><td>Penjualan Bersih (Net)</td><td class="r"><strong>{{ $rp($summary['net_sales']) }}</strong></td></tr>
        <tr><td>HPP (COGS)</td><td class="r">{{ $rp($summary['cogs']) }}</td></tr>
        <tr><td>Laba Kotor</td><td class="r"><strong>{{ $rp($summary['gross_profit']) }}</strong></td></tr>
        <tr><td>Margin Laba</td><td class="r">{{ $summary['margin_pct'] !== null ? number_format((float) $summary['margin_pct'], 2, ',', '') . '%' : '-' }}</td></tr>
        <tr><td>Transaksi Selesai</td><td class="r">{{ (int) $summary['transactions'] }}</td></tr>
        <tr><td>Transaksi Void</td><td class="r">{{ (int) $summary['voided_count'] }}</td></tr>
        <tr><td>Rata-rata Keranjang</td><td class="r">{{ $rp($summary['avg_basket']) }}</td></tr>
        <tr><td>Item Terjual</td><td class="r">{{ (int) $summary['items_sold'] }}</td></tr>
        <tr><td>Total Diskon</td><td class="r">{{ $rp($summary['discount_total']) }}</td></tr>
        <tr><td>Pembayaran Tunai</td><td class="r">{{ $rp($summary['by_method']['cash'] ?? 0) }}</td></tr>
        <tr><td>Pembayaran QRIS</td><td class="r">{{ $rp($summary['by_method']['qris'] ?? 0) }}</td></tr>
    </table>

    <h2>Penjualan per Kategori</h2>
    <table>
        <tr>
            <th>Kategori</th>
            <th class="r">Qty</th>
            <th class="r">Penjualan Bersih</th>
            <th class="r">Laba Kotor</th>
        </tr>
        @forelse ($categories as $cat)
            <tr>
                <td>{{ $cat['category_name'] }}</td>
                <td class="r">{{ (int) $cat['qty'] }}</td>
                <td class="r">{{ $rp($cat['net_sales']) }}</td>
                <td class="r">{{ $rp($cat['gross_profit']) }}</td>
            </tr>
        @empty
            <tr><td colspan="4">Tidak ada data penjualan kategori pada periode ini.</td></tr>
        @endforelse
    </table>
</body>
</html>
