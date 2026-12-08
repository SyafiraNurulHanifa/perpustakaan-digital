@extends('layout')
@section('isi')
<h1>Log admin</h1><div class="panel scroll"><table>@forelse($daftar as $l)<tr><td>{{ $l->waktu }}</td><td>{{ $l->nama }}</td><td>{{ $l->tindakan }}</td><td>{{ $l->detail }}</td></tr>@empty<tr><td>Belum ada tindakan.</td></tr>@endforelse</table></div>
@endsection
