<?php

namespace App\Services;

use App\Enums\UserRole;
use App\Models\Product;
use App\Models\User;
use App\Repositories\ProductRepository;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

class ProductService
{
    public function __construct(
        private ProductRepository $products,
        private AuditLogger $auditLogger
    ) {}

    public function list(User $user, array $filters): LengthAwarePaginator
    {
        $perPage = isset($filters['per_page']) ? (int) $filters['per_page'] : 50;
        if ($perPage < 1) {
            $perPage = 50;
        } elseif ($perPage > 200) {
            $perPage = 200;
        }

        $canIncludeInactive = ($user->role === UserRole::Owner);

        return $this->products->paginateForBusiness(
            $user->business_id,
            $filters,
            $perPage,
            $canIncludeInactive
        );
    }

    public function create(User $user, array $data): Product
    {
        $data['business_id'] = $user->business_id;

        // Abaikan field yang tidak boleh diisi langsung dari klien
        unset($data['stock_qty'], $data['first_stocked_at']);

        return $this->products->create($data);
    }

    public function update(User $user, int $id, array $data): Product
    {
        $product = $this->products->findInBusiness($id, $user->business_id);
        if (!$product) {
            throw new NotFoundHttpException('Produk tidak ditemukan.');
        }

        // Abaikan field yang tidak boleh diisi langsung dari klien
        unset($data['stock_qty'], $data['first_stocked_at']);

        // Aturan: avg_cost di PUT hanya boleh berubah bila stock_qty = 0, selain itu 422
        if (array_key_exists('avg_cost', $data) && (int) $data['avg_cost'] !== (int) $product->avg_cost) {
            if ($product->stock_qty > 0) {
                throw ValidationException::withMessages([
                    'avg_cost' => ['Harga pokok (avg_cost) hanya dapat diubah jika sisa stok adalah 0.'],
                ]);
            }
        }

        $priceChanged = false;
        $beforePrice = [
            'sell_price' => $product->sell_price,
            'avg_cost'   => $product->avg_cost,
        ];

        if (
            (array_key_exists('sell_price', $data) && (int) $data['sell_price'] !== (int) $product->sell_price) ||
            (array_key_exists('avg_cost', $data) && (int) $data['avg_cost'] !== (int) $product->avg_cost)
        ) {
            $priceChanged = true;
        }

        $updatedProduct = $this->products->update($product, $data);

        if ($priceChanged) {
            $afterPrice = [
                'sell_price' => $updatedProduct->sell_price,
                'avg_cost'   => $updatedProduct->avg_cost,
            ];

            $this->auditLogger->log('product.price_update', $updatedProduct, $beforePrice, $afterPrice);
        }

        return $updatedProduct;
    }

    public function delete(User $user, int $id): Product
    {
        $product = $this->products->findInBusiness($id, $user->business_id);
        if (!$product) {
            throw new NotFoundHttpException('Produk tidak ditemukan.');
        }

        return $this->products->update($product, ['is_active' => false]);
    }

    public function uploadImage(User $user, int $id, UploadedFile $file): Product
    {
        $product = $this->products->findInBusiness($id, $user->business_id);
        if (!$product) {
            throw new NotFoundHttpException('Produk tidak ditemukan.');
        }

        // Bila sudah ada foto, hapus file lama dari disk local
        if ($product->image_path && Storage::disk('local')->exists($product->image_path)) {
            Storage::disk('local')->delete($product->image_path);
        }

        $extension = $file->getClientOriginalExtension() ?: $file->extension();
        $filename = (string) Str::ulid() . '.' . $extension;
        $folder = "products/{$user->business_id}";
        $path = $file->storeAs($folder, $filename, 'local');

        return $this->products->update($product, ['image_path' => $path]);
    }

    public function deleteImage(User $user, int $id): Product
    {
        $product = $this->products->findInBusiness($id, $user->business_id);
        if (!$product) {
            throw new NotFoundHttpException('Produk tidak ditemukan.');
        }

        if ($product->image_path && Storage::disk('local')->exists($product->image_path)) {
            Storage::disk('local')->delete($product->image_path);
        }

        return $this->products->update($product, ['image_path' => null]);
    }
}
