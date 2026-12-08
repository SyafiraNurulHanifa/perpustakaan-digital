-- =====================================================================
--  Skrip uji db_perpustakaan v4 — jalankan di DATABASE UJI setelah:
--    php artisan migrate:fresh --seed
--    mysql -u root --force -t db_perpustakaan_uji < database/sql/uji/uji_db_perpustakaan.sql
--  Baris "TOLAK" sengaja memicu error; --force membuat skrip tetap lanjut.
--  @id_admin meniru middleware Laravel (admin yang sedang login).
-- =====================================================================

SELECT '== A. Registrasi & persetujuan data pribadi ==' AS uji;
SELECT 'TOLAK: daftar tanpa centang persetujuan' AS uji;
CALL sp_registrasi_anggota('budi', 'hash', 'Budi Santoso', 'budi@mail.test', 0, NULL, @x);
CALL sp_registrasi_anggota('  Budi ', 'hash', 'Budi Santoso', '  Budi@Mail.TEST ', 1, NULL, @id_budi);
SELECT a.no_anggota, u.username, u.email, u.email_verified_at IS NULL AS belum_verifikasi,
       u.setuju_ketentuan_pada IS NOT NULL AS setuju, u.wajib_ganti_password, a.didaftarkan_oleh
FROM anggota a JOIN pengguna u USING (id_pengguna) WHERE a.id_anggota = @id_budi;
SELECT 'TOLAK: email sama beda huruf' AS uji;
CALL sp_registrasi_anggota('budi2', 'hash', 'Budi Dua', 'BUDI@mail.test', 1, NULL, @x);

SELECT '== B. Log admin (KF-17): tanpa admin login ditolak ==' AS uji;
SET @id_admin = NULL;
SELECT 'TOLAK: tambah buku / ubah pengaturan / daftarkan anggota di meja tanpa admin login' AS uji;
INSERT INTO buku (id_kategori, judul, penulis, jumlah_stok) VALUES (1, 'Buku Gelap', 'X', 1);
UPDATE pengaturan SET nilai = '14' WHERE kunci = 'lama_pinjam_hari';
CALL sp_registrasi_anggota('cici', 'hash', 'Cici', 'cici@mail.test', 1, 1, @x);
SELECT 'TOLAK: buat akun admin tanpa admin login' AS uji;
INSERT INTO pengguna (username, password, nama, email, role) VALUES ('petugas2', 'h', 'Petugas Dua', 'p2@x.test', 'admin');

SET @id_admin = 1;
INSERT INTO buku (id_kategori, isbn, judul, penulis, jumlah_stok, sumber_data, id_sumber)
VALUES (3, '9786020000080', 'Pemrograman Web Laravel', 'Tim Penulis', 2, 'google_books', 'AbCdEf123');
UPDATE buku SET jumlah_stok = 6, lokasi_rak = 'P-02' WHERE id_buku = 3;
UPDATE pengaturan SET nilai = '7' WHERE kunci = 'lama_pinjam_hari';
UPDATE pengaturan SET nilai = '1500' WHERE kunci = 'tarif_denda_per_hari';
UPDATE pengaturan SET nilai = '1000' WHERE kunci = 'tarif_denda_per_hari';
UPDATE buku SET judul = judul WHERE id_buku = 2;
CALL sp_registrasi_anggota('cici', 'hash', 'Cici Lestari', 'cici@mail.test', 1, 1, @id_cici);
INSERT INTO pengguna (username, password, nama, email, role, email_verified_at)
VALUES ('petugas2', 'h', 'Petugas Dua', 'p2@x.test', 'admin', fn_sekarang());
SELECT tindakan, tabel_target, id_target, detail FROM log_admin ORDER BY id_log;
SELECT 'TOLAK: sumber API tanpa id_sumber' AS uji;
INSERT INTO buku (id_kategori, judul, penulis, jumlah_stok, sumber_data) VALUES (3, 'Tanpa ID', 'X', 1, 'open_library');
SELECT 'TOLAK: ubah / hapus log admin' AS uji;
UPDATE log_admin SET detail = 'diubah' WHERE id_log = 1;
DELETE FROM log_admin WHERE id_log = 1;

