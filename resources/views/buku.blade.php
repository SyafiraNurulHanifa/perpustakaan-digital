@extends('layout')
@section('isi')
<div class="split"><div class="panel"><h1>{{ $b->judul }}</h1><p>{{ $b->penulis }}, {{ $b->nama_kategori }}, rak {{ $b->lokasi_rak ?: '-' }}</p><p>Tersedia {{ $b->stok_tersedia }} dari {{ $b->jumlah_stok }}</p><p>{{ $b->sinopsis }}</p></div>
@if($b->cover)<img src="{{ asset('storage/'.$b->cover) }}" alt="">@else<div class="cover c{{ $b->id_kategori%4 }}">{{ $b->judul }}</div>@endif</div>
@can('admin')<form class="panel form" method="post" action="{{ route('buku.ubah',$b->id_buku) }}">@csrf<h2>Ubah buku</h2>
@foreach(['judul','penulis','penerbit','jumlah_stok','lokasi_rak'] as $f)<label>{{ str_replace('_',' ',$f) }} <input name="{{ $f }}" value="{{ $b->$f }}"></label>@endforeach
<label>harga <input name="harga_buku" value="{{ $harga }}"></label><select name="id_kategori">@foreach($kategori as $k)<option value="{{ $k->id_kategori }}" @selected($k->id_kategori==$b->id_kategori)>{{ $k->nama_kategori }}</option>@endforeach</select><textarea name="sinopsis">{{ $b->sinopsis }}</textarea><button>Simpan perubahan</button></form>
@if($b->stok_rusak)<form class="panel row" method="post" action="{{ route('buku.rusak',$b->id_buku) }}">@csrf {{ $b->stok_rusak }} rusak <input type="number" name="jumlah" value="1" min="1"><select name="aksi"><option value="perbaikan">selesai diperbaiki</option><option value="hapus">keluarkan</option></select><button>Proses</button></form>@endif
<details><summary>Hapus buku</summary><form method="post" action="{{ route('buku.hapus',$b->id_buku) }}">@csrf<button>Ya, hapus buku ini</button></form></details>@endcan
@endsection
