<?php

namespace App\Providers;

use App\Repositories\Contracts\KhatmahRepositoryInterface;
use App\Repositories\Eloquent\KhatmahRepository;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Middleware\TrustProxies;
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
        $this->app->bind(
            KhatmahRepositoryInterface::class,
            KhatmahRepository::class
        );
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        $trustedProxies = config('app.trusted_proxies');
        if ($trustedProxies !== null && trim((string) $trustedProxies) !== '') {
            $trimmed = trim((string) $trustedProxies);
            $proxies = $trimmed === '*'
                ? '*'
                : array_values(array_filter(array_map('trim', explode(',', $trimmed))));
            if (!empty($proxies)) {
                TrustProxies::at($proxies);
            }
        }

        // Composite rate limiters (email + IP) to prevent distributed credential stuffing
        RateLimiter::for('auth-login', function (Request $request) {
            $email = strtolower(trim((string) $request->input('email', '')));
            return [
                Limit::perMinute(10)->by($request->ip()),
                Limit::perMinute(6)->by(($email !== '' ? $email : 'anon') . '|' . $request->ip()),
            ];
        });

        RateLimiter::for('delete-account-web', function (Request $request) {
            $email = strtolower(trim((string) $request->input('email', '')));
            return [
                Limit::perMinute(5)->by($request->ip()),
                Limit::perMinute(3)->by(($email !== '' ? $email : 'anon') . '|' . $request->ip()),
            ];
        });
    }
}
