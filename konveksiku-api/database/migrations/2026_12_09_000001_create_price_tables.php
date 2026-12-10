<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Harga kain per meter (kPrices.fabricPerM)
        Schema::create('fabrics', function (Blueprint $table) {
            $table->id();
            $table->string('name')->unique();
            $table->unsignedInteger('price_per_m');
            $table->timestamps();
        });

        // Produk: ongkos jahit + kebutuhan meter bawaan (kPrices.sewFee, kPrices.meters)
        Schema::create('products', function (Blueprint $table) {
            $table->id();
            $table->string('name')->unique();
            $table->unsignedInteger('sew_fee');
            $table->decimal('default_meters', 5, 2)->default(1.5);
            $table->timestamps();
        });

        // Kebutuhan kain per ukuran (kPrices.sizeMeters)
        Schema::create('size_meters', function (Blueprint $table) {
            $table->id();
            $table->string('product');
            $table->string('size');
            $table->decimal('meters', 5, 2);
            $table->timestamps();
            $table->unique(['product', 'size']);
        });

        // Harga bordir per ukuran (kPrices.bordir)
        Schema::create('bordir_prices', function (Blueprint $table) {
            $table->id();
            $table->string('size')->unique();
            $table->unsignedInteger('price');
            $table->timestamps();
        });

        // Pengaturan lain (info toko, metode pembayaran, dll.) disimpan sebagai JSON
        Schema::create('settings', function (Blueprint $table) {
            $table->id();
            $table->string('key')->unique();
            $table->json('value');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('settings');
        Schema::dropIfExists('bordir_prices');
        Schema::dropIfExists('size_meters');
        Schema::dropIfExists('products');
        Schema::dropIfExists('fabrics');
    }
};
