<?php
namespace App\Http\Controllers;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\{DB, Mail, URL};

class AnggotaController extends Controller
{
    public function buku(Request $r, int $id) {
        $b = DB::select('CALL sp_lihat_buku(?,?)', [$id, $r->user()->anggota?->id_anggota])[0] ?? abort(404);
        return view('buku', ['b' => $b, 'harga' => DB::table('buku')->where('id_buku', $id)->value('harga_buku'), 'kategori' => DB::table('kategori')->get()]);
    }
    public function profil(Request $r) {
        $a = $r->user()->anggota;
        return view('profil', ['a' => $a, 'kategori' => DB::table('kategori')->get(),
            'pilih' => $a ? DB::table('preferensi_anggota')->where('id_anggota', $a->id_anggota)->pluck('id_kategori')->all() : []]);
    }
    public function simpan(Request $r) {
        $d = $r->validate(['nama' => 'required|max:100', 'no_telepon' => 'nullable|max:15', 'alamat' => 'nullable|max:500', 'minat' => 'array', 'minat.*' => 'exists:kategori,id_kategori']);
        $r->user()->update(['nama' => $d['nama']]);
        if ($a = $r->user()->anggota) {
            $a->update(['no_telepon' => $d['no_telepon'] ?? null, 'alamat' => $d['alamat'] ?? null]);
            DB::table('preferensi_anggota')->where('id_anggota', $a->id_anggota)->delete();
            foreach ($d['minat'] ?? [] as $k) DB::table('preferensi_anggota')->insert(['id_anggota' => $a->id_anggota, 'id_kategori' => $k]);
        }
        return back()->with('status', 'Profil disimpan.');
    }
    public function password(Request $r) {
        $d = $r->validate(['lama' => 'required|current_password', 'password' => 'required|min:8|confirmed']);
        $r->user()->forceFill(['password' => $d['password']])->save();
        return back()->with('status', 'Password diganti.');
    }
    public function email(Request $r) {
        $d = $r->validate(['email_baru' => 'required|email|max:100|unique:pengguna,email', 'sandi' => 'required|current_password']);
        $u = $r->user();
        DB::statement('CALL sp_minta_ganti_email(?,?)', [$u->id_pengguna, $d['email_baru']]);
        $link = URL::temporarySignedRoute('email.ganti', now()->addDay(), ['id' => $u->id_pengguna, 'h' => sha1(strtolower($d['email_baru']))]);
        Mail::raw("Konfirmasi email baru: $link", fn ($m) => $m->to($d['email_baru'])->subject('Konfirmasi email'));
        Mail::raw('Ada permintaan ganti email pada akun Anda.', fn ($m) => $m->to($u->email)->subject('Permintaan ganti email'));
        return back()->with('status', 'Cek email baru untuk konfirmasi.');
    }
    public function konfirmasi(Request $r, int $id) {
        abort_unless($r->user()->id_pengguna === $id && hash_equals(sha1((string) $r->user()->email_baru), (string) $r->query('h')), 403);
        DB::statement('CALL sp_konfirmasi_email_baru(?)', [$id]);
        return redirect()->route('profil')->with('status', 'Email diganti.');
    }
    public function notifikasi(Request $r) {
        return view('notifikasi', ['daftar' => DB::table('notifikasi')->where('id_pengguna', $r->user()->id_pengguna)->orderByDesc('id_notifikasi')->limit(50)->get()]);
    }
    public function baca(Request $r) {
        DB::table('notifikasi')->where('id_pengguna', $r->user()->id_pengguna)->update(['sudah_dibaca' => 1]);
        return back();
    }
}
