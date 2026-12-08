<?php

use App\Support\SqlFile;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        SqlFile::run(database_path('sql/02_fungsi.sql'));
        SqlFile::run(database_path('sql/03_view.sql'));
    }

    public function down(): void
    {
        foreach (['v_laporan_koleksi', 'v_penulis_populer', 'v_buku_populer', 'v_ringkasan_admin',
                  'v_denda_belum_lunas', 'v_riwayat_transaksi', 'v_katalog_buku'] as $v) {
            DB::unprepared("DROP VIEW IF EXISTS {$v}");
        }
        DB::unprepared('DROP PROCEDURE IF EXISTS sp_catat_log');
        foreach (['fn_anggota_punya_tanggungan', 'fn_admin_sesuai', 'fn_admin_aktif', 'fn_atur',
                  'fn_migrasi', 'fn_hari_ini', 'fn_sekarang'] as $f) {
            DB::unprepared("DROP FUNCTION IF EXISTS {$f}");
        }
    }
};
