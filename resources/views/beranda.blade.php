@extends('layout')
@section('isi')
<h1>Halo, {{ auth()->user()->nama }}</h1>
@cannot('admin')
@php($u = auth()->user())
<div class="grid">
<div class="panel stat"><b>{{ $aktif->where('status_aktual','!=','dikembalikan')->count() }}</b>buku dipinjam</div>
<div class="panel stat"><b>{{ $aktif->where('status_aktual','terlambat')->count() }}</b>terlambat</div>
<div class="panel stat"><b>Rp{{ number_format($aktif->where('status_denda','belum_lunas')->sum('total_denda'),0,',','.') }}</b>denda belum lunas</div>
<div class="panel stat"><b>{{ DB::table('notifikasi')->where('id_pengguna',$u->id_pengguna)->where('sudah_dibaca',0)->count() }}</b><a href="{{ route('notifikasi') }}">notifikasi baru</a></div></div>
<p>Nomor anggota: {{ $u->anggota->no_anggota }}</p>
<h2>Rekomendasi untuk Anda</h2><div class="grid">@foreach(DB::select('CALL sp_rekomendasi(?, 4)', [$u->anggota->id_anggota]) as $b)<a href="{{ route('buku',$b->id_buku) }}"><div class="cover c{{ $b->id_buku%4 }}">{{ $b->judul }}</div></a>@endforeach</div><br>
@endcannot
@if($admin)<section class="panel"><h2>Catat peminjaman</h2><form class="row" method="post" action="{{ route('pinjam') }}">@csrf
<select name="id_anggota" required><option value="">Pilih anggota</option>@foreach($anggota as $a)<option value="{{ $a->id_anggota }}">{{ $a->nama }} ({{ $a->no_anggota }})</option>@endforeach</select>
<select name="id_buku" required><option value="">Pilih buku</option>@foreach($buku as $b)<option value="{{ $b->id_buku }}">{{ $b->judul }}</option>@endforeach</select><button>Pinjamkan</button></form></section>@endif
<section class="panel scroll"><h2>Pinjaman aktif dan denda</h2>
<table><tr><th>Buku</th><th>Anggota</th><th>Jatuh tempo</th><th>Status</th><th></th></tr>
@forelse($aktif as $t)<tr><td>{{ $t->judul }}</td><td>{{ $t->nama_anggota }}</td><td>{{ $t->tanggal_jatuh_tempo }}</td>
<td>{{ $t->status_aktual }}@if($t->status_denda=='belum_lunas'), denda Rp{{ number_format($t->total_denda,0,',','.') }}@endif</td><td>
@if($admin && $t->status_aktual!='dikembalikan')<form class="row" method="post" action="{{ route('kembali',$t->id_peminjaman) }}">@csrf<select name="kondisi_buku"><option>baik</option><option>rusak</option><option>hilang</option></select><button>Terima</button></form>
@elseif($admin)<form method="post" action="{{ route('lunas',$t->id_pengembalian) }}">@csrf<button>Lunasi</button></form>@endif</td></tr>
@empty<tr><td colspan="5">Belum ada pinjaman aktif.</td></tr>@endforelse</table></section>
@endsection
