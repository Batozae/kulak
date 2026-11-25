<?php

namespace App\Repositories;

use App\Models\Product;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;

class ProductRepository
{
    public function paginateForBusiness(
        int $businessId,
        array $filters = [],
        int $perPage = 50,
        bool $canIncludeInactive = false
    ): LengthAwarePaginator {
        $query = Product::where('business_id', $businessId);

        $includeInactive = $canIncludeInactive && ! empty($filters['include_inactive']);
        if (! $includeInactive) {
            $query->where('is_active', true);
        }

        if (! empty($filters['barcode'])) {
            $query->where('barcode', $filters['barcode']);
        }

        if (! empty($filters['category_id'])) {
            $query->where('category_id', $filters['category_id']);
        }

        if (! empty($filters['q'])) {
            $q = $filters['q'];
            $query->where(function ($sub) use ($q) {
                $sub->where('name', 'like', "%{$q}%")
                    ->orWhere('barcode', $q);
            });
        }

        return $query->orderBy('name')->paginate($perPage);
    }

    public function findInBusiness(int $id, int $businessId): ?Product
    {
        return Product::where('id', $id)->where('business_id', $businessId)->first();
    }

    public function create(array $data): Product
    {
        return Product::create($data)->refresh();
    }

    public function update(Product $product, array $data): Product
    {
        $product->update($data);

        return $product->fresh();
    }
}
