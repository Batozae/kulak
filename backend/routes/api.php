<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BusinessController;
use App\Http\Controllers\Api\CashierController;
use App\Http\Middleware\OwnerMiddleware;
use App\Http\Middleware\PinChangedMiddleware;
use Illuminate\Support\Facades\Route;

// ─── Publik ───────────────────────────────────────────────────────────────────
Route::post('/register', [AuthController::class, 'register']);
Route::post('/register/verify', [AuthController::class, 'verifyOtp'])
    ->middleware(\Illuminate\Routing\Middleware\ThrottleRequests::class.':3,1');
Route::post('/register/resend', [AuthController::class, 'resendOtp'])
    ->middleware(\Illuminate\Routing\Middleware\ThrottleRequests::class.':3,1');

Route::post('/login', [AuthController::class, 'login'])
    ->middleware(\Illuminate\Routing\Middleware\ThrottleRequests::class.':5,1');
Route::post('/login/cashier', [AuthController::class, 'loginCashier'])
    ->middleware(\Illuminate\Routing\Middleware\ThrottleRequests::class.':5,1');

// ─── Auth ─────────────────────────────────────────────────────────────────────
Route::middleware('auth:sanctum')->group(function () {
    // Tanpa pin.changed
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/me/pin', [AuthController::class, 'updatePin'])
        ->middleware(\Illuminate\Routing\Middleware\ThrottleRequests::class.':5,1');
    Route::post('/me/pin/verify', [AuthController::class, 'verifyPin'])
        ->middleware(\Illuminate\Routing\Middleware\ThrottleRequests::class.':5,1');
    Route::post('/logout', [AuthController::class, 'logout']);

    // Dengan pin.changed
    Route::middleware(PinChangedMiddleware::class)->group(function () {
        Route::put('/me', [AuthController::class, 'updateMe']);

        // Business (semua user)
        Route::get('/business', [BusinessController::class, 'show']);

        // Business update (owner only)
        Route::put('/business', [BusinessController::class, 'update'])
            ->middleware(OwnerMiddleware::class);

        // Cashiers (owner only)
        Route::middleware(OwnerMiddleware::class)->group(function () {
            Route::get('/cashiers', [CashierController::class, 'index']);
            Route::post('/cashiers', [CashierController::class, 'store']);
            Route::put('/cashiers/{id}', [CashierController::class, 'update']);
            Route::post('/cashiers/{id}/reset-pin', [CashierController::class, 'resetPin']);
            Route::get('/cashiers/{id}/pay-setting', [CashierController::class, 'getPaySetting']);
            Route::put('/cashiers/{id}/pay-setting', [CashierController::class, 'updatePaySetting']);
        });
    });
});
