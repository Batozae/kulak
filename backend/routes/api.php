<?php

use App\Http\Controllers\Api\ApprovalController;
use App\Http\Controllers\Api\AttendanceController;
use App\Http\Controllers\Api\AuditLogController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BusinessController;
use App\Http\Controllers\Api\CashierController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\CustomerController;
use App\Http\Controllers\Api\MediaController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\PredictionController;
use App\Http\Controllers\Api\ProductController;
use App\Http\Controllers\Api\PromoController;
use App\Http\Controllers\Api\PurchaseInvoiceController;
use App\Http\Controllers\Api\ReportController;
use App\Http\Controllers\Api\ReturnRequestController;
use App\Http\Controllers\Api\SaleController;
use App\Http\Controllers\Api\ShiftController;
use App\Http\Controllers\Api\StockController;
use App\Http\Controllers\Api\SupplierController;
use App\Http\Middleware\CashierMiddleware;
use App\Http\Middleware\OwnerMiddleware;
use App\Http\Middleware\PinChangedMiddleware;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Route;

// ─── Publik ───────────────────────────────────────────────────────────────────
Route::post('/register', [AuthController::class, 'register'])
    ->middleware(ThrottleRequests::class.':5,1');
Route::post('/register/verify', [AuthController::class, 'verifyOtp'])
    ->middleware(ThrottleRequests::class.':3,1');
Route::post('/register/resend', [AuthController::class, 'resendOtp'])
    ->middleware(ThrottleRequests::class.':3,1');

Route::post('/login', [AuthController::class, 'login'])
    ->middleware(ThrottleRequests::class.':5,1');
Route::post('/login/cashier', [AuthController::class, 'loginCashier'])
    ->middleware(ThrottleRequests::class.':5,1');

// Media publik (tanpa auth, di dalam /api agar kena CORS)
Route::get('/media/products/{business_id}/{filename}', [MediaController::class, 'showProductImage']);