SELECT '== C. Peran & status (keputusan 12, 13) ==' AS uji;
SELECT 'TOLAK: admin diberi data anggota / anggota dijadikan admin' AS uji;
INSERT INTO anggota (id_pengguna, no_anggota) VALUES (1, 'AGT-ADMIN');
UPDATE pengguna SET role = 'admin' WHERE username = 'budi';

SELECT '== D. Password & email ==' AS uji;
SELECT username, wajib_ganti_password FROM pengguna WHERE username IN ('anggota1', 'cici');
UPDATE pengguna SET password = 'hash_baru_dari_anggota' WHERE username = 'anggota1';
SELECT wajib_ganti_password AS anggota1_setelah_ganti_sendiri FROM pengguna WHERE username = 'anggota1';
SET @id_admin = 1;
CALL sp_reset_password(2, 'hash_sementara', 1);
SELECT wajib_ganti_password AS anggota1_setelah_reset_admin FROM pengguna WHERE username = 'anggota1';
SELECT 'TOLAK: reset atas nama admin lain' AS uji;
SET @id_admin = NULL;
CALL sp_reset_password(2, 'hash', 1);
SELECT 'TOLAK: ganti email langsung tanpa verifikasi' AS uji;
UPDATE pengguna SET email = 'baru@mail.test' WHERE username = 'anggota1';
SELECT 'TOLAK: email baru sudah dipakai akun lain' AS uji;
CALL sp_minta_ganti_email(2, 'budi@mail.test');
CALL sp_minta_ganti_email(2, '  Anggota.Baru@Mail.test ');
SELECT email, email_baru FROM pengguna WHERE username = 'anggota1';
CALL sp_konfirmasi_email_baru(2);
SELECT email, email_baru, email_verified_at IS NOT NULL AS terverifikasi FROM pengguna WHERE username = 'anggota1';

SELECT '== E. Zona waktu WIB tetap benar di sesi berzona lain ==' AS uji;
SET time_zone = '-10:00';
SELECT TIMESTAMPDIFF(HOUR, NOW(), fn_sekarang()) AS selisih_jam_dari_sesi;
SET time_zone = '+07:00';

SELECT '== F. Peminjaman ==' AS uji;
SET @id_admin = 1;
INSERT INTO peminjaman (id_anggota, id_buku, id_admin) VALUES (1, 3, 1);
SET @p1 = LAST_INSERT_ID();
SELECT tanggal_pinjam = fn_hari_ini() AS hari_ini, DATEDIFF(tanggal_jatuh_tempo, tanggal_pinjam) AS lama, status
FROM peminjaman WHERE id_peminjaman = @p1;
SELECT 'TOLAK: dicatat atas nama admin lain (petugas2) / tanggal mundur / jatuh tempo manual' AS uji;
INSERT INTO peminjaman (id_anggota, id_buku, id_admin) VALUES (1, 4, 4);
INSERT INTO peminjaman (id_anggota, id_buku, id_admin, tanggal_pinjam) VALUES (1, 4, 1, fn_hari_ini() - INTERVAL 3 DAY);
INSERT INTO peminjaman (id_anggota, id_buku, id_admin, tanggal_jatuh_tempo) VALUES (1, 4, 1, fn_hari_ini() + INTERVAL 60 DAY);
SELECT 'TOLAK: stok diubah langsung / ganti buku pada peminjaman aktif' AS uji;
UPDATE buku SET stok_tersedia = 0 WHERE id_buku = 1;
UPDATE peminjaman SET id_buku = 6 WHERE id_peminjaman = @p1;

SELECT '-- Batal di hari yang sama: stok kembali, tercatat di log' AS uji;
INSERT INTO peminjaman (id_anggota, id_buku, id_admin) VALUES (@id_budi, 7, 1);
SET @p_batal = LAST_INSERT_ID();
DELETE FROM peminjaman WHERE id_peminjaman = @p_batal;
SELECT stok_tersedia AS stok_kosmos FROM buku WHERE id_buku = 7;
SELECT tindakan, id_target FROM log_admin WHERE tindakan = 'batal_peminjaman';

