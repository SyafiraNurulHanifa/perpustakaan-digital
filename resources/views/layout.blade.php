<!doctype html><html lang="id"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Rak Buku</title>
<link href="https://fonts.googleapis.com/css2?family=Fraunces:wght@600;800&family=Figtree:wght@400;600&display=swap" rel="stylesheet">
<style>
:root{--ink:#103c3f;--paper:#eef4f1;--gold:#f0b429;--plum:#76325e;--coral:#d9534f}
*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:16px/1.6 Figtree,sans-serif}
h1,h2,h3{font-family:Fraunces,serif;line-height:1.15}h1{font-size:2.4rem}
nav{display:flex;gap:20px;align-items:center;flex-wrap:wrap;padding:14px 5vw;background:var(--ink);color:#fff;border-bottom:6px solid var(--gold)}
nav a{color:#fff}nav b{font:800 1.3rem Fraunces,serif;margin-right:auto}main{max-width:1100px;margin:auto;padding:24px 5vw}
input,select,button{font:inherit;padding:10px 12px;border:2px solid #b9cdc6;border-radius:8px;max-width:100%}
textarea{font:inherit;min-height:80px}button{background:var(--ink);border-color:var(--ink);color:#fff;font-weight:600;cursor:pointer}:focus-visible{outline:3px solid var(--plum)}
.form{display:grid;gap:12px}.row{display:flex;gap:8px;flex-wrap:wrap}.panel{background:#fff;padding:24px;border-radius:14px;margin-bottom:24px}
.msg{background:#fff;border-left:6px solid var(--gold);padding:10px 16px;margin-bottom:16px}.err{border-color:var(--coral)}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(180px,1fr));gap:24px}
.cover{height:250px;border-radius:3px 12px 12px 3px;background:var(--ink);color:#fff;padding:20px 18px 20px 28px;font:600 1.25rem Fraunces,serif;box-shadow:inset 12px 0 0 rgba(0,0,0,.25),6px 8px 0 #c5d8d1;object-fit:cover;width:100%;overflow:hidden}
.c1,.shelf .c1{background:var(--plum)}.c2,.shelf .c2{background:#b4532a}.c3,.shelf .c3{background:#275d8c}
.scroll{overflow-x:auto}table{width:100%;border-collapse:collapse}td,th{text-align:left;padding:10px;border-bottom:1px solid #d5e3de}
.split{display:grid;grid-template-columns:1.2fr 1fr;gap:40px;align-items:center}
.shelf{display:flex;align-items:flex-end;gap:5px;height:300px;border-bottom:14px solid #8a5a35}
.shelf i{width:34px;background:var(--ink);border-radius:4px 4px 0 0;border-top:18px solid var(--gold)}
.stat b{display:block;font:800 2.2rem Fraunces,serif}.stat{border-top:8px solid var(--gold);margin:0}
@media(max-width:760px){.split{grid-template-columns:1fr}.shelf{display:none}}
</style></head><body>
<nav><b>Rak Buku</b>@auth<a href="{{ route('dashboard') }}">Beranda</a><a href="{{ route('katalog') }}">Katalog</a>@can('admin')<a href="{{ route('anggota') }}">Anggota</a><a href="{{ route('kelola') }}">Kelola</a><a href="{{ route('laporan') }}">Laporan</a><a href="{{ route('log') }}">Log</a>@else<a href="{{ route('notifikasi') }}">Notifikasi</a>@endcan<a href="{{ route('profil') }}">Profil</a>
<form method="post" action="{{ route('logout') }}">@csrf<button>Keluar</button></form>@endauth</nav>
<main>@if(session('status'))<div class="msg">{{ session('status') }}</div>@endif
@foreach($errors->all() as $e)<div class="msg err">{{ $e }}</div>@endforeach
@yield('isi')</main></body></html>
