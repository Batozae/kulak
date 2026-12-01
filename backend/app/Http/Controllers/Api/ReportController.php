<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Attendance\AttendanceReportRequest;
use App\Http\Requests\Attendance\CommissionReportRequest;
use App\Http\Requests\Report\CustomersReportRequest;
use App\Http\Requests\Report\ExportProductsSoldRequest;
use App\Http\Requests\Report\ExportSummaryRequest;
use App\Http\Requests\Report\ProductsSoldReportRequest;
use App\Http\Requests\Report\ReportDateFilterRequest;
use App\Http\Requests\Report\TrendReportRequest;
use App\Models\User;
use App\Services\ReportExportService;
use App\Services\ReportService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Response;
use Symfony\Component\HttpFoundation\StreamedResponse;

class ReportController extends Controller
{
    public function __construct(
        private ReportService $reportService,
        private ReportExportService $exportService,
    ) {}

    public function summary(ReportDateFilterRequest $request): JsonResponse
    {
        $range = $request->dateRange();
        $businessId = (int) $request->user()->business_id;

        $data = $this->reportService->getSummary(
            $businessId,
            $range['start_utc'],
            $range['end_utc'],
        );

        return response()->json(['data' => $data]);
    }

    public function exportSummary(ExportSummaryRequest $request): Response|StreamedResponse
    {
        $range = $request->dateRange();
        $format = $request->validated('format');

        return $this->exportService->exportSummary(
            $request->user(),
            $range['start_utc'],
            $range['end_utc'],
            $range['from_string'],
            $range['to_string'],
            $format,
        );
    }

    public function exportProductsSold(ExportProductsSoldRequest $request): Response|StreamedResponse
    {
        $range = $request->dateRange();
        $format = $request->validated('format');
        $sort = $request->validated('sort') ?? 'qty';

        return $this->exportService->exportProductsSold(
            $request->user(),
            $range['start_utc'],
            $range['end_utc'],
            $range['from_string'],
            $range['to_string'],
            $sort,
            $format,
        );
    }

    public function comparison(ReportDateFilterRequest $request): JsonResponse
    {
        $range = $request->dateRange();
        $businessId = (int) $request->user()->business_id;

        $data = $this->reportService->getComparison(
            $businessId,
            $range['from_carbon'],
            $range['to_carbon'],
            $range['days'],
        );

        return response()->json(['data' => $data]);
    }

    public function trend(TrendReportRequest $request): JsonResponse
    {
        $range = $request->dateRange();
        $businessId = (int) $request->user()->business_id;
        $granularity = $request->validated('granularity') ?? 'day';

        $data = $this->reportService->getTrend(
            $businessId,
            $range['from_carbon'],
            $range['to_carbon'],
            $range['start_utc'],
            $range['end_utc'],
            $granularity,
        );

        return response()->json([
            'data' => $data,
            'meta' => [
                'granularity' => $granularity,
                'from' => $range['from_string'],
                'to' => $range['to_string'],
                'total' => count($data),
            ],
        ]);
    }

    public function byCategory(ReportDateFilterRequest $request): JsonResponse
    {
        $range = $request->dateRange();
        $businessId = (int) $request->user()->business_id;

        $data = $this->reportService->getByCategory(
            $businessId,
            $range['start_utc'],
            $range['end_utc'],
        );

        return response()->json([
            'data' => $data,
            'meta' => [
                'note' => 'Diskon transaksi tidak dialokasikan ke item; total penjualan per kategori dapat sedikit melebihi net_sales bersih transaksi.',
                'from' => $range['from_string'],
                'to' => $range['to_string'],
                'total' => count($data),
            ],
        ]);
    }

    public function productsSold(ProductsSoldReportRequest $request): JsonResponse
    {
        $range = $request->dateRange();
        $businessId = (int) $request->user()->business_id;
        $sort = $request->validated('sort') ?? 'qty';
        $limit = (int) ($request->validated('limit') ?? 20);

        $data = $this->reportService->getProductsSold(
            $businessId,
            $range['start_utc'],
            $range['end_utc'],
            $sort,
            $limit,
        );

        return response()->json([
            'data' => $data,
            'meta' => [
                'sort' => $sort,
                'limit' => $limit,
                'from' => $range['from_string'],
                'to' => $range['to_string'],
                'total' => count($data),
            ],
        ]);
    }

