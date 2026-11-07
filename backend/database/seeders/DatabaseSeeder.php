<?php

namespace Database\Seeders;

use App\Enums\UserRole;
use App\Models\Business;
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
            'business_id'    => $b1->id,
            'name'           => 'Pemilik Satu',
            'email'          => 'owner1@kulak.test',
            'password'       => Hash::make('password'),
            'role'           => UserRole::Owner,
            'is_active'      => true,
            'must_change_pin' => false,
        ]);

        // Bisnis A: kasir1 (PIN 123456, must_change=false)
        User::create([
            'business_id'    => $b1->id,
            'name'           => 'Kasir Satu',
            'username'       => 'kasir1',
            'email'          => null,
            'password'       => Hash::make(\Illuminate\Support\Str::random(32)),
            'role'           => UserRole::Cashier,
            'pin'            => Hash::make('123456'),
            'must_change_pin' => false,
            'is_active'      => true,
        ]);

        // Bisnis A: kasir2 (PIN 123456, must_change=true)
        User::create([
            'business_id'    => $b1->id,
            'name'           => 'Kasir Dua',
            'username'       => 'kasir2',
            'email'          => null,
            'password'       => Hash::make(\Illuminate\Support\Str::random(32)),
            'role'           => UserRole::Cashier,
            'pin'            => Hash::make('123456'),
            'must_change_pin' => true,
            'is_active'      => true,
        ]);

        // Bisnis B: owner
        User::create([
            'business_id'    => $b2->id,
            'name'           => 'Pemilik Dua',
            'email'          => 'owner2@kulak.test',
            'password'       => Hash::make('password'),
            'role'           => UserRole::Owner,
            'is_active'      => true,
            'must_change_pin' => false,
        ]);
    }
}
