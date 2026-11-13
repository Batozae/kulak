<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('restock_predictions', function (Blueprint $table) {
            $table->string('confidence')->change();
            $table->unique(['product_id', 'computed_on']);
        });

        Schema::table('forecast_backtests', function (Blueprint $table) {
            $table->unique(['product_id', 'computed_on', 'model']);
        });
    }

    public function down(): void
    {
        Schema::table('forecast_backtests', function (Blueprint $table) {
            $table->dropUnique(['product_id', 'computed_on', 'model']);
        });

        Schema::table('restock_predictions', function (Blueprint $table) {
            $table->dropUnique(['product_id', 'computed_on']);
            $table->decimal('confidence', 5, 4)->change();
        });
    }
};
