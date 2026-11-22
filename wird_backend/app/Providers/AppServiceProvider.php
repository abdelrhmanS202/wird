<?php

namespace App\Providers;

use App\Repositories\Contracts\KhatmahRepositoryInterface;
use App\Repositories\Eloquent\KhatmahRepository;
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
        //
    }
}
