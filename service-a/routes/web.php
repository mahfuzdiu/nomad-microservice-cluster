<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return response()->json([
        'message' => env('APP_NAME')
    ]);
});

Route::get('/health', function () {
    return response()->json([
        'message' => env('APP_NAME') . ' health check'
    ]);
});