    public function discounts(ReportDateFilterRequest $request): JsonResponse
    {
        $range = $request->dateRange();
        $businessId = (int) $request->user()->business_id;

        $data = $this->reportService->getDiscounts(
            $businessId,
            $range['start_utc'],
            $range['end_utc'],
        );

        return response()->json([
            'data' => $data,
            'meta' => [
                'from' => $range['from_string'],
                'to' => $range['to_string'],
            ],
        ]);
    }

    public function voids(ReportDateFilterRequest $request): JsonResponse
    {
        $range = $request->dateRange();
        $businessId = (int) $request->user()->business_id;
        $page = (int) ($request->query('page') ?? 1);

        $result = $this->reportService->getVoids(
            $businessId,
            $range['start_utc'],
            $range['end_utc'],
            $page,
            15
        );

        $result['meta']['from'] = $range['from_string'];
        $result['meta']['to'] = $range['to_string'];

        return response()->json($result);
    }

    public function cash(ReportDateFilterRequest $request): JsonResponse
    {
        $range = $request->dateRange();
        $businessId = (int) $request->user()->business_id;

        $result = $this->reportService->getCash(
            $businessId,
            $range['start_utc'],
            $range['end_utc'],
        );

        return response()->json([
            'data' => $result['data'],
            'meta' => [
                'summary' => $result['summary'],
                'from' => $range['from_string'],
                'to' => $range['to_string'],
                'total' => count($result['data']),
            ],
        ]);
    }

    public function customers(CustomersReportRequest $request): JsonResponse
    {
        $range = $request->dateRange();
        $businessId = (int) $request->user()->business_id;
        $sort = $request->validated('sort') ?? 'spend';
        $limit = (int) ($request->validated('limit') ?? 20);

        $result = $this->reportService->getCustomers(
            $businessId,
            $range['start_utc'],
            $range['end_utc'],
            $sort,
            $limit
        );

        return response()->json([
            'data' => $result['data'],
            'meta' => [
                'summary' => $result['summary'],
                'sort' => $sort,
                'limit' => $limit,
                'from' => $range['from_string'],
                'to' => $range['to_string'],
                'total' => count($result['data']),
            ],
        ]);
    }

    public function attendance(AttendanceReportRequest $request): JsonResponse
    {
        $businessId = (int) $request->user()->business_id;
        $userId = $request->validated('user_id') ? (int) $request->validated('user_id') : null;

        if ($userId !== null) {
            $userExists = User::where('business_id', $businessId)->where('id', $userId)->exists();
            if (! $userExists) {
                abort(404, 'Kasir tidak ditemukan');
            }
        }

        $range = $request->dateRange();
        $data = $this->reportService->getAttendanceReport(
            $businessId,
            $userId,
            $range['start_utc'],
            $range['end_utc']
        );

        return response()->json([
            'data' => $data,
            'meta' => [
                'from' => $range['from_string'],
                'to' => $range['to_string'],
            ],
        ]);
    }

    public function commissions(CommissionReportRequest $request): JsonResponse
    {
        $businessId = (int) $request->user()->business_id;
        $userId = $request->validated('user_id') ? (int) $request->validated('user_id') : null;

        if ($userId !== null) {
            $userExists = User::where('business_id', $businessId)->where('id', $userId)->exists();
            if (! $userExists) {
                abort(404, 'Kasir tidak ditemukan');
            }
        }

        $range = $request->dateRange();
        $result = $this->reportService->getCommissionsReport(
            $businessId,
            $userId,
            $range['start_utc'],
            $range['end_utc']
        );

        return response()->json([
            'data' => $result['data'],
            'meta' => [
                'from' => $range['from_string'],
                'to' => $range['to_string'],
                'total_pay_all' => $result['total_pay_all'],
            ],
        ]);
    }
}
