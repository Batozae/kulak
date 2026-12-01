<?php

namespace App\Services;

use App\Models\User;
use Barryvdh\DomPDF\Facade\Pdf;
use Carbon\Carbon;
use Illuminate\Http\Response;
use Symfony\Component\HttpFoundation\StreamedResponse;

class ReportExportService
{
    public function __construct(private ReportService $reportService) {}

    public function exportSummary(
        User $user,
        Carbon $startUtc,
        Carbon $endUtc,
        string $fromStr,
        string $toStr,
        string $format,
    ): Response|StreamedResponse {
        $businessId = (int) $user->business_id;
        $businessName = $user->business?->name ?? 'Kulak';
        $summary = $this->reportService->getSummary($businessId, $startUtc, $endUtc);
        $categories = $this->reportService->getByCategory($businessId, $startUtc, $endUtc);
        $printedAt = Carbon::now('Asia/Jakarta')->format('d/m/Y H:i') . ' WIB';
        $filename = "laporan-penjualan_{$fromStr}_{$toStr}.{$format}";

        if ($format === 'pdf') {
            $pdf = Pdf::loadView('reports.summary', [
                'businessName' => $businessName,
                'from' => $fromStr,
                'to' => $toStr,
                'printedAt' => $printedAt,
                'summary' => $summary,
                'categories' => $categories,
            ])->setPaper('a4', 'portrait');

            return response($pdf->output(), 200, [
                'Content-Type' => 'application/pdf',
                'Content-Disposition' => 'attachment; filename="' . $filename . '"',
            ]);
        }

        return response()->streamDownload(function () use ($summary, $categories) {
            $out = fopen('php://output', 'w');
            fwrite($out, "\xEF\xBB\xBF");

            fputcsv($out, ['Metrik', 'Nilai'], ';');
            fputcsv($out, ['Penjualan Kotor (gross_sales)', (int) $summary['gross_sales']], ';');
            fputcsv($out, ['Total Refund (refunds_total)', (int) $summary['refunds_total']], ';');
            fputcsv($out, ['Penjualan Bersih (net_sales)', (int) $summary['net_sales']], ';');
            fputcsv($out, ['HPP (cogs)', (int) $summary['cogs']], ';');
            fputcsv($out, ['Laba Kotor (gross_profit)', (int) $summary['gross_profit']], ';');
            fputcsv($out, [
                'Margin Laba % (margin_pct)',
                $summary['margin_pct'] !== null
                    ? number_format((float) $summary['margin_pct'], 2, ',', '')
                    : '',
            ], ';');
            fputcsv($out, ['Transaksi Selesai (transactions)', (int) $summary['transactions']], ';');
            fputcsv($out, ['Transaksi Void (voided_count)', (int) $summary['voided_count']], ';');
            fputcsv($out, ['Rata-rata Keranjang (avg_basket)', (int) $summary['avg_basket']], ';');
            fputcsv($out, ['Item Terjual (items_sold)', (int) $summary['items_sold']], ';');
            fputcsv($out, ['Total Diskon (discount_total)', (int) $summary['discount_total']], ';');
            fputcsv($out, ['Pembayaran Tunai', (int) ($summary['by_method']['cash'] ?? 0)], ';');
            fputcsv($out, ['Pembayaran QRIS', (int) ($summary['by_method']['qris'] ?? 0)], ';');

            fputcsv($out, [], ';');
            fputcsv($out, ['Kategori', 'Qty', 'Penjualan Bersih', 'Laba Kotor'], ';');
            foreach ($categories as $cat) {
                fputcsv($out, [
                    $cat['category_name'],
                    (int) $cat['qty'],
                    (int) $cat['net_sales'],
                    (int) $cat['gross_profit'],
                ], ';');
            }

            fclose($out);
        }, $filename, [
            'Content-Type' => 'text/csv; charset=UTF-8',
        ]);
    }

    public function exportProductsSold(
        User $user,
        Carbon $startUtc,
        Carbon $endUtc,
        string $fromStr,
        string $toStr,
        string $sort,
        string $format,
    ): Response|StreamedResponse {
        $businessId = (int) $user->business_id;
        $businessName = $user->business?->name ?? 'Kulak';
        $printedAt = Carbon::now('Asia/Jakarta')->format('d/m/Y H:i') . ' WIB';
        $filename = "laporan-produk-terjual_{$fromStr}_{$toStr}.{$format}";

        if ($format === 'pdf') {
            $rows = $this->reportService->getProductsSold(
                $businessId,
                $startUtc,
                $endUtc,
                $sort,
                501,
            );
            $truncated = count($rows) > 500;
            if ($truncated) {
                $rows = array_slice($rows, 0, 500);
            }

            $pdf = Pdf::loadView('reports.products_sold', [
                'businessName' => $businessName,
                'from' => $fromStr,
                'to' => $toStr,
                'printedAt' => $printedAt,
                'sort' => $sort,
                'rows' => $rows,
                'truncated' => $truncated,
            ])->setPaper('a4', 'portrait');

            return response($pdf->output(), 200, [
                'Content-Type' => 'application/pdf',
                'Content-Disposition' => 'attachment; filename="' . $filename . '"',
            ]);
        }

        $rows = $this->reportService->getProductsSold(
            $businessId,
            $startUtc,
            $endUtc,
            $sort,
            10000,
        );

        return response()->streamDownload(function () use ($rows) {
            $out = fopen('php://output', 'w');
            fwrite($out, "\xEF\xBB\xBF");
            fputcsv($out, ['No', 'Produk', 'Barcode', 'Qty Terjual', 'Pendapatan', 'Laba Kotor'], ';');

            foreach ($rows as $idx => $row) {
                fputcsv($out, [
                    $idx + 1,
                    $row['name'],
                    $row['barcode'] ?? '',
                    (int) $row['qty'],
                    (int) $row['revenue'],
                    (int) $row['gross_profit'],
                ], ';');
            }

            fclose($out);
        }, $filename, [
            'Content-Type' => 'text/csv; charset=UTF-8',
        ]);
    }
}
