<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->foreignId('business_id')->nullable()->after('id')
                ->constrained()->nullOnDelete();
            $table->string('role')->default('owner')->after('password'); // owner | cashier
            $table->string('pin')->nullable();                            // di-hash, dipakai kasir
            $table->boolean('must_change_pin')->default(false);
            $table->boolean('is_active')->default(true);
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropConstrainedForeignId('business_id');
            $table->dropColumn(['role', 'pin', 'must_change_pin', 'is_active']);
        });
    }
};
