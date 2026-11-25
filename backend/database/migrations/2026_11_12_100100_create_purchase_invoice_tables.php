<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('purchase_invoices', function (Blueprint $t) {
            $t->id();
            $t->foreignId('business_id')->constrained()->cascadeOnDelete();
            $t->foreignId('supplier_id')->constrained();
            $t->enum('status', ['draft', 'received'])->default('draft');
            $t->enum('source', ['manual', 'auto'])->default('manual');
            $t->string('reference_no', 100)->nullable();
            $t->date('invoice_date');
            $t->dateTime('received_at')->nullable();
            $t->unsignedBigInteger('total')->default(0);
            $t->foreignId('created_by')->constrained('users');
            $t->timestamps();
            $t->index(['business_id', 'status', 'invoice_date']);
        });

        Schema::create('purchase_invoice_items', function (Blueprint $t) {
            $t->id();
            $t->foreignId('business_id')->constrained()->cascadeOnDelete();
            $t->foreignId('invoice_id')->constrained('purchase_invoices')->cascadeOnDelete();
            $t->foreignId('product_id')->constrained();
            $t->unsignedInteger('qty');
            $t->unsignedInteger('unit_cost');
            $t->timestamps();
            $t->unique(['invoice_id', 'product_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('purchase_invoice_items');
        Schema::dropIfExists('purchase_invoices');
    }
};
