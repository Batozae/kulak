<?php

namespace Database\Seeders;
use App\Enums\UserRole;
use App\Models\Business;
use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
    $b1 = Business::create(['name' => 'Toko Maju Jaya']);
    $b2 = Business::create(['name' => 'Warung Sumber Rejeki']);

    User::create([
        'business_id' => $b1->id, 'name' => 'Pemilik Satu',
        'email' => 'owner1@kulak.test', 'password' => 'password',
        'role' => UserRole::Owner,
        ]);
    User::create([
        'business_id' => $b2->id, 'name' => 'Pemilik Dua',
        'email' => 'owner2@kulak.test', 'password' => 'password',
        'role' => UserRole::Owner,
        ]);
    User::create([
        'business_id' => $b1->id, 'name' => 'Kasir Satu',
        'email' => 'kasir1@kulak.test', 'password' => 'password',
        'role' => UserRole::Cashier, 'pin' => '123456', 'must_change_pin' => true,
        ]);
    }
}
