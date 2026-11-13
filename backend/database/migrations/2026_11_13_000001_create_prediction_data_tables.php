<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('product_daily_sales', function (Blueprint $table) {
            $table->id();
            $table->foreignId('business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('product_id')->constrained()->cascadeOnDelete();
            $table->date('date');
            $table->unsignedInteger('qty_sold')->default(0);
            $table->unsignedBigInteger('revenue')->default(0);
            $table->boolean('stockout_flag')->default(false);
            $table->boolean('is_simulated')->default(false);
            $table->timestamps();
            $table->unique(['product_id', 'date']);
        });

        Schema::create('restock_predictions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('product_id')->constrained()->cascadeOnDelete();
            $table->date('computed_on');
            $table->string('model');
            $table->decimal('daily_rate', 12, 4);
            $table->unsignedInteger('days_left')->nullable();
            $table->unsignedInteger('safety_stock');
            $table->unsignedInteger('reorder_point');
            $table->unsignedInteger('suggested_qty');
            $table->unsignedBigInteger('est_cost');
            $table->decimal('confidence', 5, 4);
            $table->boolean('fallback_used')->default(false);
            $table->timestamps();
        });

        Schema::create('forecast_backtests', function (Blueprint $table) {
            $table->id();
            $table->foreignId('business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('product_id')->constrained()->cascadeOnDelete();
            $table->date('computed_on');
            $table->string('model');
            $table->date('window_start');
            $table->date('window_end');
            $table->decimal('mae', 12, 4)->nullable();
            $table->decimal('wape', 12, 4)->nullable();
            $table->boolean('selected')->default(false);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('forecast_backtests');
        Schema::dropIfExists('restock_predictions');
        Schema::dropIfExists('product_daily_sales');
    }
};
