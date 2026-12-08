<?php
use App\Http\Controllers\{AdminController as A, AnggotaController as M};
use Illuminate\Support\Facades\Route;

Route::middleware(['auth', 'auth.session', 'verified'])->group(function () {
    Route::get('/buku/{id}', [M::class, 'buku'])->name('buku');
    Route::get('/profil', [M::class, 'profil'])->name('profil');
    Route::post('/profil', [M::class, 'simpan'])->name('profil.simpan');
    Route::post('/profil/password', [M::class, 'password'])->name('profil.password');
    Route::post('/profil/email', [M::class, 'email'])->middleware('throttle:3,1')->name('profil.email');
    Route::get('/email-baru/{id}', [M::class, 'konfirmasi'])->middleware('signed')->name('email.ganti');
    Route::get('/notifikasi', [M::class, 'notifikasi'])->name('notifikasi');
    Route::post('/notifikasi', [M::class, 'baca'])->name('notifikasi.baca');
    Route::middleware('can:admin')->group(function () {
        Route::get('/anggota', [A::class, 'anggota'])->name('anggota');
        Route::post('/anggota', [A::class, 'daftar'])->name('anggota.daftar');
        Route::post('/anggota/{id}/status', [A::class, 'status'])->name('anggota.status');
        Route::post('/anggota/{id}/reset', [A::class, 'reset'])->name('anggota.reset');
        Route::post('/buku/{id}', [A::class, 'buku'])->name('buku.ubah');
        Route::post('/buku/{id}/hapus', [A::class, 'hapusBuku'])->name('buku.hapus');
        Route::post('/buku/{id}/rusak', [A::class, 'rusak'])->name('buku.rusak');
        Route::get('/kelola', [A::class, 'kelola'])->name('kelola');
        Route::post('/kategori/{id?}', [A::class, 'kategori'])->name('kategori');
        Route::post('/pengaturan', [A::class, 'pengaturan'])->name('pengaturan');
        Route::get('/laporan', [A::class, 'laporan'])->name('laporan');
        Route::get('/log', [A::class, 'log'])->name('log');
    });
});
