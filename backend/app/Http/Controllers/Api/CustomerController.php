<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Catalog\StoreCustomerRequest;
use App\Http\Requests\Catalog\UpdateCustomerRequest;
use App\Http\Resources\CustomerResource;
use App\Services\CustomerService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CustomerController extends Controller
{
    public function __construct(private CustomerService $customerService) {}

    public function index(Request $request): JsonResponse
    {
        $customers = $this->customerService->list($request->user());

        return response()->json([
            'data' => CustomerResource::collection($customers),
            'meta' => ['total' => $customers->count()],
        ]);
    }

    public function store(StoreCustomerRequest $request): JsonResponse
    {
        $customer = $this->customerService->create($request->user(), $request->validated());

        return response()->json([
            'data' => new CustomerResource($customer),
        ], 201);
    }

    public function update(UpdateCustomerRequest $request, int $id): JsonResponse
    {
        $customer = $this->customerService->update($request->user(), $id, $request->validated());

        return response()->json([
            'data' => new CustomerResource($customer),
        ]);
    }
}
