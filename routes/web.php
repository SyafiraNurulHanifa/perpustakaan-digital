<?php
use App\Http\Controllers\{AkunController as A, PerpusController as P};
use App\Http\Controllers\Auth\ResetPasswordController;
use Illuminate\Support\Facades\Route;

Route::middleware('guest')->group(function () {
    Route::view('/', 'auth', ['mode' => 'login'])->name('login');
    Route::view('/daftar', 'auth', ['mode' => 'daftar'])->name('daftar');
    Route::view('/lupa', 'auth', ['mode' => 'lupa'])->name('password.request');
    Route::get('/reset/{token}', fn ($token) => view('auth', ['mode' => 'reset', 'token' => $token]))->name('password.reset');
    Route::middleware('throttle:5,1')->group(function () {
        Route::post('/masuk', [A::class, 'masuk'])->name('masuk');
        Route::post('/daftar', [A::class, 'daftar'])->name('daftar.simpan');
        Route::post('/lupa', [A::class, 'lupa'])->name('password.email');
        Route::post('/reset', [ResetPasswordController::class, 'store'])->name('password.update');
    });
});
Route::middleware(['auth', 'auth.session'])->group(function () {
    Route::post('/keluar', [A::class, 'keluar'])->name('logout');
    Route::view('/verifikasi', 'auth', ['mode' => 'verifikasi'])->name('verification.notice');
    Route::get('/verifikasi/{id}/{hash}', [A::class, 'verifikasi'])->middleware('signed')->name('verification.verify');
    Route::post('/verifikasi', [A::class, 'kirimUlang'])->middleware('throttle:3,1')->name('verification.send');
    Route::view('/ganti-password', 'auth', ['mode' => 'wajib'])->name('password.wajib');
    Route::post('/ganti-password', [A::class, 'ganti'])->name('password.wajib.simpan');
    Route::middleware('verified')->group(function () {
        Route::get('/beranda', [P::class, 'beranda'])->name('dashboard');
        Route::get('/katalog', [P::class, 'katalog'])->name('katalog');
        Route::post('/buku', [P::class, 'simpanBuku'])->name('buku.simpan');
        Route::post('/pinjam', [P::class, 'pinjam'])->name('pinjam');
        Route::post('/kembali/{id}', [P::class, 'kembali'])->name('kembali');
        Route::post('/lunas/{id}', [P::class, 'lunas'])->name('lunas');
    });
});
require __DIR__.'/fitur.php';
