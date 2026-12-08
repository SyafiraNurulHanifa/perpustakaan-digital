<?php
namespace App\Providers;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        \Illuminate\Support\Facades\Gate::define('admin', fn ($u) => $u->isAdmin());
        date_default_timezone_set('Asia/Jakarta');
        config(['app.timezone' => 'Asia/Jakarta', 'database.connections.mysql.timezone' => '+07:00',
            'services.google_books.key' => env('GOOGLE_BOOKS_KEY'),
            'services.open_library.user_agent' => env('OPEN_LIBRARY_UA', 'Perpustakaan')]);
    }
}
