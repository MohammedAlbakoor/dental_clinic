<?php

use Illuminate\Support\Facades\Route;
use Illuminate\Http\Request;

Route::get('/', function () {
    return view('welcome');
});

Route::get('/reset-password/{token}', function (string $token, Request $request) {
    return response()->json([
        'message' => 'Open the Dental Clinic app reset password screen with this token and email, then submit to POST /api/auth/reset-password.',
        'token' => $token,
        'email' => $request->query('email'),
    ]);
})->name('password.reset');
