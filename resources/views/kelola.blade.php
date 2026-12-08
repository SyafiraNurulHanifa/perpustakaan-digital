@extends('layout')
@section('isi')
<h1>Kelola</h1><section class="panel"><h2>Kategori</h2>@foreach($kategori as $k)<form class="row" method="post" action="{{ route('kategori',$k->id_kategori) }}">@csrf<input name="nama_kategori" value="{{ $k->nama_kategori }}"><button>Simpan</button><button name="hapus" value="1">Hapus</button></form>@endforeach
<form class="row" method="post" action="{{ route('kategori') }}">@csrf<input name="nama_kategori" placeholder="Kategori baru"><button>Tambah</button></form></section>
<form class="panel form" method="post" action="{{ route('pengaturan') }}">@csrf<h2>Aturan perpustakaan</h2>@foreach($atur as $a)<label>{{ $a->keterangan }} <input name="atur[{{ $a->kunci }}]" value="{{ $a->nilai }}"></label>@endforeach<button>Simpan aturan</button></form>
@endsection
