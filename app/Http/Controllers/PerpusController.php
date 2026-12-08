<?php
namespace App\Http\Controllers;
use App\Support\BukuApi;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class PerpusController extends Controller
{
    private function admin(Request $r): void { abort_unless($r->user()->isAdmin(), 403); }

    public function beranda(Request $r)
    {
        $admin = $r->user()->isAdmin();
        $q = DB::table('v_riwayat_transaksi')->orderByDesc('id_peminjaman');
        if (! $admin) $q->where('id_anggota', $r->user()->anggota->id_anggota);
        $aktif = (clone $q)->where(fn ($w) => $w->where('status_aktual', '<>', 'dikembalikan')->orWhere('status_denda', 'belum_lunas'))->get();
        return view('beranda', ['admin' => $admin, 'aktif' => $aktif,
            'anggota' => $admin ? DB::table('anggota')->join('pengguna', 'pengguna.id_pengguna', '=', 'anggota.id_pengguna')->where('status_keanggotaan', 'aktif')->orderBy('nama')->get(['id_anggota', 'nama', 'no_anggota']) : [],
            'buku' => $admin ? DB::table('buku')->where('stok_tersedia', '>', 0)->orderBy('judul')->get(['id_buku', 'judul']) : []]);
    }
    public function katalog(Request $r)
    {
        $cari = trim((string) $r->query('q'));
        $q = DB::table('v_katalog_buku')->orderBy('judul');
        if ($cari !== '') $q->where(fn ($w) => $w->where('judul', 'like', "%$cari%")->orWhere('penulis', 'like', "%$cari%")->orWhere('nama_kategori', 'like', "%$cari%"));
        $isi = null;
        if ($r->user()->isAdmin() && $r->query('isbn')) $isi = BukuApi::cariIsbn($r->query('isbn'));
        return view('katalog', ['daftar' => $q->paginate(12)->withQueryString(), 'cari' => $cari, 'isi' => $isi,
            'kategori' => DB::table('kategori')->orderBy('nama_kategori')->get()]);
    }
    public function simpanBuku(Request $r)
    {
        $this->admin($r);
        $d = $r->validate(['isbn' => 'nullable|max:20', 'judul' => 'required|max:200', 'penulis' => 'required|max:100',
            'penerbit' => 'nullable|max:100', 'tahun_terbit' => 'nullable|integer|between:1901,2155', 'id_kategori' => 'required|exists:kategori,id_kategori',
            'jumlah_stok' => 'required|integer|between:1,999', 'harga_buku' => 'nullable|numeric|min:0', 'lokasi_rak' => 'nullable|max:20']);
        // URL sampul diambil ulang di server, tidak pernah dari form
        $api = empty($d['isbn']) ? null : BukuApi::cariIsbn($d['isbn']);
        if ($api) $d += ['sumber_data' => $api['sumber_data'], 'id_sumber' => $api['id_sumber'], 'sinopsis' => $api['sinopsis'], 'cover' => BukuApi::simpanCover($api['cover_url'])];
        DB::table('buku')->insert($d);
        return redirect()->route('katalog')->with('status', 'Buku ditambahkan.');
    }
    public function pinjam(Request $r)
    {
        $this->admin($r);
        $d = $r->validate(['id_anggota' => 'required|integer', 'id_buku' => 'required|integer']);
        DB::table('peminjaman')->insert($d + ['id_admin' => $r->user()->id_pengguna]);
        return back()->with('status', 'Peminjaman dicatat.');
    }
    public function kembali(Request $r, int $id)
    {
        $this->admin($r);
        $d = $r->validate(['kondisi_buku' => 'required|in:baik,rusak,hilang']);
        DB::table('pengembalian')->insert($d + ['id_peminjaman' => $id, 'id_admin' => $r->user()->id_pengguna]);
        return back()->with('status', 'Pengembalian dicatat.');
    }
    public function lunas(Request $r, int $id)
    {
        $this->admin($r);
        DB::statement('CALL sp_lunasi_denda(?,?)', [$id, $r->user()->id_pengguna]);
        return back()->with('status', 'Denda dilunasi.');
    }
}
