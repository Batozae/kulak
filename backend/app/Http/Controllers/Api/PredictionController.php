<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Prediction\IndexPredictionRequest;
use App\Http\Requests\Prediction\VsActualRequest;
use App\Http\Resources\PredictionResource;
use App\Models\Product;
use App\Models\Supplier;
use App\Repositories\ForecastBacktestRepository;
use App\Repositories\ProductDailySaleRepository;
use App\Repositories\RestockPredictionRepository;
use App\Services\AbcClassifier;
use App\Services\ForecastService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class PredictionController extends Controller
{
    public function __construct(
        private ForecastService $service,
        private RestockPredictionRepository $predictions,
        private ForecastBacktestRepository $backtests,
        private ProductDailySaleRepository $dailySales,
        private AbcClassifier $abcClassifier,
    ) {}

    public function index(IndexPredictionRequest $request): JsonResponse
    {
        $businessId = (int) $request->user()->business_id;
        $filters = $request->validated();
        if (isset($filters['supplier_id'])
            && ! Supplier::where('business_id', $businessId)->whereKey($filters['supplier_id'])->exists()) {
            throw new NotFoundHttpException('Pemasok tidak ditemukan.');
        }
        $abc = $this->abcClassifier->classifyBusiness($businessId);
        if (isset($filters['abc'])) {
            $filters['abc_product_ids'] = array_keys(array_filter(
                $abc,
                fn ($classification) => $classification['abc'] === $filters['abc'],
            ));
        }
        $page = $this->predictions->paginateLatest($businessId, $filters);
        foreach ($page->items() as $prediction) {
            $prediction->setAttribute('abc', $abc[$prediction->product_id]['abc'] ?? 'C');
        }

        return response()->json([
            'data' => PredictionResource::collection($page->items()),
            'meta' => [
                'current_page' => $page->currentPage(),
                'per_page' => $page->perPage(),
                'total' => $page->total(),
                'last_page' => $page->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $product): JsonResponse
    {
        $prediction = $this->predictions->latestForProduct($request->user()->business_id, $product);
        if (! $prediction) {
            throw new NotFoundHttpException('Prediksi produk tidak ditemukan.');
        }
        $abc = $this->abcClassifier->classifyBusiness($request->user()->business_id);
        $prediction->setAttribute('abc', $abc[$prediction->product_id]['abc'] ?? 'C');

        $computedOn = $prediction->computed_on;
        $backtests = $this->backtests->forProductDate(
            $request->user()->business_id,
            $product,
            $computedOn->toDateString(),
        )->map(fn ($row) => [
            'model' => $row->model,
            'mae' => $row->mae,
            'wape' => $row->wape,
            'selected' => $row->selected,
        ])->values();
        $history = $this->dailySales->latestDaysBefore(
            $request->user()->business_id,
            $product,
            $computedOn,
            30,
        )->map(fn ($row) => [
            'date' => $row->date->toDateString(),
            'qty_sold' => $row->qty_sold,
            'stockout_flag' => $row->stockout_flag,
        ])->values();

        return response()->json(['data' => array_merge(
            (new PredictionResource($prediction))->resolve($request),
            ['backtests' => $backtests, 'history' => $history],
        )]);
    }

    public function recompute(Request $request): JsonResponse
    {
        $count = $this->service->computeBusiness(
            (int) $request->user()->business_id,
            Carbon::now('Asia/Jakarta')->startOfDay(),
        );

        return response()->json(['data' => ['count' => $count]]);
    }

    public function abc(Request $request): JsonResponse
    {
        return response()->json(['data' => array_values(
            $this->abcClassifier->classifyBusiness($request->user()->business_id),
        )]);
    }

    public function vsActual(VsActualRequest $request): JsonResponse
    {
        $businessId = (int) $request->user()->business_id;
        $productId = $request->validated('product_id');
        if ($productId !== null && ! Product::where('business_id', $businessId)->whereKey($productId)->exists()) {
            throw new NotFoundHttpException('Produk tidak ditemukan.');
        }

        $today = Carbon::now('Asia/Jakarta')->startOfDay();
        $days = (int) ($request->validated('days') ?? 14);
        $start = $today->copy()->subDays($days - 1);
        $predictions = $this->predictions->forActualComparison($businessId, $start, $today, $productId);
        if ($predictions->isEmpty()) {
            return response()->json(['data' => []]);
        }

        $productIds = $predictions->pluck('product_id')->unique()->map(fn ($id) => (int) $id)->all();
        $firstDay = $predictions->min('computed_on')->copy()->addDay();
        $lastDay = $predictions->max('computed_on')->copy()->addDays(7);
        if ($lastDay->greaterThan($today)) {
            $lastDay = $today;
        }
        $actuals = $this->dailySales->actualsBetween($businessId, $productIds, $firstDay, $lastDay)
            ->groupBy(fn ($row) => $row->product_id.'|'.$row->date->toDateString());

        $data = [];
        foreach ($predictions as $prediction) {
            $values = [];
            $complete = true;
            for ($offset = 1; $offset <= 7; $offset++) {
                $date = $prediction->computed_on->copy()->addDays($offset)->toDateString();
                $rows = $actuals->get($prediction->product_id.'|'.$date);
                if ($rows === null || $rows->count() !== 1) {
                    $complete = false;
                    break;
                }
                if (! $rows->first()->stockout_flag) {
                    $values[] = (int) $rows->first()->qty_sold;
                }
            }
            if (! $complete || $values === []) {
                continue;
            }

            $actualAverage = array_sum($values) / count($values);
            $data[] = [
                'computed_on' => $prediction->computed_on->toDateString(),
                'model' => $prediction->model,
                'predicted_daily_rate' => (float) $prediction->daily_rate,
                'actual_daily_avg' => round($actualAverage, 4),
                'abs_error' => round(abs((float) $prediction->daily_rate - $actualAverage), 4),
            ];
        }

        return response()->json(['data' => $data]);
    }

    public function accuracy(Request $request): JsonResponse
    {
        $rows = $this->predictions->accuracyForBusiness((int) $request->user()->business_id);
        $data = $rows->map(fn ($row) => [
            'product' => $row->product ? ['id' => $row->product->id, 'name' => $row->product->name] : null,
            'model' => $row->model,
            'mae' => $row->mae === null ? null : (float) $row->mae,
            'wape' => $row->wape === null ? null : (float) $row->wape,
            'confidence' => $row->prediction_confidence,
        ])->values();
        $wapes = $rows->pluck('wape')->filter(fn ($value) => $value !== null)->map(fn ($value) => (float) $value);

        return response()->json(['data' => $data, 'meta' => [
            'avg_wape' => $wapes->isEmpty() ? null : round($wapes->avg(), 4),
        ]]);
    }
}
