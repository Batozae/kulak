<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Stock\SavePurchaseInvoiceRequest;
use App\Http\Requests\Prediction\FromSuggestionsRequest;
use App\Http\Resources\PurchaseInvoiceResource;
use App\Repositories\PurchaseInvoiceRepository;
use App\Services\PurchaseInvoiceService;
use App\Services\RestockSuggestionService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class PurchaseInvoiceController extends Controller
{
    public function __construct(
        private PurchaseInvoiceService $service,
        private PurchaseInvoiceRepository $repo,
        private RestockSuggestionService $suggestions,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $p = $this->repo->paginate($request->user()->business_id, $request->query());

        return response()->json([
            'data' => PurchaseInvoiceResource::collection($p->items()),
            'meta' => [
                'current_page' => $p->currentPage(),
                'per_page'     => $p->perPage(),
                'total'        => $p->total(),
                'last_page'    => $p->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $id): JsonResponse
    {
        $invoice = $this->repo->find($id, $request->user()->business_id);
        if (!$invoice) {
            throw new NotFoundHttpException('Faktur tidak ditemukan.');
        }

        return response()->json(['data' => new PurchaseInvoiceResource($invoice)]);
    }

    public function store(SavePurchaseInvoiceRequest $request): JsonResponse
    {
        $invoice = $this->service->create($request->user(), $request->validated());

        return response()->json(['data' => new PurchaseInvoiceResource($invoice)], 201);
    }

    public function update(SavePurchaseInvoiceRequest $request, int $id): JsonResponse
    {
        $invoice = $this->service->update($request->user(), $id, $request->validated());

        return response()->json(['data' => new PurchaseInvoiceResource($invoice)]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $this->service->delete($request->user(), $id);

        return response()->json(['data' => ['message' => 'Draf faktur berhasil dihapus.']]);
    }

    public function receive(Request $request, int $id): JsonResponse
    {
        $invoice = $this->service->receive($request->user(), $id);

        return response()->json(['data' => new PurchaseInvoiceResource($invoice)]);
    }

    public function fromSuggestions(FromSuggestionsRequest $request): JsonResponse
    {
        $result = $this->suggestions->draft($request->user(), $request->validated());
        $created = $result['invoices'];
        return response()->json([
            'data' => PurchaseInvoiceResource::collection($created),
            'meta' => [
                'skipped_no_supplier' => $result['skipped_no_supplier'],
                'skipped_already_drafted' => $result['skipped_already_drafted'],
            ],
        ], $created === [] ? 200 : 201);
    }
}
