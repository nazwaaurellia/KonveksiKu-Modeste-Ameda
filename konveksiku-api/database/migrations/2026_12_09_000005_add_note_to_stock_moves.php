<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Catatan bebas, mis. penjelasan untuk stok keluar "Rusak".
        Schema::table('stock_moves', function (Blueprint $table) {
            $table->string('note', 150)->nullable()->after('reason');
        });
    }

    public function down(): void
    {
        Schema::table('stock_moves', function (Blueprint $table) {
            $table->dropColumn('note');
        });
    }
};
