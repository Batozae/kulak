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
    .note { font-size: 9px; color: #9F1D35; margin-bottom: 8px; font-weight: bold; }
    table { width: 100%; border-collapse: collapse; }
    th, td { border: 1px solid #D9D3C7; padding: 5px 6px; }
    th { background: #ECE8DF; text-align: left; }
    .r { text-align: right; }
</style>
</head>
<body>
    <h1>Laporan Produk Terjual</h1>
    <div class="meta">
        Usaha: <strong>{{ $businessName }}</strong> |
        Periode: {{ $from }} s/d {{ $to }} |
        Urutan: {{ $sort }} |
        Dicetak: {{ $printedAt }}
    </div>

    @if ($truncated)
        <div class="note">Catatan: daftar dipotong (maksimal 500 baris pada ekspor PDF).</div>
    @endif

    <table>
        <tr>
            <th>No</th>
            <th>Produk</th>
            <th>Barcode</th>
            <th class="r">Qty Terjual</th>
            <th class="r">Pendapatan</th>
            <th class="r">Laba Kotor</th>
        </tr>
        @forelse ($rows as $idx => $row)
            <tr>
                <td>{{ $idx + 1 }}</td>
                <td>{{ $row['name'] }}</td>
                <td>{{ $row['barcode'] ?? '-' }}</td>
                <td class="r">{{ (int) $row['qty'] }}</td>
                <td class="r">{{ $rp($row['revenue']) }}</td>
                <td class="r">{{ $rp($row['gross_profit']) }}</td>
            </tr>
        @empty
            <tr><td colspan="6">Tidak ada produk terjual pada periode ini.</td></tr>
        @endforelse
    </table>
</body>
</html>
