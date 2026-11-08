<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('products', function (Blueprint $table) {
            $table->id();
            $table->foreignId('business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('category_id')->constrained()->restrictOnDelete();
            $table->foreignId('supplier_id')->nullable()->constrained()->nullOnDelete();
            $table->string('barcode')->nullable();
            $table->string('name');
            $table->unsignedInteger('sell_price');
            $table->unsignedInteger('avg_cost')->default(0);
            $table->integer('stock_qty')->default(0);
            $table->unsignedInteger('min_stock')->default(0);
            $table->unsignedInteger('target_cover_days')->default(7);
            $table->dateTime('first_stocked_at')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();

            $table->unique(['business_id', 'barcode']);
            $table->index(['business_id', 'name']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('products');
    }
};
