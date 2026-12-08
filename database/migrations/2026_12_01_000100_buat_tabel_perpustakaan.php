<?php

use App\Support\SqlFile;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\Schema;

/**
 * Tabel inti db_perpustakaan v4 (Kamus Data Tabel 4.16-4.27).
 * Isi SQL ada di database/sql/01_tabel.sql agar bisa diuji/di-import manual juga.
 */
return new class extends Migration
{
    private array $tabel = [
        'log_admin', 'notifikasi', 'aktivitas_pengguna', 'preferensi_anggota',
        'pengembalian', 'peminjaman', 'buku', 'kategori', 'anggota', 'pengaturan', 'pengguna',
    ];

    public function up(): void
    {
        SqlFile::run(database_path('sql/01_tabel.sql'));
    }

    public function down(): void
    {
        Schema::disableForeignKeyConstraints();
        foreach ($this->tabel as $t) {
            Schema::dropIfExists($t);
        }
        Schema::enableForeignKeyConstraints();
    }
};
