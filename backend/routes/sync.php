<?php

use App\Http\Controllers\Api\SyncController;
use App\Support\Permissions\PermissionKey;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'active_user', 'permission:'.PermissionKey::SYNC_MANAGE])
    ->prefix('sync')
    ->name('sync.')
    ->group(function (): void {
        Route::post('/push', [SyncController::class, 'push'])->name('push');
        Route::get('/pull', [SyncController::class, 'pull'])->name('pull');
        Route::post('/acknowledgements', [SyncController::class, 'acknowledgements'])->name('acknowledgements');
        Route::get('/checkpoint', [SyncController::class, 'checkpoint'])->name('checkpoint');
        Route::post('/resolve-conflict', [SyncController::class, 'resolveConflict'])->name('resolve-conflict');
        Route::get('/status', [SyncController::class, 'status'])->name('status');
    });
