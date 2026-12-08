@extends('layout')
@section('isi')
<h1>Anggota</h1><form class="panel row" method="post" action="{{ route('anggota.daftar') }}">@csrf<input name="nama" placeholder="Nama" required><input name="username" placeholder="Username" required><input name="email" type="email" placeholder="Email" required><label><input type="checkbox" name="setuju" value="1" required> Anggota menyetujui pengolahan data</label><button>Daftarkan</button></form>
<div class="panel scroll"><table>@foreach($daftar as $a)<tr><td>{{ $a->nama }}<br><small>{{ $a->no_anggota }}, {{ $a->email }}</small></td>
<td><form class="row" method="post" action="{{ route('anggota.status',$a->id_anggota) }}">@csrf<select name="status_keanggotaan">@foreach(['aktif','nonaktif','diblokir'] as $s)<option @selected($a->status_keanggotaan==$s)>{{ $s }}</option>@endforeach</select><button>Simpan</button></form></td>
<td><form method="post" action="{{ route('anggota.reset',$a->id_anggota) }}">@csrf<button>Reset password</button></form></td></tr>@endforeach</table></div>
@endsection
