@extends('layout')
@section('isi')
<h1>Katalog</h1>
<form class="row"><input name="q" value="{{ $cari }}" placeholder="Judul, penulis, atau kategori"><button>Cari</button></form><br>
@if(auth()->user()->isAdmin())<details class="panel" @if(request('isbn')||$errors->any()) open @endif><summary>Tambah buku</summary>
<form class="row"><input name="isbn" value="{{ request('isbn') }}" placeholder="ISBN"><button>Ambil data</button></form>
@if(request('isbn') && !$isi)<p>Data tidak ditemukan. Isi manual.</p>@endif
<form class="form" method="post" action="{{ route('buku.simpan') }}">@csrf
<input name="isbn" value="{{ old('isbn',request('isbn')) }}" placeholder="ISBN">
@foreach(['judul'=>'Judul','penulis'=>'Penulis','penerbit'=>'Penerbit','tahun_terbit'=>'Tahun terbit'] as $n=>$l)<input name="{{ $n }}" placeholder="{{ $l }}" value="{{ old($n, $isi[$n] ?? '') }}">@endforeach
<select name="id_kategori">@foreach($kategori as $k)<option value="{{ $k->id_kategori }}">{{ $k->nama_kategori }}</option>@endforeach</select>
<input type="number" name="jumlah_stok" min="1" placeholder="Jumlah stok" required><input type="number" name="harga_buku" min="0" placeholder="Harga buku"><input name="lokasi_rak" placeholder="Lokasi rak"><button>Simpan buku</button></form></details>@endif
<div class="grid">@forelse($daftar as $b)<article>
@if($b->cover)<img class="cover" style="padding:0" src="{{ asset('storage/'.$b->cover) }}" alt="">@else<div class="cover c{{ $b->id_kategori%4 }}">{{ $b->judul }}</div>@endif
<h3><a href="{{ route('buku',$b->id_buku) }}">{{ $b->judul }}</a></h3><div>{{ $b->penulis }}</div><small>{{ $b->nama_kategori }}, rak {{ $b->lokasi_rak ?: '-' }}, tersedia {{ $b->stok_tersedia }}</small></article>
@empty<p>Tidak ada buku yang cocok.</p>@endforelse</div>
<p>@if($daftar->previousPageUrl())<a href="{{ $daftar->previousPageUrl() }}">Sebelumnya</a>@endif @if($daftar->nextPageUrl())<a href="{{ $daftar->nextPageUrl() }}">Berikutnya</a>@endif</p>
@endsection
