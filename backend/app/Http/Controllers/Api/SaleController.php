<?php

namespace App\Http\Controllers\Api;

use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Requests\Sale\PaySaleRequest;
use App\Http\Requests\Sale\StoreSaleRequest;
use App\Http\Resources\SaleResource;
use App\Models\Product;
use App\Models\Sale;
use App\Models\SaleItem;
use App\Repositories\SaleRepository;
use App\Services\PricingService;
use App\Services\SaleService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\HttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Barryvdh\DomPDF\Facade\Pdf;

class SaleController extends Controller
{
    public function __construct(
        private SaleService $saleService,
        private SaleRepository $saleRepo,
        private PricingService $pricing
    ) {}

    public function store(StoreSaleRequest $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validated();
        $key = $validated['idempotency_key'];

        // Cek apakah idempotency_key sudah ada di bisnis ini
        $existing = $this->saleRepo->findByIdempotencyKey($user->business_id, $key);
        if ($existing) {
            $existing->load(['customer', 'items', 'payments', 'cashier']);
            return response()->json([
                'data' => new SaleResource($existing),
            ], 200);
        }

        $status = $validated['status'];
        $itemsData = $validated['items'];
        $customerId = $validated['customer_id'] ?? null;

        // Gabungkan item produk yang sama
        $mergedItems = [];
        foreach ($itemsData as $it) {
            $pid = (int) $it['product_id'];
            $qty = (int) $it['qty'];
            if (!isset($mergedItems[$pid])) {
                $mergedItems[$pid] = 0;
            }
            $mergedItems[$pid] += $qty;
        }

        $productIds = array_keys($mergedItems);

        // Ambil produk dan validasi status aktif
        $products = Product::where('business_id', $user->business_id)
            ->whereIn('id', $productIds)
            ->get()
            ->keyBy('id');

        foreach ($productIds as $pid) {
            if (!$products->has($pid)) {
                throw new HttpException(422, "Produk dengan ID {$pid} tidak ditemukan.");
            }
            $p = $products->get($pid);
            if (!$p->is_active) {
                throw new HttpException(422, "Produk {$p->name} sudah tidak aktif.");
            }
        }

        if ($status === 'pending') {
            // Hitung harga & diskon hanya untuk tampilan
            $formattedItems = [];
            foreach ($mergedItems as $pid => $qty) {
                $formattedItems[] = ['product_id' => $pid, 'qty' => $qty];
            }
            $priced = $this->pricing->price($formattedItems, now(), $user->business_id, $products);

            $sale = DB::transaction(function () use ($user, $key, $customerId, $priced) {
                $sale = Sale::create([
                    'business_id'     => $user->business_id,
                    'cashier_id'      => $user->id,
                    'customer_id'     => $customerId,
                    'promo_id'        => $priced['transaction_promo_id'],
                    'invoice_no'      => null,
                    'status'          => 'pending',
                    'subtotal'        => $priced['subtotal'],
                    'discount_total'  => $priced['discount_total'],
                    'total'           => $priced['total'],
                    'cost_total'      => 0,
                    'paid_total'      => 0,
                    'change_amount'   => 0,
                    'completed_at'    => null,
                    'idempotency_key' => $key,
                ]);

                foreach ($priced['items'] as $line) {
                    $p = $line['product'];
                    SaleItem::create([
                        'business_id'   => $user->business_id,
                        'sale_id'       => $sale->id,
                        'product_id'    => $p->id,
                        'name_snapshot' => $p->name,
                        'qty'           => $line['qty'],
                        'price'         => $line['price'],
                        'cost_snapshot' => (int) $p->avg_cost,
                        'discount'      => $line['discount'],
                        'promo_id'      => $line['promo_id'],
                    ]);
                }

                return $sale->refresh();
            });

            $sale->load(['customer', 'items', 'payments', 'cashier']);
            return response()->json([
                'data' => new SaleResource($sale),
            ], 201);
        }

        // status === 'completed'
        $payment = $validated['payment'];

        $sale = DB::transaction(function () use ($user, $key, $customerId, $mergedItems, $payment) {
            $formattedItems = [];
            foreach ($mergedItems as $pid => $qty) {
                $formattedItems[] = ['product_id' => $pid, 'qty' => $qty];
            }

            $sale = Sale::create([
                'business_id'     => $user->business_id,
                'cashier_id'      => $user->id,
                'customer_id'     => $customerId,
                'status'          => 'pending',
                'idempotency_key' => $key,
            ]);

            return $this->saleService->finalize($sale, $user, $payment, $formattedItems);
        });

        $sale->load(['customer', 'items', 'payments', 'cashier']);
        return response()->json([
            'data' => new SaleResource($sale),
        ], 201);
    }

