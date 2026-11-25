<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('attendances')) {
            Schema::create('attendances', function (Blueprint $table) {
                $table->id();
                $table->foreignId('business_id')->constrained()->cascadeOnDelete();
                $table->foreignId('user_id')->constrained()->cascadeOnDelete();
                $table->dateTime('clock_in');
                $table->dateTime('clock_out')->nullable();
                $table->text('note')->nullable();
                $table->tinyInteger('open_lock')->nullable();
                $table->timestamps();

                $table->unique(['user_id', 'open_lock']);
                $table->index(['business_id', 'clock_in']);
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('attendances');
    }
};
