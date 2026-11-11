<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('stock_opnames', function (Blueprint $t) {
            $t->id();
            $t->foreignId('business_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->constrained();
            $t->string('note')->nullable();
            $t->timestamps();
            $t->index(['business_id', 'created_at']);
        });

        Schema::create('stock_opname_items', function (Blueprint $t) {
            $t->id();
            $t->foreignId('business_id')->constrained()->cascadeOnDelete();
            $t->foreignId('opname_id')->constrained('stock_opnames')->cascadeOnDelete();
            $t->foreignId('product_id')->constrained();
            $t->integer('system_qty');
            $t->unsignedInteger('counted_qty');
            $t->integer('diff');
            $t->string('reason')->nullable();
            $t->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('stock_opname_items');
        Schema::dropIfExists('stock_opnames');
    }
};
