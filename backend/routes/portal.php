<?php

use App\Http\Controllers\Api\PatientPortalController;
use Illuminate\Support\Facades\Route;

Route::prefix('portal')->name('portal.')->middleware('throttle:portal')->group(function (): void {
    Route::get('/status', [PatientPortalController::class, 'serviceStatus'])->name('status');
    Route::get('/{token}', [PatientPortalController::class, 'show'])->name('show');
    Route::get('/{token}/status', [PatientPortalController::class, 'tokenStatus'])->name('token-status');
    Route::post('/{token}/appointments/request', [PatientPortalController::class, 'requestAppointment'])->name('appointments.request');
    Route::post('/{token}/appointments/{appointment}/confirm', [PatientPortalController::class, 'confirmAppointment'])->name('appointments.confirm');
    Route::post('/{token}/appointments/{appointment}/cancel', [PatientPortalController::class, 'cancelAppointment'])->name('appointments.cancel');
});
