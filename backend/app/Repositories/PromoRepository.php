<?php

namespace App\Repositories;

use App\Models\Promo;
use Illuminate\Database\Eloquent\Collection;

class PromoRepository
{
    public function getForBusiness(int $businessId): Collection
    {
        return Promo::where('business_id', $businessId)->orderByDesc('id')->get();
    }

    public function findInBusiness(int $id, int $businessId): ?Promo
    {
        return Promo::where('id', $id)->where('business_id', $businessId)->first();
    }

    public function create(array $data): Promo
    {
        return Promo::create($data);
    }

    public function update(Promo $promo, array $data): Promo
    {
        $promo->update($data);

        return $promo->fresh();
    }
}
