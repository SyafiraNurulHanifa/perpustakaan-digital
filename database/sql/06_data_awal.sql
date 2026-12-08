-- =====================================================================
--  db_perpustakaan v4 — 06 DATA AWAL (dipakai DatabaseSeeder)
--  Dijalankan dalam mode migrasi tanpa admin, sehingga tidak tercatat di log.
--  Akun: admin / admin123, anggota1 / anggota123 — keduanya wajib ganti password.
-- =====================================================================
SET @mode_migrasi = 1;
SET @id_admin = NULL;

-- Nilai sementara: dokumen proyek belum menetapkan angka-angka ini.
INSERT INTO pengaturan (kunci, nilai, keterangan) VALUES
('lama_pinjam_hari',            '7',     'Durasi pinjam standar (hari)'),
('maks_pinjam_aktif',           '3',     'Maksimal buku dipinjam bersamaan per anggota'),
('tarif_denda_per_hari',        '1000',  'Denda keterlambatan per hari (Rp)'),
('denda_buku_rusak',            '10000', 'Denda tetap buku rusak (Rp)'),
('denda_buku_hilang',           '50000', 'Denda buku hilang bila harga_buku kosong (Rp)'),
('blokir_jika_ada_denda',       '1',     '1 = tolak peminjaman baru jika ada denda belum lunas'),
('blokir_jika_terlambat',       '1',     '1 = tolak peminjaman baru jika ada pinjaman terlambat'),
('hari_hapus_belum_verifikasi', '7',     'Akun daftar mandiri yang belum verifikasi email dihapus setelah N hari'),
('bobot_preferensi',            '3',     'Rekomendasi: kategori favorit'),
('bobot_pinjam',                '2',     'Rekomendasi: per pinjaman di kategori sama'),
('bobot_lihat',                 '1',     'Rekomendasi: per lihat detail di kategori sama'),
('bobot_cari',                  '1',     'Rekomendasi: cocok dengan kata kunci pencarian terakhir'),
('jendela_rekomendasi_hari',    '180',   'Aktivitas yang dihitung untuk rekomendasi (hari)');

INSERT INTO pengguna (username, password, nama, email, email_verified_at, role, wajib_ganti_password,
                      created_at, updated_at) VALUES
('admin', '$2y$12$2XP1Iv7W7BS58KFoBFZNwuXOhXpNsher/PDhhMqLca2YX.GOP6iaS',
 'Petugas Perpustakaan', 'admin@digitallibrary.test', fn_sekarang(), 'admin', 1, fn_sekarang(), fn_sekarang());

CALL sp_registrasi_anggota('anggota1',
  '$2y$12$pQ1iX1nbqScKbTMhBOVR2uVH5.JZD97KgLpUUo2Vuw7x8vJmk4.fy',
  'Anggota Contoh', 'anggota1@digitallibrary.test', 1, NULL, @id_anggota_contoh);
UPDATE pengguna SET email_verified_at = fn_sekarang(), wajib_ganti_password = 1
WHERE username = 'anggota1';

INSERT INTO kategori (nama_kategori, deskripsi) VALUES
('Fiksi',             'Novel dan cerita fiksi'),
('Pengembangan Diri', 'Motivasi, kebiasaan, produktivitas'),
('Teknologi',         'Komputer, pemrograman, sistem informasi'),
('Desain',            'Desain grafis dan antarmuka'),
('Sains',             'Ilmu pengetahuan alam dan populer');

INSERT INTO buku (id_kategori, isbn, judul, penulis, penerbit, tahun_terbit,
                  jumlah_stok, lokasi_rak, harga_buku) VALUES
(1, '978-602-000-001-1', 'Laskar Pelangi',        'Andrea Hirata',         'Bentang Pustaka',   2005, 3, 'F-01', 89000),
(1, '9786020000028',     'Bumi Manusia',          'Pramoedya Ananta Toer', 'Lentera Dipantara', 2005, 2, 'F-02', 125000),
(2, '9786020000035',     'Atomic Habits',         'James Clear',           'Gramedia',          2019, 4, 'P-01', 108000),
(3, '9786020000042',     'Belajar PHP dan MySQL', 'Tim Penulis',           'Informatika',       2022, 2, 'T-01', NULL),
(3, '9786020000059',     'Basis Data Relasional', 'Tim  Penulis ',         'Andi',              2021, 1, 'T-02', NULL),
(4, '9786020000066',     'Dasar Desain UI/UX',    'Tim Penulis',           'Elex Media',        2023, 2, 'D-01', NULL),
(5, '9786020000073',     'Kosmos',                'Carl Sagan',            'KPG',               2016, 1, 'S-01', 150000);

SET @mode_migrasi = NULL;
