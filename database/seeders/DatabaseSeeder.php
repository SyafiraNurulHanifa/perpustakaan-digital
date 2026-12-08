<?php

namespace Database\Seeders;

use App\Support\SqlFile;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * Data awal: pengaturan, akun admin & anggota contoh, kategori, buku contoh.
     * Akun: admin / admin123 dan anggota1 / anggota123 (wajib ganti password saat login).
     */
    public function run(): void
    {
        SqlFile::run(database_path('sql/06_data_awal.sql'));
    }
}
