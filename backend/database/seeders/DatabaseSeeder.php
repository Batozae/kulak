<?php

namespace Database\Seeders;

use App\Enums\UserRole;
use App\Models\Business;
use App\Models\Category;
use App\Models\Customer;
use App\Models\Product;
use App\Models\Promo;
use App\Models\Supplier;
use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    public function run(): void
    {
        // Guard: jangan jalankan di production
        if (app()->isProduction()) {
            $this->command->warn('Seeder dilewati: environment production.');
            return;
        }

        $b1 = Business::create(['name' => 'Toko Maju Jaya']);
        $b2 = Business::create(['name' => 'Warung Sumber Rejeki']);

        // Bisnis A: owner
        User::create([
            'business_id'     => $b1->id,
            'name'            => 'Pemilik Satu',
            'email'           => 'owner1@kulak.test',
            'password'        => Hash::make('password'),
            'role'            => UserRole::Owner,
            'is_active'       => true,
            'must_change_pin' => false,
        ]);

        // Bisnis A: kasir1 (PIN 123456, must_change=false)
        User::create([
            'business_id'     => $b1->id,
            'name'            => 'Kasir Satu',
            'username'        => 'kasir1',
            'email'           => null,
            'password'        => Hash::make(\Illuminate\Support\Str::random(32)),
            'role'            => UserRole::Cashier,
            'pin'             => Hash::make('123456'),
            'must_change_pin' => false,
            'is_active'       => true,
        ]);

        // Bisnis A: kasir2 (PIN 123456, must_change=true)
        User::create([
            'business_id'     => $b1->id,
            'name'            => 'Kasir Dua',
            'username'        => 'kasir2',
            'email'           => null,
            'password'        => Hash::make(\Illuminate\Support\Str::random(32)),
            'role'            => UserRole::Cashier,
            'pin'             => Hash::make('123456'),
            'must_change_pin' => true,
            'is_active'       => true,
        ]);

        // Bisnis B: owner
        User::create([
            'business_id'     => $b2->id,
            'name'            => 'Pemilik Dua',
            'email'           => 'owner2@kulak.test',
            'password'        => Hash::make('password'),
            'role'            => UserRole::Owner,
            'is_active'       => true,
            'must_change_pin' => false,
        ]);

        // ─── Seeder Katalog (Bisnis A saja) ──────────────────────────────────
        // 3 Kategori
        $catMakanan  = Category::create(['business_id' => $b1->id, 'name' => 'Makanan']);
        $catMinuman  = Category::create(['business_id' => $b1->id, 'name' => 'Minuman']);
        $catSembako  = Category::create(['business_id' => $b1->id, 'name' => 'Sembako']);

        // 2 Supplier
        $supIndofood = Supplier::create([
            'business_id'    => $b1->id,
            'name'           => 'PT Indofood Sukses Makmur',
            'phone'          => '02157958822',
            'lead_time_days' => 2,
        ]);
        $supWings    = Supplier::create([
            'business_id'    => $b1->id,
            'name'           => 'PT Wings Surya',
            'phone'          => '0214601111',
            'lead_time_days' => 3,
        ]);

        // 12 Produk dengan barcode 8990000000001..8990000000012
        // Produk #1: "Indomie Goreng", sell 3500, avg_cost 2800, stock 40, min_stock 10
        $productsData = [
            [
                'name'              => 'Indomie Goreng',
                'category_id'       => $catMakanan->id,
                'supplier_id'       => $supIndofood->id,
                'barcode'           => '8990000000001',
                'sell_price'        => 3500,
                'avg_cost'          => 2800,
                'stock_qty'         => 40,
                'min_stock'         => 10,
                'target_cover_days' => 7,
            ],
            [
                'name'              => 'Indomie Kuah Ayam Bawang',
                'category_id'       => $catMakanan->id,
                'supplier_id'       => $supIndofood->id,
                'barcode'           => '8990000000002',
                'sell_price'        => 3500,
                'avg_cost'          => 2800,
                'stock_qty'         => 30,
                'min_stock'         => 10,
                'target_cover_days' => 7,
            ],
            [
                'name'              => 'Mie Sedaap Goreng',
                'category_id'       => $catMakanan->id,
                'supplier_id'       => $supWings->id,
                'barcode'           => '8990000000003',
                'sell_price'        => 3400,
                'avg_cost'          => 2700,
                'stock_qty'         => 25,
                'min_stock'         => 10,
                'target_cover_days' => 7,
            ],
            [
                'name'              => 'Teh Botol Sosro 450ml',
                'category_id'       => $catMinuman->id,
                'supplier_id'       => $supIndofood->id,
                'barcode'           => '8990000000004',
                'sell_price'        => 6000,
                'avg_cost'          => 4800,
                'stock_qty'         => 50,
                'min_stock'         => 15,
                'target_cover_days' => 5,
            ],
            [
                'name'              => 'Floridina Orange 350ml',
                'category_id'       => $catMinuman->id,
                'supplier_id'       => $supWings->id,
                'barcode'           => '8990000000005',
                'sell_price'        => 3500,
                'avg_cost'          => 2700,
                'stock_qty'         => 45,
                'min_stock'         => 12,
                'target_cover_days' => 5,
            ],
            [
                'name'              => 'Aqua Botol 600ml',
                'category_id'       => $catMinuman->id,
                'supplier_id'       => $supIndofood->id,
                'barcode'           => '8990000000006',
                'sell_price'        => 4000,
                'avg_cost'          => 3000,
                'stock_qty'         => 60,
                'min_stock'         => 20,
                'target_cover_days' => 4,
            ],
            [
                'name'              => 'Minyak Goreng Bimoli 1L',
                'category_id'       => $catSembako->id,
                'supplier_id'       => $supIndofood->id,
                'barcode'           => '8990000000007',
                'sell_price'        => 21000,
                'avg_cost'          => 18500,
                'stock_qty'         => 20,
                'min_stock'         => 5,
                'target_cover_days' => 7,
            ],
            [
                'name'              => 'Minyak Goreng Sedaap 1L',
                'category_id'       => $catSembako->id,
                'supplier_id'       => $supWings->id,
                'barcode'           => '8990000000008',
                'sell_price'        => 20500,
                'avg_cost'          => 18000,
                'stock_qty'         => 18,
                'min_stock'         => 5,
                'target_cover_days' => 7,
            ],
            [
                'name'              => 'Gula Pasir Gulaku 1kg',
                'category_id'       => $catSembako->id,
                'supplier_id'       => $supIndofood->id,
                'barcode'           => '8990000000009',
                'sell_price'        => 18000,
                'avg_cost'          => 15500,
                'stock_qty'         => 22,
                'min_stock'         => 8,
                'target_cover_days' => 7,
            ],
            [
                'name'              => 'Beras Rojolele 5kg',
                'category_id'       => $catSembako->id,
                'supplier_id'       => $supIndofood->id,
                'barcode'           => '8990000000010',
                'sell_price'        => 74000,
                'avg_cost'          => 66000,
                'stock_qty'         => 15,
                'min_stock'         => 4,
                'target_cover_days' => 10,
            ],
            [
                'name'              => 'Kecap Manis Sedaap 550ml',
                'category_id'       => $catSembako->id,
                'supplier_id'       => $supWings->id,
                'barcode'           => '8990000000011',
                'sell_price'        => 20000,
                'avg_cost'          => 16500,
                'stock_qty'         => 14,
                'min_stock'         => 4,
                'target_cover_days' => 7,
            ],
            [
                'name'              => 'Chitato Rasa Sapi Panggang 68g',
                'category_id'       => $catMakanan->id,
                'supplier_id'       => $supIndofood->id,
                'barcode'           => '8990000000012',
                'sell_price'        => 11500,
                'avg_cost'          => 9500,
                'stock_qty'         => 35,
                'min_stock'         => 8,
                'target_cover_days' => 7,
            ],
        ];

        $createdProducts = [];
        foreach ($productsData as $pData) {
            $stock = $pData['stock_qty'];
            unset($pData['stock_qty']);

            $product = new Product();
            $product->business_id = $b1->id;
            $product->fill($pData);
            // Jalan pintas dev untuk stock_qty
            $product->forceFill([
                'stock_qty'        => $stock,
                'first_stocked_at' => now(),
            ]);
            $product->save();
            $createdProducts[] = $product;
        }

        // 2 Pelanggan
        Customer::create([
            'business_id' => $b1->id,
            'name'        => 'Budi Santoso',
            'phone'       => '081234567890',
        ]);
        Customer::create([
            'business_id' => $b1->id,
            'name'        => 'Siti Rahmawati',
            'phone'       => '089876543210',
        ]);

        // 2 Promo
        // Promo 1: Diskon nominal untuk Indomie Goreng
        Promo::create([
            'business_id'  => $b1->id,
            'name'         => 'Diskon Khusus Indomie',
            'type'         => 'nominal',
            'scope'        => 'product',
            'product_id'   => $createdProducts[0]->id,
            'value'        => 500,
            'min_purchase' => 0,
            'starts_at'    => now()->subDays(1),
            'ends_at'      => now()->addDays(30),
            'is_active'    => true,
        ]);
        // Promo 2: Diskon persen untuk total transaksi
        Promo::create([
            'business_id'  => $b1->id,
            'name'         => 'Diskon Belanja Gajian 5%',
            'type'         => 'percent',
            'scope'        => 'transaction',
            'product_id'   => null,
            'value'        => 5,
            'min_purchase' => 50000,
            'starts_at'    => now()->subDays(1),
            'ends_at'      => now()->addDays(14),
            'is_active'    => true,
        ]);
    }
}
