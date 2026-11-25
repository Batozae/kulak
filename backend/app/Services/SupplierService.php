<?php

namespace App\Services;

use App\Models\Supplier;
use App\Models\User;
use App\Repositories\SupplierRepository;
use Illuminate\Database\Eloquent\Collection;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class SupplierService
{
    public function __construct(private SupplierRepository $suppliers) {}

    public function list(User $user): Collection
    {
        return $this->suppliers->getForBusiness($user->business_id);
    }

    public function create(User $user, array $data): Supplier
    {
        $data['business_id'] = $user->business_id;

        return $this->suppliers->create($data);
    }

    public function update(User $user, int $id, array $data): Supplier
    {
        $supplier = $this->suppliers->findInBusiness($id, $user->business_id);
        if (! $supplier) {
            throw new NotFoundHttpException('Supplier tidak ditemukan.');
        }

        return $this->suppliers->update($supplier, $data);
    }

    public function delete(User $user, int $id): void
    {
        $supplier = $this->suppliers->findInBusiness($id, $user->business_id);
        if (! $supplier) {
            throw new NotFoundHttpException('Supplier tidak ditemukan.');
        }

        if ($this->suppliers->isUsedByProducts($supplier)) {
            throw new ConflictHttpException('Supplier tidak dapat dihapus karena masih digunakan oleh produk.');
        }

        $this->suppliers->delete($supplier);
    }
}
