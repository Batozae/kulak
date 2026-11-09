@php
    $rp = fn ($n) => 'Rp' . number_format($n, 0, ',', '.');
    $itemDiscount = $sale->items->sum('discount');
    $trxDiscount  = max(0, $sale->discount_total - $itemDiscount);
    $payment      = $sale->payments->first();
    $methodLabel  = ['cash' => 'Tunai', 'qris' => 'QRIS'][$payment->method ?? ''] ?? '-';
@endphp
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<style>
    @page { margin: 10px 12px; }
    body { font-family: 'DejaVu Sans', sans-serif; font-size: 8px; color: #000; }
    .c { text-align: center; } .r { text-align: right; } .b { font-weight: bold; }
    hr { border: 0; border-top: 1px dashed #000; margin: 5px 0; }
    table { width: 100%; border-collapse: collapse; }
    td { vertical-align: top; padding: 1px 0; }
</style>
</head>
<body>
    <div class="c b" style="font-size: 11px;">{{ $sale->business->name }}</div>
    @if ($sale->business->address)<div class="c">{{ $sale->business->address }}</div>@endif
    @if ($sale->business->phone)<div class="c">Telp {{ $sale->business->phone }}</div>@endif
    <hr>
    <table>
        <tr><td>No</td><td class="r">{{ $sale->invoice_no }}</td></tr>
        <tr><td>Tanggal</td><td class="r">{{ $sale->completed_at->timezone('Asia/Jakarta')->format('d/m/Y H:i') }}</td></tr>
        <tr><td>Kasir</td><td class="r">{{ $sale->cashier->name ?? '-' }}</td></tr>
        @if ($sale->customer)
            <tr><td>Pelanggan</td><td class="r">{{ $sale->customer->name }}</td></tr>
        @endif
    </table>
    <hr>
    @foreach ($sale->items as $item)
        <div>{{ $item->name_snapshot }}</div>
        <table>
            <tr>
                <td>{{ $item->qty }} x {{ $rp($item->price) }}</td>
                <td class="r">{{ $rp($item->qty * $item->price) }}</td>
            </tr>
            @if ($item->discount > 0)
                <tr><td>Diskon</td><td class="r">-{{ $rp($item->discount) }}</td></tr>
            @endif
        </table>
    @endforeach
    <hr>
    <table>
        <tr><td>Subtotal</td><td class="r">{{ $rp($sale->subtotal) }}</td></tr>
        @if ($itemDiscount > 0)
            <tr><td>Diskon produk</td><td class="r">-{{ $rp($itemDiscount) }}</td></tr>
        @endif
        @if ($trxDiscount > 0)
            <tr><td>Diskon transaksi</td><td class="r">-{{ $rp($trxDiscount) }}</td></tr>
        @endif
        <tr class="b"><td>TOTAL</td><td class="r">{{ $rp($sale->total) }}</td></tr>
        <tr><td>Bayar ({{ $methodLabel }})</td><td class="r">{{ $rp($sale->paid_total) }}</td></tr>
        @if (($payment->method ?? '') === 'cash')
            <tr><td>Kembali</td><td class="r">{{ $rp($sale->change_amount) }}</td></tr>
        @endif
    </table>
    <hr>
    <div class="c">Terima kasih</div>
</body>
</html>
