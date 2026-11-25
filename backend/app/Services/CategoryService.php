<?php

namespace App\Services;

use App\Models\Category;
use App\Models\Product;
use App\Models\User;
use App\Repositories\CategoryRepository;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class CategoryService
{
    public function __construct(private CategoryRepository $categories) {}

    public function list(User $user): Collection
    {
        return $this->categories->getForBusiness($user->business_id);
    }

    public function create(User $user, array $data): Category
    {
        return DB::transaction(function () use ($user, $data) {
            $productIds = $data['product_ids'] ?? [];
            unset($data['product_ids']);

            $data['business_id'] = $user->business_id;
            $category = $this->categories->create($data);

            if (! empty($productIds)) {
                Product::where('business_id', $user->business_id)
                    ->whereIn('id', $productIds)
                    ->update(['category_id' => $category->id]);
            }

            return $category->loadCount('products');
        });
    }

    public function update(User $user, int $id, array $data): Category
    {
        return DB::transaction(function () use ($user, $id, $data) {
            $category = $this->categories->findInBusiness($id, $user->business_id);
            if (! $category) {
                throw new NotFoundHttpException('Kategori tidak ditemukan.');
            }

            $productIds = $data['product_ids'] ?? null;
            unset($data['product_ids']);

            $updated = $this->categories->update($category, $data);

            if (! empty($productIds)) {
                Product::where('business_id', $user->business_id)
                    ->whereIn('id', $productIds)
                    ->update(['category_id' => $updated->id]);
            }

            return $updated->loadCount('products');
        });
    }

    public function delete(User $user, int $id): void
    {
        $category = $this->categories->findInBusiness($id, $user->business_id);
        if (! $category) {
            throw new NotFoundHttpException('Kategori tidak ditemukan.');
        }

        if ($this->categories->isUsedByProducts($category)) {
            throw new ConflictHttpException('Kategori tidak dapat dihapus karena masih digunakan oleh produk.');
        }

        $this->categories->delete($category);
    }
}
