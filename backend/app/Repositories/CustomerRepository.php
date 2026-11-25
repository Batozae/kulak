<?php

namespace App\Repositories;

use App\Models\Customer;
use Illuminate\Database\Eloquent\Collection;

class CustomerRepository
{
    public function getForBusiness(int $businessId): Collection
    {
        return Customer::where('business_id', $businessId)->orderBy('name')->get();
    }

    public function findInBusiness(int $id, int $businessId): ?Customer
    {
        return Customer::where('id', $id)->where('business_id', $businessId)->first();
    }

    public function create(array $data): Customer
    {
        return Customer::create($data);
    }

    public function update(Customer $customer, array $data): Customer
    {
        $customer->update($data);

        return $customer->fresh();
    }
}
