<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Business\UpdateBusinessRequest;
use App\Http\Resources\BusinessResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class BusinessController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        return response()->json([
            'data' => new BusinessResource($request->user()->business),
        ]);
    }

    public function update(UpdateBusinessRequest $request): JsonResponse
    {
        $request->user()->business->update($request->validated());

        return response()->json([
            'data' => new BusinessResource($request->user()->business->fresh()),
        ]);
    }
}
