@extends('layout')
@section('isi')
<h1>Profil</h1><form class="panel form" method="post" action="{{ route('profil.simpan') }}">@csrf<input name="nama" value="{{ auth()->user()->nama }}" required>
@if($a)<input name="no_telepon" value="{{ $a->no_telepon }}" placeholder="Telepon"><textarea name="alamat" placeholder="Alamat">{{ $a->alamat }}</textarea><div class="row">Minat baca: @foreach($kategori as $k)<label><input type="checkbox" name="minat[]" value="{{ $k->id_kategori }}" @checked(in_array($k->id_kategori,$pilih))> {{ $k->nama_kategori }}</label>@endforeach</div>@endif<button>Simpan profil</button></form>
<form class="panel form" method="post" action="{{ route('profil.password') }}">@csrf<h2>Ganti password</h2><input type="password" name="lama" placeholder="Password lama"><input type="password" name="password" placeholder="Password baru"><input type="password" name="password_confirmation" placeholder="Ulangi"><button>Ganti password</button></form>
<form class="panel form" method="post" action="{{ route('profil.email') }}">@csrf<h2>Ganti email</h2><p>Sekarang: {{ auth()->user()->email }}</p><input type="email" name="email_baru" placeholder="Email baru"><input type="password" name="sandi" placeholder="Password"><button>Kirim konfirmasi</button></form>
@endsection
