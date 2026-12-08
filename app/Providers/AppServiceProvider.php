<?php

namespace App\Providers;

use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Pagination\Paginator;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        Paginator::useBootstrapFive();
        \App\Models\InventoryTransaction::observe(\App\Observers\InventoryTransactionObserver::class);

        // Brute-force protection for the mobile app login endpoints.
        RateLimiter::for('api-login', function (Request $request) {
            $identifier = strtolower(trim((string) ($request->input('email') ?? $request->input('phone') ?? '')));

            return [
                Limit::perMinute(5)->by('login:' . $identifier . '|' . $request->ip()),
                Limit::perMinute(20)->by('login-ip:' . $request->ip()),
            ];
        });
    }
}
