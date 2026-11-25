<?php

namespace App\Services;

use App\Models\Customer;
use App\Models\User;
use App\Repositories\CustomerRepository;
use Illuminate\Database\Eloquent\Collection;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class CustomerService
{
    public function __construct(private CustomerRepository $customers) {}

    public function list(User $user): Collection
    {
        return $this->customers->getForBusiness($user->business_id);
    }

    public function create(User $user, array $data): Customer
    {
        $data['business_id'] = $user->business_id;

        return $this->customers->create($data);
    }

    public function update(User $user, int $id, array $data): Customer
    {
        $customer = $this->customers->findInBusiness($id, $user->business_id);
        if (! $customer) {
            throw new NotFoundHttpException('Pelanggan tidak ditemukan.');
        }

        return $this->customers->update($customer, $data);
    }
}
