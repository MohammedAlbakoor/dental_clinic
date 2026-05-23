<?php

namespace App\Providers;

use App\Services\Backups\BackupStorage;
use App\Services\Backups\LaravelBackupStorage;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        $this->app->bind(BackupStorage::class, LaravelBackupStorage::class);
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        RateLimiter::for('auth.login', function (Request $request): Limit {
            $identifier = strtolower((string) $request->input('identifier', ''));

            return Limit::perMinute(5)->by($identifier.'|'.$request->ip());
        });

        RateLimiter::for('auth.password', function (Request $request): Limit {
            $email = strtolower((string) $request->input('email', ''));

            return Limit::perMinute(3)->by($email.'|'.$request->ip());
        });

        RateLimiter::for('portal', function (Request $request): array {
            $token = (string) ($request->route('token') ?? 'status');

            return [
                Limit::perMinute(60)->by('portal|'.$request->ip()),
                Limit::perMinute(20)->by('portal-token|'.$token.'|'.$request->ip()),
            ];
        });

        ResetPassword::createUrlUsing(function (object $user, string $token): string {
            $baseUrl = rtrim(
                (string) (config('app.frontend_reset_password_url') ?: config('app.url')),
                '/',
            );

            return $baseUrl.'/reset-password/'.urlencode($token).'?email='.urlencode((string) $user->email);
        });
    }
}
