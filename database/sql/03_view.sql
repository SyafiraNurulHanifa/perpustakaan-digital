-- =====================================================================
--  db_perpustakaan v4 — 03 VIEW
-- =====================================================================

CREATE OR REPLACE VIEW v_katalog_buku AS
SELECT b.id_buku, b.isbn, b.judul, b.penulis, b.penerbit, b.tahun_terbit,
       k.id_kategori, k.nama_kategori,
       b.jumlah_stok, b.stok_tersedia, b.stok_rusak, b.lokasi_rak, b.sinopsis, b.cover,
       CASE WHEN b.stok_tersedia > 0 THEN 'tersedia' ELSE 'habis' END AS ketersediaan
FROM buku b
JOIN kategori k ON k.id_kategori = b.id_kategori;

CREATE OR REPLACE VIEW v_riwayat_transaksi AS
SELECT p.id_peminjaman, p.id_anggota, a.no_anggota, ua.nama AS nama_anggota,
       p.id_buku, b.judul, b.penulis,
       p.tanggal_pinjam, p.tanggal_jatuh_tempo,
       k.id_pengembalian, k.tanggal_kembali, k.kondisi_buku, k.hari_terlambat,
       k.denda AS denda_terlambat, k.denda_kondisi,
       COALESCE(k.denda,0) + COALESCE(k.denda_kondisi,0) AS total_denda,
       k.status_denda, k.tanggal_lunas,
       CASE
         WHEN k.id_pengembalian IS NOT NULL THEN 'dikembalikan'
         WHEN p.tanggal_jatuh_tempo < fn_hari_ini() THEN 'terlambat'
         ELSE 'dipinjam'
       END AS status_aktual,
       CASE WHEN k.id_pengembalian IS NULL
            THEN GREATEST(DATEDIFF(fn_hari_ini(), p.tanggal_jatuh_tempo), 0)
            ELSE k.hari_terlambat END AS hari_terlambat_berjalan,
       up.nama AS petugas_pinjam, uk.nama AS petugas_kembali
FROM peminjaman p
JOIN anggota  a  ON a.id_anggota = p.id_anggota
JOIN pengguna ua ON ua.id_pengguna = a.id_pengguna
JOIN buku     b  ON b.id_buku = p.id_buku
JOIN pengguna up ON up.id_pengguna = p.id_admin
LEFT JOIN pengembalian k  ON k.id_peminjaman = p.id_peminjaman
LEFT JOIN pengguna     uk ON uk.id_pengguna = k.id_admin;

CREATE OR REPLACE VIEW v_denda_belum_lunas AS
SELECT k.id_pengembalian, p.id_anggota, a.no_anggota, u.nama AS nama_anggota, b.judul,
       k.tanggal_kembali, k.hari_terlambat, k.kondisi_buku,
       k.denda AS denda_terlambat, k.denda_kondisi, k.denda + k.denda_kondisi AS total_denda
FROM pengembalian k
JOIN peminjaman p ON p.id_peminjaman = k.id_peminjaman
JOIN anggota a    ON a.id_anggota = p.id_anggota
JOIN pengguna u   ON u.id_pengguna = a.id_pengguna
JOIN buku b       ON b.id_buku = p.id_buku
WHERE k.status_denda = 'belum_lunas';

CREATE OR REPLACE VIEW v_ringkasan_admin AS
SELECT
  (SELECT COALESCE(SUM(jumlah_stok),0) FROM buku)                       AS total_eksemplar,
  (SELECT COUNT(*) FROM buku)                                           AS total_judul,
  (SELECT COALESCE(SUM(stok_rusak),0) FROM buku)                        AS eksemplar_rusak,
  (SELECT COUNT(*) FROM anggota WHERE status_keanggotaan = 'aktif')     AS anggota_aktif,
  (SELECT COUNT(*) FROM peminjaman WHERE status <> 'dikembalikan')      AS sedang_dipinjam,
  (SELECT COUNT(*) FROM peminjaman
     WHERE status <> 'dikembalikan' AND tanggal_jatuh_tempo < fn_hari_ini()) AS terlambat,
  (SELECT COALESCE(SUM(total_denda),0) FROM v_denda_belum_lunas)        AS denda_belum_lunas,
  (SELECT COUNT(*) FROM pengguna
     WHERE role = 'anggota' AND email_verified_at IS NULL)               AS akun_belum_verifikasi;

CREATE OR REPLACE VIEW v_buku_populer AS
SELECT b.id_buku, b.judul, b.penulis, b.cover, b.id_kategori,
       COUNT(p.id_peminjaman) AS jumlah_dipinjam
FROM buku b
LEFT JOIN peminjaman p ON p.id_buku = b.id_buku
GROUP BY b.id_buku, b.judul, b.penulis, b.cover, b.id_kategori;

CREATE OR REPLACE VIEW v_penulis_populer AS
SELECT b.penulis,
       COUNT(DISTINCT b.id_buku) AS jumlah_judul,
       COUNT(p.id_peminjaman)    AS jumlah_dipinjam
FROM buku b
LEFT JOIN peminjaman p ON p.id_buku = b.id_buku
GROUP BY b.penulis;

CREATE OR REPLACE VIEW v_laporan_koleksi AS
SELECT k.id_kategori, k.nama_kategori,
       COUNT(b.id_buku)                                              AS jumlah_judul,
       COALESCE(SUM(b.jumlah_stok),0)                                AS jumlah_eksemplar,
       COALESCE(SUM(b.stok_tersedia),0)                              AS eksemplar_tersedia,
       COALESCE(SUM(b.stok_rusak),0)                                 AS eksemplar_rusak,
       COALESCE(SUM(b.jumlah_stok - b.stok_tersedia - b.stok_rusak),0) AS eksemplar_dipinjam
FROM kategori k
LEFT JOIN buku b ON b.id_kategori = k.id_kategori
GROUP BY k.id_kategori, k.nama_kategori;
