<?php

namespace App\Services;

use App\Models\Promo;
use App\Models\User;
use App\Repositories\PromoRepository;
use Illuminate\Database\Eloquent\Collection;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class PromoService
{
    public function __construct(private PromoRepository $promos) {}

    public function list(User $user): Collection
    {
        return $this->promos->getForBusiness($user->business_id);
    }

    public function create(User $user, array $data): Promo
    {
        $data['business_id'] = $user->business_id;

        return $this->promos->create($data);
    }

    public function update(User $user, int $id, array $data): Promo
    {
        $promo = $this->promos->findInBusiness($id, $user->business_id);
        if (! $promo) {
            throw new NotFoundHttpException('Promo tidak ditemukan.');
        }

        return $this->promos->update($promo, $data);
    }

    public function delete(User $user, int $id): Promo
    {
        $promo = $this->promos->findInBusiness($id, $user->business_id);
        if (! $promo) {
            throw new NotFoundHttpException('Promo tidak ditemukan.');
        }

        return $this->promos->update($promo, ['is_active' => false]);
    }
}
