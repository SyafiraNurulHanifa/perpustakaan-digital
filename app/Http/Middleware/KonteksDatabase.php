<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;

/**
 * Menyiapkan "konteks" database di SETIAP permintaan web.
 *
 * 1. @id_admin  = id admin yang login (NULL untuk anggota/tamu). Trigger memakainya
 *    untuk menolak perubahan tanpa admin dan mengisi log_admin (KF-17).
 * 2. @mode_migrasi dikosongkan, agar mode migrasi tidak pernah aktif dari web.
 * 3. Akun nonaktif langsung dikeluarkan.
 * 4. Akun yang wajib ganti password diarahkan ke halaman ganti password.
 *
 * Daftarkan di bootstrap/app.php -> withMiddleware: $middleware->web(append: [KonteksDatabase::class]);
 */
class KonteksDatabase
{
    /** Route yang tetap boleh dibuka saat wajib ganti password. */
    private array $routeBebas = ['password.wajib', 'password.wajib.simpan', 'logout', 'verification.notice', 'verification.verify', 'verification.send'];

    public function handle(Request $request, Closure $next): Response
    {
        $pengguna = $request->user();

        if ($pengguna && ! $pengguna->isAktif()) {
            Auth::logout();
            $request->session()->invalidate();
            $request->session()->regenerateToken();

            return redirect()->route('login')->withErrors(['username' => 'Akun Anda dinonaktifkan. Hubungi petugas.']);
        }

        DB::statement('SET @id_admin = ?', [
            ($pengguna && $pengguna->isAdmin()) ? $pengguna->id_pengguna : null,
        ]);
        DB::statement('SET @mode_migrasi = NULL');

        if ($pengguna && $pengguna->wajib_ganti_password
            && ! in_array($request->route()?->getName(), $this->routeBebas, true)) {
            return redirect()->route('password.wajib');
        }

        return $next($request);
    }
}
