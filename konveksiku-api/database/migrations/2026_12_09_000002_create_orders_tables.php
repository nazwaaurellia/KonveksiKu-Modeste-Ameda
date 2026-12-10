<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('orders', function (Blueprint $table) {
            $table->id();
            $table->string('code', 20)->nullable()->unique(); // BK-0151, diisi setelah insert
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();

            $table->string('title');
            $table->string('product');
            $table->string('service')->default('Jahit Baju'); // Jahit Baju / Bordir Saja
            $table->string('fabric')->nullable();
            $table->string('colors')->nullable();
            $table->string('size_text')->nullable();          // mis. "M, L, XL"
            $table->string('bsize', 20)->nullable();          // ukuran bordir
            $table->string('positions')->nullable();          // letak bordir
            $table->string('threads')->nullable();            // warna benang
            $table->text('note')->nullable();
            $table->string('bordir_text')->nullable();
            $table->text('detail')->nullable();

            $table->boolean('with_bordir')->default(true);
            $table->boolean('has_design')->default(false);
            $table->boolean('own_material')->default(false);

            $table->unsignedInteger('qty');
            $table->unsignedInteger('bahan_unit')->default(0);
            $table->unsignedInteger('jahit_unit')->default(0);
            $table->unsignedInteger('bordir_unit')->default(0);
            $table->unsignedBigInteger('total')->default(0);  // dihitung server

            // menunggu_dp, menunggu_verifikasi, menunggu_desain, dibordir, selesai, diambil
            $table->string('status', 30)->default('menunggu_dp');
            $table->unsignedTinyInteger('prod_stage')->default(0);
            $table->boolean('revisi')->default(false);
            $table->text('revisi_note')->nullable();
            $table->string('operator')->nullable();
            $table->boolean('goods_received')->default(false);
            $table->boolean('stock_used')->default(false);
            $table->string('pay_method')->nullable();

            $table->timestamps();
            $table->index(['user_id', 'status']);
        });

        // Rincian kebutuhan kain per ukuran (BahanRow)
        Schema::create('order_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->string('size');
            $table->string('fabric');
            $table->unsignedInteger('qty');
            $table->decimal('meters', 5, 2);
            $table->unsignedInteger('price_per_m');
            $table->timestamps();
        });

        // Berkas: desain produk, desain bordir, foto progress
        Schema::create('order_files', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->string('kind', 20);                 // design / bordir / progress
            $table->unsignedTinyInteger('stage')->nullable(); // tahap untuk foto progress
            $table->string('path');
            $table->string('original_name')->nullable();
            $table->timestamps();
        });

        // Pembayaran: DP dan pelunasan, dengan status verifikasi
        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->string('type', 20);                 // dp / pelunasan
            $table->unsignedBigInteger('amount');
            $table->string('method')->nullable();
            $table->string('proof_path')->nullable();
            $table->string('status', 20)->default('pending'); // pending / verified / rejected
            $table->string('note')->nullable();
            $table->timestamp('verified_at')->nullable();
            $table->timestamps();
            $table->index(['order_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('payments');
        Schema::dropIfExists('order_files');
        Schema::dropIfExists('order_items');
        Schema::dropIfExists('orders');
    }
};
