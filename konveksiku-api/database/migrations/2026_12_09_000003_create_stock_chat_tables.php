<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('stock_items', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('cat', 30);                  // Kain / Benang bordir / Aksesori
            $table->string('unit', 20);
            $table->integer('qty')->default(0);
            $table->integer('min')->default(0);
            $table->boolean('notify')->default(true);
            $table->timestamps();
            $table->index('cat');
        });

        // Riwayat: semua perubahan stok dicatat di sini
        Schema::create('stock_moves', function (Blueprint $table) {
            $table->id();
            $table->foreignId('stock_item_id')->constrained()->cascadeOnDelete();
            $table->string('kind', 20);                 // Stok masuk / Stok keluar / Koreksi
            $table->integer('delta');
            $table->integer('after');
            $table->string('reason')->nullable();
            $table->timestamps();
        });

        // Satu percakapan per pelanggan
        Schema::create('chat_messages', function (Blueprint $table) {
            $table->id();
            $table->foreignId('customer_id')->constrained('users')->cascadeOnDelete();
            $table->boolean('from_admin')->default(false);
            $table->text('text')->nullable();
            $table->string('file_path')->nullable();
            $table->string('file_name')->nullable();
            $table->timestamp('read_at')->nullable();
            $table->timestamps();
            $table->index(['customer_id', 'created_at']);
        });

        // Notifikasi aplikasi. user_id kosong = notifikasi untuk semua admin.
        // Dinamai app_notifications supaya tidak bentrok dengan tabel bawaan Laravel.
        Schema::create('app_notifications', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->cascadeOnDelete();
            $table->foreignId('order_id')->nullable()->constrained()->nullOnDelete();
            $table->string('kind', 20);                 // ready, photo, chat, stage, dp, warn
            $table->string('title');
            $table->text('body');
            $table->timestamp('read_at')->nullable();
            $table->timestamps();
            $table->index(['user_id', 'read_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('app_notifications');
        Schema::dropIfExists('chat_messages');
        Schema::dropIfExists('stock_moves');
        Schema::dropIfExists('stock_items');
    }
};