// ─── Auth ─────────────────────────────────────────────────────────────────────
Route::middleware('auth:sanctum')->group(function () {
    // Tanpa pin.changed
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/me/pin', [AuthController::class, 'updatePin'])
        ->middleware(ThrottleRequests::class.':5,1');
    Route::post('/me/pin/verify', [AuthController::class, 'verifyPin'])
        ->middleware(ThrottleRequests::class.':5,1');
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

        // ─── Katalog ───────────────────────────────────────────────────────────
        // Categories
        Route::get('/categories', [CategoryController::class, 'index']);
        Route::post('/categories', [CategoryController::class, 'store'])->middleware(OwnerMiddleware::class);
        Route::put('/categories/{id}', [CategoryController::class, 'update'])->middleware(OwnerMiddleware::class);
        Route::delete('/categories/{id}', [CategoryController::class, 'destroy'])->middleware(OwnerMiddleware::class);

        // Suppliers
        Route::get('/suppliers', [SupplierController::class, 'index']);
        Route::post('/suppliers', [SupplierController::class, 'store'])->middleware(OwnerMiddleware::class);
        Route::put('/suppliers/{id}', [SupplierController::class, 'update'])->middleware(OwnerMiddleware::class);
        Route::delete('/suppliers/{id}', [SupplierController::class, 'destroy'])->middleware(OwnerMiddleware::class);

        // Customers
        Route::get('/customers', [CustomerController::class, 'index']);
        Route::post('/customers', [CustomerController::class, 'store']);
        Route::put('/customers/{id}', [CustomerController::class, 'update'])->middleware(OwnerMiddleware::class);

        // Promos
        Route::get('/promos', [PromoController::class, 'index']);
        Route::post('/promos', [PromoController::class, 'store'])->middleware(OwnerMiddleware::class);
        Route::put('/promos/{id}', [PromoController::class, 'update'])->middleware(OwnerMiddleware::class);
        Route::delete('/promos/{id}', [PromoController::class, 'destroy'])->middleware(OwnerMiddleware::class);

        // Products
        Route::get('/products', [ProductController::class, 'index']);
        Route::post('/products', [ProductController::class, 'store'])->middleware(OwnerMiddleware::class);
        Route::put('/products/{id}', [ProductController::class, 'update'])->middleware(OwnerMiddleware::class);
        Route::delete('/products/{id}', [ProductController::class, 'destroy'])->middleware(OwnerMiddleware::class);

        // Product Images (owner only)
        Route::post('/products/{id}/image', [ProductController::class, 'uploadImage'])->middleware(OwnerMiddleware::class);
        Route::delete('/products/{id}/image', [ProductController::class, 'deleteImage'])->middleware(OwnerMiddleware::class);

        // ─── Shift & Kas ────────────────────────────────────────────────────────
        // Kasir saja (owner -> 403)
        Route::middleware(CashierMiddleware::class)->group(function () {
            Route::post('/attendance/clock-in', [AttendanceController::class, 'clockIn']);
            Route::post('/attendance/clock-out', [AttendanceController::class, 'clockOut']);
            Route::post('/shifts/open', [ShiftController::class, 'open']);
            Route::get('/shifts/current', [ShiftController::class, 'current']);
            Route::post('/shifts/current/close', [ShiftController::class, 'closeCurrent']);
            Route::post('/cash-movements', [ShiftController::class, 'storeMovement']);
        });

        // Owner saja
        Route::post('/shifts/{id}/force-close', [ShiftController::class, 'forceClose'])
            ->middleware(OwnerMiddleware::class);

        // Owner + Kasir
        Route::get('/attendance', [AttendanceController::class, 'index']);
        Route::get('/shifts', [ShiftController::class, 'index']);
        Route::get('/shifts/{id}', [ShiftController::class, 'show']);
        Route::get('/shifts/{id}/cash', [ShiftController::class, 'cashMovements']);

        // ─── Transaksi (Bagian A) ───────────────────────────────────────────────
        // Kasir saja (owner -> 403)
        Route::middleware(CashierMiddleware::class)->group(function () {
            Route::post('/sales', [SaleController::class, 'store']);
            Route::post('/sales/{id}/pay', [SaleController::class, 'pay']);
            Route::post('/sales/{id}/cancel', [SaleController::class, 'cancel']);
            Route::post('/sales/{sale}/return-requests', [ReturnRequestController::class, 'store']);
        });

        Route::middleware(OwnerMiddleware::class)->group(function () {
            Route::get('/approvals', [ApprovalController::class, 'index']);
            Route::post('/approvals/{approval}/approve', [ApprovalController::class, 'approve']);
            Route::post('/approvals/{approval}/reject', [ApprovalController::class, 'reject']);
        });

        // Owner + Kasir
        Route::get('/sales', [SaleController::class, 'index']);
        Route::get('/sales/{id}', [SaleController::class, 'show']);
        Route::get('/sales/{id}/receipt', [SaleController::class, 'receipt']);

        // Notifikasi (semua peran)
        Route::get('/notifications', [NotificationController::class, 'index']);
        Route::get('/notifications/unread-count', [NotificationController::class, 'unreadCount']);
        Route::post('/notifications/read-all', [NotificationController::class, 'readAll']);
        Route::post('/notifications/{id}/read', [NotificationController::class, 'markAsRead']);

        // Stok & Faktur Pembelian (owner only)
        Route::middleware(OwnerMiddleware::class)->group(function () {
            Route::get('/stock/movements', [StockController::class, 'movements']);
            Route::post('/stock/adjustments', [StockController::class, 'adjust']);
            Route::get('/stock/opnames', [StockController::class, 'opnames']);
            Route::post('/stock/opnames', [StockController::class, 'storeOpname']);
            Route::get('/stock/opnames/{id}', [StockController::class, 'showOpname']);
            Route::get('/inventory/summary', [StockController::class, 'summary']);

            Route::get('/purchase-invoices', [PurchaseInvoiceController::class, 'index']);
            Route::post('/purchase-invoices', [PurchaseInvoiceController::class, 'store']);
            Route::get('/purchase-invoices/{id}', [PurchaseInvoiceController::class, 'show']);
            Route::put('/purchase-invoices/{id}', [PurchaseInvoiceController::class, 'update']);
            Route::delete('/purchase-invoices/{id}', [PurchaseInvoiceController::class, 'destroy']);
            Route::post('/purchase-invoices/{id}/receive', [PurchaseInvoiceController::class, 'receive']);
            Route::post('/purchase-invoices/from-suggestions', [PurchaseInvoiceController::class, 'fromSuggestions']);
        });

        Route::middleware(OwnerMiddleware::class)->group(function () {
            Route::get('/predictions', [PredictionController::class, 'index']);
            Route::get('/predictions/vs-actual', [PredictionController::class, 'vsActual']);
            Route::get('/predictions/accuracy', [PredictionController::class, 'accuracy']);
            Route::get('/predictions/{product}', [PredictionController::class, 'show'])->whereNumber('product');
            Route::post('/predictions/recompute', [PredictionController::class, 'recompute']);
            Route::get('/abc', [PredictionController::class, 'abc']);

            // Laporan (Owner only)
            Route::get('/reports/summary', [ReportController::class, 'summary']);
            Route::get('/reports/summary/export', [ReportController::class, 'exportSummary']);
            Route::get('/reports/comparison', [ReportController::class, 'comparison']);
            Route::get('/reports/trend', [ReportController::class, 'trend']);
            Route::get('/reports/by-category', [ReportController::class, 'byCategory']);
            Route::get('/reports/products-sold', [ReportController::class, 'productsSold']);
            Route::get('/reports/products-sold/export', [ReportController::class, 'exportProductsSold']);
            Route::get('/reports/discounts', [ReportController::class, 'discounts']);
            Route::get('/reports/voids', [ReportController::class, 'voids']);
            Route::get('/reports/cash', [ReportController::class, 'cash']);
            Route::get('/reports/customers', [ReportController::class, 'customers']);
            Route::get('/reports/attendance', [ReportController::class, 'attendance']);
            Route::get('/reports/commissions', [ReportController::class, 'commissions']);

            // Audit Logs (Owner only)
            Route::get('/audit-logs', [AuditLogController::class, 'index']);
        });
    });
});
