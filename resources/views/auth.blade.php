@extends('layout')
@section('isi')
@php($j = ['login'=>['Masuk ke perpustakaan','masuk','Masuk'],'daftar'=>['Daftar anggota','daftar.simpan','Buat akun'],'lupa'=>['Lupa password','password.email','Kirim link'],'reset'=>['Password baru','password.update','Simpan password'],'wajib'=>['Ganti password dulu','password.wajib.simpan','Simpan password'],'verifikasi'=>['Cek email Anda','verification.send','Kirim ulang link']][$mode])
<div class="split"><section class="panel"><h1>{{ $j[0] }}</h1>
<form class="form" method="post" action="{{ route($j[1]) }}">@csrf
@if($mode=='login')<input name="username" placeholder="Username atau email" value="{{ old('username') }}" required>@endif
@if($mode=='daftar')<input name="nama" placeholder="Nama lengkap" value="{{ old('nama') }}" required><input name="username" placeholder="Username" value="{{ old('username') }}" required>@endif
@if(in_array($mode,['daftar','lupa','reset']))<input type="email" name="email" placeholder="Email" value="{{ old('email', request('email')) }}" required>@endif
@if($mode=='reset')<input type="hidden" name="token" value="{{ $token }}">@endif
@if(!in_array($mode,['lupa','verifikasi']))<input type="password" name="password" placeholder="Password" required>@endif
@if(in_array($mode,['daftar','reset','wajib']))<input type="password" name="password_confirmation" placeholder="Ulangi password" required>@endif
@if($mode=='daftar')<label><input type="checkbox" name="setuju" value="1" required> Saya menyetujui ketentuan dan pengolahan data pribadi</label>@endif
<button>{{ $j[2] }}</button></form>
@guest<p><a href="{{ route('login') }}">Masuk</a> | <a href="{{ route('daftar') }}">Daftar</a> | <a href="{{ route('password.request') }}">Lupa password</a></p>@endguest
</section><div class="shelf" aria-hidden="true">@foreach([230,270,200,285,245,215,260] as $i=>$h)<i class="c{{ $i%4 }}" style="height:{{ $h }}px"></i>@endforeach</div></div>
@endsection
