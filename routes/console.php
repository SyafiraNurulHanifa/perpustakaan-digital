<?php
use Illuminate\Support\Facades\{DB, Schedule};
Schedule::call(fn () => DB::statement('CALL sp_perbarui_status_harian()'))->dailyAt('00:05')->timezone('Asia/Jakarta');
Schedule::call(fn () => DB::select('CALL sp_hapus_akun_belum_verifikasi()'))->dailyAt('00:10')->timezone('Asia/Jakarta');
