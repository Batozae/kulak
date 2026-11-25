<?php

namespace App\Repositories;

use App\Models\Supplier;
use Illuminate\Database\Eloquent\Collection;

class SupplierRepository
{
    public function getForBusiness(int $businessId): Collection
    {
        return Supplier::where('business_id', $businessId)->orderBy('name')->get();
    }

    public function findInBusiness(int $id, int $businessId): ?Supplier
    {
        return Supplier::where('id', $id)->where('business_id', $businessId)->first();
    }

    public function create(array $data): Supplier
    {
        return Supplier::create($data);
    }

    public function update(Supplier $supplier, array $data): Supplier
    {
        $supplier->update($data);

        return $supplier->fresh();
    }

    public function delete(Supplier $supplier): void
    {
        $supplier->delete();
    }

    public function isUsedByProducts(Supplier $supplier): bool
    {
        return $supplier->products()->exists();
    }
}
