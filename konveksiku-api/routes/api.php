<?php

use App\Http\Controllers\AdminCustomerController;
use App\Http\Controllers\AdminOrderController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\ChatController;
use App\Http\Controllers\FileController;
use App\Http\Controllers\NotificationController;
use App\Http\Controllers\OrderController;
use App\Http\Controllers\PasswordResetController;
use App\Http\Controllers\ProfileController;
use App\Http\Controllers\ReportController;
use App\Http\Controllers\SettingsController;
use App\Http\Controllers\StockController;
use Illuminate\Support\Facades\Route;

// ---------- Publik ----------
Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

// Lupa kata sandi (dibatasi agar tidak bisa ditebak-tebak)
Route::middleware('throttle:10,1')->group(function () {
    Route::post('/forgot-password', [PasswordResetController::class, 'forgot']);
    Route::post('/verify-reset-code', [PasswordResetController::class, 'verify']);
    Route::post('/reset-password', [PasswordResetController::class, 'reset']);
});

// ---------- Harus login ----------
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);

    // Profil
    Route::put('/me', [ProfileController::class, 'update']);
    Route::post('/me/email-code', [ProfileController::class, 'emailCode']);
    Route::put('/me/password', [ProfileController::class, 'password']);
    Route::get('/me/avatar', [ProfileController::class, 'avatarShow']);
    Route::post('/me/avatar', [ProfileController::class, 'avatarUpload']);
    Route::delete('/me/avatar', [ProfileController::class, 'avatarDelete']);

    // Harga, info toko, metode pembayaran
    Route::get('/settings', [SettingsController::class, 'show']);
    Route::get('/qris', [SettingsController::class, 'qris']);

    // Pesanan
    Route::get('/orders', [OrderController::class, 'index']);
    Route::post('/orders', [OrderController::class, 'store']);
    Route::get('/orders/{order}', [OrderController::class, 'show']);
    Route::post('/orders/{order}/payments', [OrderController::class, 'addPayment']);
    Route::post('/orders/{order}/revision', [OrderController::class, 'revision']);
    Route::post('/orders/{order}/payoff', [OrderController::class, 'payoff']);

    // Berkas (bukti transfer, desain, foto)
    Route::get('/payments/{payment}/proof', [FileController::class, 'proof']);
    Route::get('/order-files/{file}', [FileController::class, 'file']);

    // Chat dengan admin
    Route::get('/chat', [ChatController::class, 'mine']);
    Route::post('/chat', [ChatController::class, 'sendMine']);
    Route::post('/chat/read', [ChatController::class, 'readMine']);
    Route::get('/chat-files/{id}', [FileController::class, 'chatFile'])->whereNumber('id');

    // Notifikasi (pelanggan: milikku, admin: notifikasi admin)
    Route::get('/notifications', [NotificationController::class, 'index']);
    Route::post('/notifications/read-all', [NotificationController::class, 'readAll']);
    Route::post('/notifications/{id}/read', [NotificationController::class, 'read'])->whereNumber('id');

    // ---------- Khusus admin ----------
    Route::middleware('admin')->prefix('admin')->group(function () {
        Route::get('/ping', fn () => ['message' => 'Halo admin']);

        Route::put('/settings/shop', [SettingsController::class, 'updateShop']);
        Route::put('/settings/payment', [SettingsController::class, 'updatePayment']);
        Route::put('/fabrics', [SettingsController::class, 'updateFabric']);
        Route::put('/bordir', [SettingsController::class, 'updateBordir']);
        Route::put('/prices', [SettingsController::class, 'updatePrices']);
        Route::put('/size-meters', [SettingsController::class, 'updateSizeMeters']);
        Route::post('/settings/shop/open', [SettingsController::class, 'shopOpen']);
        Route::post('/settings/payment/qris', [SettingsController::class, 'uploadQris']);
        Route::delete('/settings/payment/qris', [SettingsController::class, 'deleteQris']);

        Route::get('/orders', [AdminOrderController::class, 'index']);
        Route::post('/orders', [AdminOrderController::class, 'store']);
        Route::get('/orders/{order}', [AdminOrderController::class, 'show']);
        Route::post('/orders/{order}/approve-design', [AdminOrderController::class, 'approveDesign']);
        Route::post('/orders/{order}/request-revision', [AdminOrderController::class, 'requestRevision']);
        Route::post('/orders/{order}/stage', [AdminOrderController::class, 'stage']);
        Route::post('/orders/{order}/advance', [AdminOrderController::class, 'advance']);
        Route::post('/orders/{order}/photos', [AdminOrderController::class, 'photos']);
        Route::post('/orders/{order}/mark-paid', [AdminOrderController::class, 'markPaid']);
        Route::post('/orders/{order}/picked-up', [AdminOrderController::class, 'pickedUp']);
        Route::post('/payments/{payment}/verify', [AdminOrderController::class, 'verify']);
        Route::post('/payments/{payment}/reject', [AdminOrderController::class, 'reject']);

        // Chat
        Route::get('/chats', [ChatController::class, 'threads']);
        Route::get('/chats/{customer}', [ChatController::class, 'show'])->whereNumber('customer');
        Route::post('/chats/{customer}', [ChatController::class, 'sendAdmin'])->whereNumber('customer');
        Route::post('/chats/{customer}/read', [ChatController::class, 'readAdmin'])->whereNumber('customer');

        // Dashboard, laporan, pelanggan, piutang
        Route::get('/dashboard', [ReportController::class, 'dashboard']);
        Route::get('/reports', [ReportController::class, 'report']);
        Route::get('/customers', [AdminCustomerController::class, 'customers']);
        Route::get('/receivables', [AdminCustomerController::class, 'receivables']);

        // Stok
        Route::get('/stock', [StockController::class, 'index']);
        Route::post('/stock', [StockController::class, 'store']);
        Route::get('/stock/{id}', [StockController::class, 'show'])->whereNumber('id');
        Route::put('/stock/{id}', [StockController::class, 'update'])->whereNumber('id');
        Route::post('/stock/{id}/in', [StockController::class, 'stockIn'])->whereNumber('id');
        Route::post('/stock/{id}/out', [StockController::class, 'stockOut'])->whereNumber('id');
        Route::post('/stock/{id}/correct', [StockController::class, 'correct'])->whereNumber('id');
    });
});
