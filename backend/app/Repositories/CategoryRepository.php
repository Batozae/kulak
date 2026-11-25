<?php

namespace App\Repositories;

use App\Models\Category;
use Illuminate\Database\Eloquent\Collection;

class CategoryRepository
{
    public function getForBusiness(int $businessId): Collection
    {
        return Category::withCount('products')
            ->where('business_id', $businessId)
            ->orderBy('name')
            ->get();
    }

    public function findInBusiness(int $id, int $businessId): ?Category
    {
        return Category::withCount('products')
            ->where('id', $id)
            ->where('business_id', $businessId)
            ->first();
    }

    public function create(array $data): Category
    {
        return Category::create($data);
    }

    public function update(Category $category, array $data): Category
    {
        $category->update($data);

        return $category->fresh()->loadCount('products');
    }

    public function delete(Category $category): void
    {
        $category->delete();
    }

    public function isUsedByProducts(Category $category): bool
    {
        return $category->products()->exists();
    }
}
