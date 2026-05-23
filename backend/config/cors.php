<?php

$isProduction = env('APP_ENV', 'production') === 'production';

$developmentOrigins = implode(',', [
    'http://localhost:3000',
    'http://localhost:5173',
    'http://127.0.0.1:3000',
    'http://127.0.0.1:5173',
    'http://127.0.0.1:8080',
]);

$allowedOrigins = array_values(array_filter(array_map(
    'trim',
    explode(',', env('CORS_ALLOWED_ORIGINS', $isProduction ? '' : $developmentOrigins)),
)));

if ($isProduction) {
    $allowedOrigins = array_values(array_filter(
        $allowedOrigins,
        fn (string $origin): bool => $origin !== '*',
    ));
}

return [
    'paths' => ['api/*', 'sanctum/csrf-cookie'],
    'allowed_methods' => ['*'],
    'allowed_origins' => $allowedOrigins,
    'allowed_origins_patterns' => [],
    'allowed_headers' => ['*'],
    'exposed_headers' => [],
    'max_age' => 0,
    'supports_credentials' => false,
];
