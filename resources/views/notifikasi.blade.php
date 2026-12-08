@extends('layout')
@section('isi')
<h1>Notifikasi</h1><form method="post" action="{{ route('notifikasi.baca') }}">@csrf<button>Tandai semua dibaca</button></form><br>
@forelse($daftar as $n)<div class="msg"><b>{{ $n->judul }}</b>@if(!$n->sudah_dibaca) (baru)@endif<br>{{ $n->pesan }}</div>@empty<p>Belum ada notifikasi.</p>@endforelse
@endsection
