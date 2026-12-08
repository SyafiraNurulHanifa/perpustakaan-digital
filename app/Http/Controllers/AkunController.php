<?php
namespace App\Http\Controllers;
use App\Models\Pengguna;
use Illuminate\Foundation\Auth\EmailVerificationRequest;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\{Auth, DB, Hash, Password};

class AkunController extends Controller
{
    public function masuk(Request $r)
    {
        $d = $r->validate(['username' => 'required', 'password' => 'required']);
        $kolom = str_contains($d['username'], '@') ? 'email' : 'username';
        if (! Auth::attempt([$kolom => strtolower($d['username']), 'password' => $d['password'], 'status' => 'aktif'])) {
            return back()->withInput()->withErrors(['username' => 'Username atau password salah.']);
        }
        $r->session()->regenerate();
        return redirect()->intended(route('dashboard'));
    }
    public function daftar(Request $r)
    {
        $d = $r->validate(['username' => 'required|min:3|max:50|alpha_dash|unique:pengguna', 'nama' => 'required|max:100',
            'email' => 'required|email|max:100|unique:pengguna', 'password' => 'required|min:8|confirmed', 'setuju' => 'accepted']);
        DB::statement('CALL sp_registrasi_anggota(?,?,?,?,1,NULL,@id)', [$d['username'], Hash::make($d['password']), $d['nama'], $d['email']]);
        $u = Pengguna::where('email', strtolower($d['email']))->firstOrFail();
        Auth::login($u);
        $r->session()->regenerate();
        $u->sendEmailVerificationNotification();
        return redirect()->route('verification.notice');
    }
    public function lupa(Request $r)
    {
        Password::sendResetLink($r->validate(['email' => 'required|email']));
        return back()->with('status', 'Jika email terdaftar, link telah dikirim.');
    }
    public function verifikasi(EmailVerificationRequest $r) { $r->fulfill(); return redirect()->route('dashboard'); }
    public function kirimUlang(Request $r) { $r->user()->sendEmailVerificationNotification(); return back()->with('status', 'Link verifikasi dikirim.'); }
    public function ganti(Request $r)
    {
        $d = $r->validate(['password' => 'required|min:8|confirmed']);
        $r->user()->forceFill(['password' => $d['password']])->save();
        return redirect()->route('dashboard')->with('status', 'Password diganti.');
    }
    public function keluar(Request $r)
    {
        Auth::logout(); $r->session()->invalidate(); $r->session()->regenerateToken();
        return redirect()->route('login');
    }
}