    public function pay(PaySaleRequest $request, int $id): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validated();
        $payment = $validated['payment'];
        $newItems = $validated['items'] ?? null;

        $sale = DB::transaction(function () use ($user, $id, $payment, $newItems) {
            $sale = Sale::where('id', $id)
                ->where('business_id', $user->business_id)
                ->lockForUpdate()
                ->first();

            if (!$sale) {
                throw new NotFoundHttpException('Transaksi tidak ditemukan.');
            }

            if ($sale->status === 'completed') {
                return $sale;
            }

            if (in_array($sale->status, ['cancelled', 'voided'])) {
                throw new ConflictHttpException("Transaksi sudah {$sale->status} dan tidak dapat dibayar.");
            }

            // pending -> jalankan finalize
            return $this->saleService->finalize($sale, $user, $payment, $newItems);
        });

        $statusHttp = ($sale->wasChanged('status') || $sale->status === 'completed') ? 200 : 200;
        $sale->load(['customer', 'items', 'payments', 'cashier']);

        return response()->json([
            'data' => new SaleResource($sale),
        ], $statusHttp);
    }

    public function cancel(Request $request, int $id): JsonResponse
    {
        $user = $request->user();

        $sale = DB::transaction(function () use ($user, $id) {
            $sale = Sale::where('id', $id)
                ->where('business_id', $user->business_id)
                ->lockForUpdate()
                ->first();

            if (!$sale) {
                throw new NotFoundHttpException('Transaksi tidak ditemukan.');
            }

            if ($sale->status !== 'pending') {
                throw new ConflictHttpException('Hanya transaksi berstatus pending yang dapat dibatalkan.');
            }

            $sale->update([
                'status' => 'cancelled',
            ]);

            return $sale->refresh();
        });

        $sale->load(['customer', 'items', 'payments', 'cashier']);

        return response()->json([
            'data' => new SaleResource($sale),
        ]);
    }

    public function index(Request $request): JsonResponse
    {
        $paginator = $this->saleRepo->paginateForUser($request->user(), $request->query());

        return response()->json([
            'data' => SaleResource::collection($paginator->items()),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'per_page'     => $paginator->perPage(),
                'total'        => $paginator->total(),
                'last_page'    => $paginator->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $id): JsonResponse
    {
        $user = $request->user();
        $sale = $this->saleRepo->findInBusiness($id, $user->business_id);

        if (!$sale) {
            throw new NotFoundHttpException('Transaksi tidak ditemukan.');
        }

        // Visibilitas kasir: miliknya plus SEMUA pending di bisnis. Lainnya 404.
        if ($user->role === UserRole::Cashier) {
            if ($sale->cashier_id !== $user->id && $sale->status !== 'pending') {
                throw new NotFoundHttpException('Transaksi tidak ditemukan.');
            }
        }

        $sale->load(['customer', 'items', 'payments', 'cashier']);

        return response()->json([
            'data' => new SaleResource($sale),
        ]);
    }

    public function receipt(Request $request, int $id)
    {
        $user = $request->user();
        $sale = $this->saleRepo->findInBusiness($id, $user->business_id);

        // Visibilitas sama dengan show(): kasir hanya miliknya + pending
        if (!$sale || ($user->role === UserRole::Cashier
            && $sale->cashier_id !== $user->id
            && $sale->status !== 'pending')) {
            throw new NotFoundHttpException('Transaksi tidak ditemukan.');
        }

        if ($sale->status !== 'completed') {
            throw new ConflictHttpException('Struk hanya tersedia untuk transaksi berstatus completed.');
        }

        $sale->load(['business', 'customer', 'items', 'payments', 'cashier']);

        // Kertas 80 mm (226.77 pt); tinggi diperkirakan dari jumlah item
            $height = 340 + $sale->items->count() * 34 + ($sale->customer ? 14 : 0);

        $pdf = Pdf::loadView('receipts.sale', ['sale' => $sale])
            ->setPaper([0, 0, 226.77, $height], 'portrait');

        return response($pdf->output(), 200, [
            'Content-Type'        => 'application/pdf',
            'Content-Disposition' => 'inline; filename="' . $sale->invoice_no . '.pdf"',
        ]);
    }
}
