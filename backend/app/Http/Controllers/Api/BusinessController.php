<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Business\UpdateBusinessRequest;
use App\Http\Resources\BusinessResource;
use App\Models\Business;
use Illuminate\Support\Facades\Gate;

class BusinessController extends Controller
{
    public function show(Business $business): BusinessResource
    {
        Gate::authorize('view', $business);

        return new BusinessResource($business);
    }

    public function update(UpdateBusinessRequest $request, Business $business): BusinessResource
    {
        Gate::authorize('update', $business);

        $business->update($request->validated());

        return new BusinessResource($business);
    }
}
