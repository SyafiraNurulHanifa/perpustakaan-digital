<?php
namespace App\Http\Controllers;
use App\Models\Pengguna;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\{DB, Hash};
use Illuminate\Support\Str;

class AdminController extends Controller
{
    public function anggota() {
        return view('anggota', ['daftar' => DB::table('anggota as a')->join('pengguna as p', 'p.id_pengguna', '=', 'a.id_pengguna')->orderBy('p.nama')->get()]);
    }
    public function daftar(Request $r) {
        $d = $r->validate(['username' => 'required|alpha_dash|min:3|max:50|unique:pengguna', 'nama' => 'required|max:100', 'email' => 'required|email|max:100|unique:pengguna', 'setuju' => 'accepted']);
        $sandi = Str::password(10, symbols: false);
        DB::statement('CALL sp_registrasi_anggota(?,?,?,?,1,?,@id)', [$d['username'], Hash::make($sandi), $d['nama'], $d['email'], $r->user()->id_pengguna]);
        Pengguna::where('email', strtolower($d['email']))->first()->sendEmailVerificationNotification();
        return back()->with('status', "Anggota terdaftar. Password sementara: $sandi");
    }
    public function status(Request $r, int $id) {
        $d = $r->validate(['status_keanggotaan' => 'required|in:aktif,nonaktif,diblokir']);
        DB::table('anggota')->where('id_anggota', $id)->update($d);
        return back()->with('status', 'Status diperbarui.');
    }
    public function reset(Request $r, int $id) {
        $uid = DB::table('anggota')->where('id_anggota', $id)->value('id_pengguna');
        abort_unless($uid, 404);
        $sandi = Str::password(10, symbols: false);
        DB::statement('CALL sp_reset_password(?,?,?)', [$uid, Hash::make($sandi), $r->user()->id_pengguna]);
        return back()->with('status', "Password sementara: $sandi");
    }
    public function buku(Request $r, int $id) {
        $d = $r->validate(['judul' => 'required|max:200', 'penulis' => 'required|max:100', 'penerbit' => 'nullable|max:100', 'id_kategori' => 'required|exists:kategori,id_kategori',
            'jumlah_stok' => 'required|integer|between:0,999', 'lokasi_rak' => 'nullable|max:20', 'harga_buku' => 'nullable|numeric|min:0', 'sinopsis' => 'nullable|max:5000']);
        DB::table('buku')->where('id_buku', $id)->update($d);
        return back()->with('status', 'Buku diperbarui.');
    }
    public function hapusBuku(int $id) {
        DB::table('buku')->where('id_buku', $id)->delete();
        return redirect()->route('katalog')->with('status', 'Buku dihapus.');
    }
    public function rusak(Request $r, int $id) {
        $d = $r->validate(['jumlah' => 'required|integer|min:1', 'aksi' => 'required|in:perbaikan,hapus']);
        $sp = $d['aksi'] === 'hapus' ? 'sp_hapus_eksemplar_rusak' : 'sp_selesai_perbaikan';
        DB::statement("CALL $sp(?,?,?)", [$id, $d['jumlah'], $r->user()->id_pengguna]);
        return back()->with('status', 'Stok diperbarui.');
    }
    public function kelola() {
        return view('kelola', ['kategori' => DB::table('kategori')->orderBy('nama_kategori')->get(), 'atur' => DB::table('pengaturan')->get()]);
    }
    public function kategori(Request $r, ?int $id = null) {
        $q = DB::table('kategori');
        if ($r->has('hapus')) { $q->where('id_kategori', $id)->delete(); }
        else {
            $d = $r->validate(['nama_kategori' => 'required|max:50']);
            $id ? $q->where('id_kategori', $id)->update($d) : $q->insert($d);
        }
        return back()->with('status', 'Kategori disimpan.');
    }
    public function pengaturan(Request $r) {
        $d = $r->validate(['atur' => 'required|array', 'atur.*' => 'required|numeric|min:0']);
        foreach ($d['atur'] as $k => $v) DB::table('pengaturan')->where('kunci', $k)->update(['nilai' => $v]);
        return back()->with('status', 'Aturan disimpan.');
    }
    public function laporan(Request $r) {
        $r->validate(['awal' => 'nullable|date', 'akhir' => 'nullable|date']);
        $awal = $r->query('awal') ?: now()->startOfMonth()->toDateString();
        $akhir = $r->query('akhir') ?: now()->toDateString();
        $data = DB::table('v_riwayat_transaksi')->whereBetween('tanggal_pinjam', [$awal, $akhir])->orderBy('tanggal_pinjam')->get();
        if ($r->has('csv')) return response()->streamDownload(function () use ($data) {
            $f = fopen('php://output', 'w');
            fputcsv($f, ['Tanggal', 'Anggota', 'Buku', 'Status', 'Denda']);
            // cegah formula spreadsheet dari isian pengguna
            $aman = fn ($s) => preg_match('/^[=+\-@]/', $s) ? "'$s" : $s;
            foreach ($data as $t) fputcsv($f, [$t->tanggal_pinjam, $aman($t->nama_anggota), $aman($t->judul), $t->status_aktual, $t->total_denda]);
        }, "laporan_{$awal}_{$akhir}.csv");
        return view('laporan', compact('data', 'awal', 'akhir'));
    }
    public function log() {
        return view('log', ['daftar' => DB::table('log_admin as l')->join('pengguna as p', 'p.id_pengguna', '=', 'l.id_admin')->orderByDesc('id_log')->limit(200)->get(['l.*', 'p.nama'])]);
    }
}
