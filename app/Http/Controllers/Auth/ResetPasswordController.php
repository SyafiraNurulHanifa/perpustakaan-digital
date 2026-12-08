<?php

namespace App\Http\Controllers\Auth;

use App\Http\Controllers\Controller;
use App\Models\Pengguna;
use Illuminate\Auth\Events\PasswordReset;
use Illuminate\Auth\Events\Verified;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Str;
use Illuminate\Validation\Rules\Password as AturanPassword;

/**
 * KF-15: menyimpan password baru dari link reset di email.
 * Link reset hanya sampai ke pemilik email, sehingga reset yang berhasil
 * sekaligus menandai email terverifikasi.
 * Reset oleh admin (sp_reset_password) TIDAK lewat sini dan tidak memverifikasi email.
 */
class ResetPasswordController extends Controller
{
    public function store(Request $request): RedirectResponse
    {
        $request->validate([
            'token'    => ['required'],
            'email'    => ['required', 'email'],
            'password' => ['required', 'confirmed', AturanPassword::defaults()],
        ]);

        $status = Password::reset(
            $request->only('email', 'password', 'password_confirmation', 'token'),
            function (Pengguna $pengguna, string $password) {
                $baruTerverifikasi = ! $pengguna->hasVerifiedEmail();

                $pengguna->forceFill([
                    'password'       => $password, // di-hash oleh cast "hashed"
                    'remember_token' => Str::random(60),
                ]);
                if ($baruTerverifikasi) {
                    $pengguna->email_verified_at = now();
                }
                $pengguna->save();

                event(new PasswordReset($pengguna));
                if ($baruTerverifikasi) {
                    event(new Verified($pengguna));
                }
            }
        );

        return $status === Password::PASSWORD_RESET
            ? redirect()->route('login')->with('status', 'Password berhasil diganti. Silakan login.')
            : back()->withInput($request->only('email'))
                    ->withErrors(['email' => 'Link reset tidak valid atau sudah kedaluwarsa.']);
    }
}
