<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Cashier\CreateCashierRequest;
use App\Http\Requests\Cashier\UpdateCashierRequest;
use App\Http\Requests\Cashier\UpdatePaySettingRequest;
use App\Http\Resources\CashierPaySettingResource;
use App\Http\Resources\UserResource;
use App\Repositories\UserRepository;
use App\Services\CashierService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CashierController extends Controller
{
    public function __construct(
        private CashierService $service,
        private UserRepository $users,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $cashiers = $this->users->getCashiersForBusiness($request->user()->business_id);

        return response()->json([
            'data' => UserResource::collection($cashiers),
            'meta' => ['total' => $cashiers->count()],
        ]);
    }

    public function store(CreateCashierRequest $request): JsonResponse
    {
        $result = $this->service->create($request->user(), $request->validated());

        return response()->json([
            'data' => array_merge(
                (new UserResource($result['cashier']))->resolve($request),
                ['temp_pin' => $result['temp_pin']],
            ),
        ], 201);
    }

    public function update(UpdateCashierRequest $request, int $id): JsonResponse
    {
        $cashier = $this->users->findCashierInBusiness($id, $request->user()->business_id);

        if (! $cashier) {
            return response()->json(['message' => 'Kasir tidak ditemukan.'], 404);
        }

        $updated = $this->service->update($cashier, $request->validated());

        return response()->json([
            'data' => new UserResource($updated),
        ]);
    }

    public function resetPin(Request $request, int $id): JsonResponse
    {
        $cashier = $this->users->findCashierInBusiness($id, $request->user()->business_id);

        if (! $cashier) {
            return response()->json(['message' => 'Kasir tidak ditemukan.'], 404);
        }

        $tempPin = $this->service->resetPin($cashier);

        return response()->json([
            'data' => ['temp_pin' => $tempPin],
        ]);
    }

    public function getPaySetting(Request $request, int $id): JsonResponse
    {
        $cashier = $this->users->findCashierInBusiness($id, $request->user()->business_id);

        if (! $cashier) {
            return response()->json(['message' => 'Kasir tidak ditemukan.'], 404);
        }

        $setting = $this->service->getCurrentPaySetting($cashier);

        return response()->json([
            'data' => $setting ? new CashierPaySettingResource($setting) : null,
        ]);
    }

    public function updatePaySetting(UpdatePaySettingRequest $request, int $id): JsonResponse
    {
        $cashier = $this->users->findCashierInBusiness($id, $request->user()->business_id);

        if (! $cashier) {
            return response()->json(['message' => 'Kasir tidak ditemukan.'], 404);
        }

        $setting = $this->service->updatePaySetting($cashier, $request->user(), $request->validated());

        return response()->json([
            'data' => new CashierPaySettingResource($setting),
        ]);
    }
}
