<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Riwayat stok "Dipakai pesanan" menyimpan pesanan mana yang memakainya.
        Schema::table('stock_moves', function (Blueprint $table) {
            $table->foreignId('order_id')->nullable()->after('reason')->constrained()->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('stock_moves', function (Blueprint $table) {
            $table->dropConstrainedForeignId('order_id');
        });
    }
};
