@extends('layout')
@section('isi')
<h1>Laporan peminjaman</h1><form class="row"><input type="date" name="awal" value="{{ $awal }}"><input type="date" name="akhir" value="{{ $akhir }}"><button>Tampilkan</button><button name="csv" value="1">Unduh CSV</button></form>
<p>{{ $data->count() }} transaksi, total denda Rp{{ number_format($data->sum('total_denda'),0,',','.') }}</p>
<div class="panel scroll"><table>@forelse($data as $t)<tr><td>{{ $t->tanggal_pinjam }}</td><td>{{ $t->nama_anggota }}</td><td>{{ $t->judul }}</td><td>{{ $t->status_aktual }}</td><td>{{ number_format($t->total_denda,0,',','.') }}</td></tr>@empty<tr><td>Tidak ada transaksi pada periode ini.</td></tr>@endforelse</table></div>
@endsection
