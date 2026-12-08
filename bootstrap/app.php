<?php
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\{Exceptions, Middleware};
use Illuminate\Database\QueryException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(web: __DIR__.'/../routes/web.php', commands: __DIR__.'/../routes/console.php', health: '/up')
    ->withMiddleware(fn (Middleware $m) => $m->web(append: [App\Http\Middleware\KonteksDatabase::class]))
    ->withExceptions(function (Exceptions $x) {
        $x->render(function (QueryException $e) {
            $k = $e->errorInfo[0] ?? null;
            if ($k === '45000') return back()->withInput()->withErrors(['db' => $e->errorInfo[2]]);
            if ($k === '23000') return back()->withInput()->withErrors(['db' => 'Ditolak: data sudah terdaftar, masih dipakai data lain, atau tidak valid.']);
        });
    })->create();