SELECT '== G. Migrasi data lama: denda asli dibawa, tanpa notifikasi ==' AS uji;
SET @mode_migrasi = 1;
INSERT INTO peminjaman (id_anggota, id_buku, id_admin, tanggal_pinjam) VALUES (1, 5, 1, fn_hari_ini() - INTERVAL 12 DAY);
SET @p_lama = LAST_INSERT_ID();
INSERT INTO peminjaman (id_anggota, id_buku, id_admin, tanggal_pinjam) VALUES (1, 1, 1, fn_hari_ini() - INTERVAL 40 DAY);
SET @p_lama2 = LAST_INSERT_ID();
INSERT INTO pengembalian (id_peminjaman, id_admin, tanggal_kembali, denda, status_denda, tanggal_lunas, id_admin_lunas)
VALUES (@p_lama2, 1, fn_hari_ini() - INTERVAL 30 DAY, 2500, 'lunas', fn_hari_ini() - INTERVAL 30 DAY, 1);
SET @mode_migrasi = NULL;
SELECT hari_terlambat, denda AS denda_asli_dibawa, status_denda FROM pengembalian WHERE id_peminjaman = @p_lama2;
SELECT COUNT(*) AS notif_dari_migrasi FROM notifikasi WHERE id_peminjaman IN (@p_lama, @p_lama2);

SELECT '== H. Proses harian, nonaktif, rusak, denda ==' AS uji;
CALL sp_perbarui_status_harian(); CALL sp_perbarui_status_harian();
SELECT status FROM peminjaman WHERE id_peminjaman = @p_lama;
SELECT COUNT(*) AS notif_terlambat FROM notifikasi WHERE judul = 'Pengembalian Terlambat';
CALL sp_dashboard_anggota(1);
SELECT 'TOLAK: nonaktifkan anggota yang masih memegang buku' AS uji;
UPDATE anggota SET status_keanggotaan = 'nonaktif' WHERE id_anggota = 1;
INSERT INTO pengembalian (id_peminjaman, id_admin, kondisi_buku) VALUES (@p_lama, 1, 'rusak');
SELECT hari_terlambat, denda, denda_kondisi, status_denda FROM pengembalian WHERE id_peminjaman = @p_lama;
SELECT jumlah_stok, stok_tersedia, stok_rusak FROM buku WHERE id_buku = 5;
SELECT 'TOLAK: hapus pengembalian / ubah denda / pinjam saat denda belum lunas' AS uji;
DELETE FROM pengembalian WHERE id_peminjaman = @p_lama;
UPDATE pengembalian SET denda = 0 WHERE id_peminjaman = @p_lama;
INSERT INTO peminjaman (id_anggota, id_buku, id_admin) VALUES (1, 2, 1);
SELECT id_pengembalian INTO @k_rusak FROM pengembalian WHERE id_peminjaman = @p_lama;
CALL sp_lunasi_denda(@k_rusak, 1);
CALL sp_selesai_perbaikan(5, 1, 1);
SELECT jumlah_stok, stok_tersedia, stok_rusak FROM buku WHERE id_buku = 5;
SELECT 'TOLAK: lunasi dua kali' AS uji;
CALL sp_lunasi_denda(@k_rusak, 1);

SELECT '== I. Hapus akun yang tidak verifikasi email ==' AS uji;
CALL sp_registrasi_anggota('hantu', 'hash', 'Akun Salah Ketik', 'hantu@mail.test', 1, NULL, @id_hantu);
UPDATE pengguna SET created_at = fn_sekarang() - INTERVAL 8 DAY
WHERE username IN ('hantu', 'cici', 'budi');
SET @id_admin = 1;
INSERT INTO peminjaman (id_anggota, id_buku, id_admin) VALUES (@id_budi, 7, 1);
CALL sp_hapus_akun_belum_verifikasi();
SELECT username, email_verified_at IS NULL AS belum_verifikasi FROM pengguna
WHERE username IN ('hantu', 'cici', 'budi') ORDER BY username;

SELECT '== J. Pencarian & rekomendasi ==' AS uji;
CALL sp_cari_buku('UI', NULL, 1);
CALL sp_cari_buku('978-602-000-001', NULL, NULL);
CALL sp_rekomendasi(@id_cici, 3);
CALL sp_rekap_peminjaman(fn_hari_ini() - INTERVAL 60 DAY, fn_hari_ini());
SELECT * FROM v_ringkasan_admin;
SELECT COUNT(*) AS jumlah_log_admin FROM log_admin;
