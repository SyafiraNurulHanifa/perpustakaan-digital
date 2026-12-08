-- =====================================================================
--  db_perpustakaan v4 — 05 STORED PROCEDURE
--  Setiap prosedur mengembalikan paling banyak SATU result set agar mudah
--  dibaca Laravel: DB::select('CALL sp_x(?, ?)', [...]).
--  Prosedur yang memakai START TRANSACTION jangan dibungkus DB::transaction().
-- =====================================================================

DELIMITER $$

-- Registrasi anggota.
--   Mandiri (halaman Sign Up): p_id_admin = NULL, p_setuju wajib 1.
--   Di meja layanan (UC-08)  : p_id_admin = admin yang login; akun wajib ganti password.
-- Laravel: DB::statement('CALL sp_registrasi_anggota(?,?,?,?,?,?,@id)', [...]);
--          $id = DB::selectOne('SELECT @id AS id')->id;
-- Email verifikasi tetap dikirim Laravel ($pengguna->sendEmailVerificationNotification()).
CREATE PROCEDURE sp_registrasi_anggota(
  IN p_username VARCHAR(50), IN p_password_hash VARCHAR(255),
  IN p_nama VARCHAR(100), IN p_email VARCHAR(100),
  IN p_setuju TINYINT, IN p_id_admin INT, OUT p_id_anggota INT)
BEGIN
  DECLARE v_id_pengguna INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  IF p_setuju IS NULL OR p_setuju <> 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Anggota wajib menyetujui ketentuan dan pengolahan data pribadi';
  END IF;

  START TRANSACTION;
    INSERT INTO pengguna (username, password, nama, email, role,
                          wajib_ganti_password, setuju_ketentuan_pada, created_at, updated_at)
    VALUES (p_username, p_password_hash, p_nama, p_email, 'anggota',
            IF(p_id_admin IS NULL, 0, 1), fn_sekarang(), fn_sekarang(), fn_sekarang());
    SET v_id_pengguna = LAST_INSERT_ID();

    INSERT INTO anggota (id_pengguna, no_anggota, didaftarkan_oleh)
    VALUES (v_id_pengguna, CONCAT('TMP-', v_id_pengguna), p_id_admin);
    SET p_id_anggota = LAST_INSERT_ID();
    UPDATE anggota
       SET no_anggota = CONCAT('AGT-', YEAR(fn_hari_ini()), '-', LPAD(p_id_anggota, 5, '0'))
     WHERE id_anggota = p_id_anggota;
  COMMIT;
END$$

-- Ganti email (langkah 1): simpan email baru; Laravel lalu mengirim link bertanda tangan ke email baru.
CREATE PROCEDURE sp_minta_ganti_email(IN p_id_pengguna INT, IN p_email_baru VARCHAR(100))
BEGIN
  UPDATE pengguna SET email_baru = p_email_baru, email_baru_diminta_pada = fn_sekarang()
  WHERE id_pengguna = p_id_pengguna;
END$$

-- Ganti email (langkah 2): dipanggil saat link diklik. Berlaku 24 jam.
CREATE PROCEDURE sp_konfirmasi_email_baru(IN p_id_pengguna INT)
BEGIN
  DECLARE v_baru VARCHAR(100);
  DECLARE v_waktu DATETIME;
  SELECT email_baru, email_baru_diminta_pada INTO v_baru, v_waktu
  FROM pengguna WHERE id_pengguna = p_id_pengguna;
  IF v_baru IS NULL OR v_waktu < fn_sekarang() - INTERVAL 24 HOUR THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Permintaan ganti email tidak ada atau sudah kedaluwarsa';
  END IF;
  SET @konfirmasi_email = 1;
  UPDATE pengguna
     SET email = v_baru, email_baru = NULL, email_baru_diminta_pada = NULL,
         email_verified_at = fn_sekarang()
   WHERE id_pengguna = p_id_pengguna;
  SET @konfirmasi_email = NULL;
END$$

-- UC-09: reset password oleh admin (cadangan bila anggota tidak bisa membuka email).
-- Mengubah password membuat sesi lama keluar (middleware AuthenticateSession Laravel).
CREATE PROCEDURE sp_reset_password(IN p_id_pengguna INT, IN p_hash_sementara VARCHAR(255),
                                   IN p_id_admin INT)
BEGIN
  IF fn_admin_sesuai(p_id_admin) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hanya admin aktif yang sedang login yang dapat mereset password';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pengguna WHERE id_pengguna = p_id_pengguna) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pengguna tidak ditemukan';
  END IF;
  SET @reset_oleh_admin = 1;
  UPDATE pengguna SET password = p_hash_sementara, wajib_ganti_password = 1
  WHERE id_pengguna = p_id_pengguna;
  SET @reset_oleh_admin = NULL;
  CALL sp_catat_log('reset_password', 'pengguna', p_id_pengguna, 'Password sementara diberikan petugas');
END$$

CREATE PROCEDURE sp_lunasi_denda(IN p_id_pengembalian INT, IN p_id_admin INT)
BEGIN
  DECLARE v_status VARCHAR(20);
  IF fn_admin_sesuai(p_id_admin) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pelunasan harus dicatat oleh admin aktif yang sedang login';
  END IF;
  SELECT status_denda INTO v_status FROM pengembalian WHERE id_pengembalian = p_id_pengembalian;
  IF v_status IS NULL OR v_status <> 'belum_lunas' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tidak ada denda belum lunas pada transaksi ini';
  END IF;
  UPDATE pengembalian
     SET status_denda = 'lunas', tanggal_lunas = fn_hari_ini(), id_admin_lunas = p_id_admin
   WHERE id_pengembalian = p_id_pengembalian;
END$$

CREATE PROCEDURE sp_selesai_perbaikan(IN p_id_buku INT, IN p_jumlah INT, IN p_id_admin INT)
BEGIN
  DECLARE v_rusak INT;
  IF fn_admin_sesuai(p_id_admin) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hanya admin aktif yang sedang login yang dapat mengubah stok';
  END IF;
  SELECT stok_rusak INTO v_rusak FROM buku WHERE id_buku = p_id_buku FOR UPDATE;
  IF v_rusak IS NULL OR p_jumlah < 1 OR p_jumlah > v_rusak THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jumlah melebihi eksemplar rusak';
  END IF;
  SET @stok_internal = 1;
  UPDATE buku SET stok_rusak = stok_rusak - p_jumlah, stok_tersedia = stok_tersedia + p_jumlah
  WHERE id_buku = p_id_buku;
  SET @stok_internal = NULL;
  CALL sp_catat_log('selesai_perbaikan', 'buku', p_id_buku, CONCAT(p_jumlah, ' eksemplar kembali tersedia'));
END$$

CREATE PROCEDURE sp_hapus_eksemplar_rusak(IN p_id_buku INT, IN p_jumlah INT, IN p_id_admin INT)
BEGIN
  DECLARE v_rusak INT;
  IF fn_admin_sesuai(p_id_admin) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hanya admin aktif yang sedang login yang dapat mengubah stok';
  END IF;
  SELECT stok_rusak INTO v_rusak FROM buku WHERE id_buku = p_id_buku FOR UPDATE;
  IF v_rusak IS NULL OR p_jumlah < 1 OR p_jumlah > v_rusak THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Jumlah melebihi eksemplar rusak';
  END IF;
  SET @stok_internal = 1;
  UPDATE buku SET stok_rusak = stok_rusak - p_jumlah, jumlah_stok = jumlah_stok - p_jumlah
  WHERE id_buku = p_id_buku;
  SET @stok_internal = NULL;
  CALL sp_catat_log('hapus_eksemplar_rusak', 'buku', p_id_buku, CONCAT(p_jumlah, ' eksemplar keluar dari koleksi'));
END$$

-- UC-04: kata >= 3 huruf memakai FULLTEXT berperingkat; kata pendek memakai LIKE.
-- Batas minimal 2 huruf divalidasi di Laravel (FormRequest).
CREATE PROCEDURE sp_cari_buku(IN p_kata VARCHAR(100), IN p_id_kategori INT, IN p_id_anggota INT)
BEGIN
  DECLARE v_kata VARCHAR(100) DEFAULT TRIM(COALESCE(p_kata, ''));

  IF p_id_anggota IS NOT NULL AND v_kata <> '' THEN
    INSERT INTO aktivitas_pengguna (id_anggota, jenis_aktivitas, kata_kunci, waktu)
    VALUES (p_id_anggota, 'cari', v_kata, fn_sekarang());
  END IF;

  SELECT v.*,
         IF(CHAR_LENGTH(v_kata) >= 3,
            MATCH(b.judul, b.penulis, b.penerbit) AGAINST (v_kata), 0) AS skor
  FROM v_katalog_buku v
  JOIN buku b ON b.id_buku = v.id_buku
  WHERE (p_id_kategori IS NULL OR v.id_kategori = p_id_kategori)
    AND ( v_kata = ''
       OR (CHAR_LENGTH(v_kata) >= 3 AND MATCH(b.judul, b.penulis, b.penerbit) AGAINST (v_kata))
       OR b.judul    LIKE CONCAT('%', v_kata, '%')
       OR b.penulis  LIKE CONCAT('%', v_kata, '%')
       OR b.isbn     LIKE CONCAT(REPLACE(v_kata, '-', ''), '%')
       OR v.nama_kategori LIKE CONCAT('%', v_kata, '%') )
  ORDER BY skor DESC, v.judul;
END$$

CREATE PROCEDURE sp_lihat_buku(IN p_id_buku INT, IN p_id_anggota INT)
BEGIN
  IF p_id_anggota IS NOT NULL AND EXISTS (SELECT 1 FROM buku WHERE id_buku = p_id_buku) THEN
    INSERT INTO aktivitas_pengguna (id_anggota, id_buku, jenis_aktivitas, waktu)
    VALUES (p_id_anggota, p_id_buku, 'lihat', fn_sekarang());
  END IF;
  SELECT * FROM v_katalog_buku WHERE id_buku = p_id_buku;
END$$

CREATE PROCEDURE sp_rekomendasi(IN p_id_anggota INT, IN p_limit INT)
BEGIN
  DECLARE v_kata  VARCHAR(600);
  DECLARE v_batas DATETIME;
  DECLARE v_pref  DECIMAL(6,2) DEFAULT fn_atur('bobot_preferensi');
  DECLARE v_pin   DECIMAL(6,2) DEFAULT fn_atur('bobot_pinjam');
  DECLARE v_lih   DECIMAL(6,2) DEFAULT fn_atur('bobot_lihat');
  DECLARE v_cari  DECIMAL(6,2) DEFAULT fn_atur('bobot_cari');

  SET v_batas = fn_sekarang() - INTERVAL fn_atur('jendela_rekomendasi_hari') DAY;

  SELECT COALESCE(GROUP_CONCAT(kata_kunci SEPARATOR ' '), '') INTO v_kata
  FROM (SELECT kata_kunci FROM aktivitas_pengguna
         WHERE id_anggota = p_id_anggota AND jenis_aktivitas = 'cari' AND waktu >= v_batas
         ORDER BY waktu DESC LIMIT 5) t;

  SELECT b.id_buku, b.judul, b.penulis, b.cover, k.nama_kategori, b.stok_tersedia,
         ( IF(pref.id_kategori IS NULL, 0, v_pref)
         + COALESCE(akt.n_pinjam,0) * v_pin
         + COALESCE(akt.n_lihat,0)  * v_lih
         + IF(v_kata <> '' AND MATCH(b.judul, b.penulis, b.penerbit) AGAINST (v_kata) > 0, v_cari, 0)
         ) AS skor_minat,
         COALESCE(pop.jumlah_dipinjam,0) AS popularitas
  FROM buku b
  JOIN kategori k ON k.id_kategori = b.id_kategori
  LEFT JOIN preferensi_anggota pref
         ON pref.id_kategori = b.id_kategori AND pref.id_anggota = p_id_anggota
  LEFT JOIN (SELECT bb.id_kategori,
                    SUM(ap.jenis_aktivitas = 'pinjam') AS n_pinjam,
                    SUM(ap.jenis_aktivitas = 'lihat')  AS n_lihat
               FROM aktivitas_pengguna ap JOIN buku bb ON bb.id_buku = ap.id_buku
              WHERE ap.id_anggota = p_id_anggota AND ap.waktu >= v_batas
              GROUP BY bb.id_kategori) akt
         ON akt.id_kategori = b.id_kategori
  LEFT JOIN v_buku_populer pop ON pop.id_buku = b.id_buku
  WHERE b.jumlah_stok > 0
    AND b.id_buku NOT IN (SELECT id_buku FROM peminjaman WHERE id_anggota = p_id_anggota)
  ORDER BY skor_minat DESC, popularitas DESC, b.stok_tersedia > 0 DESC, b.created_at DESC
  LIMIT p_limit;
END$$

-- UC-17: pinjaman aktif anggota. Total denda belum lunas diambil terpisah:
--   SELECT COALESCE(SUM(total_denda),0) FROM v_denda_belum_lunas WHERE id_anggota = ?
CREATE PROCEDURE sp_dashboard_anggota(IN p_id_anggota INT)
BEGIN
  SELECT id_peminjaman, judul, penulis, tanggal_pinjam, tanggal_jatuh_tempo, status_aktual,
         DATEDIFF(tanggal_jatuh_tempo, fn_hari_ini()) AS sisa_hari,
         hari_terlambat_berjalan * fn_atur('tarif_denda_per_hari') AS perkiraan_denda
  FROM v_riwayat_transaksi
  WHERE id_anggota = p_id_anggota AND status_aktual <> 'dikembalikan'
  ORDER BY tanggal_jatuh_tempo;
END$$

-- UC-14: rincian dan rekap laporan peminjaman (dua prosedur, satu result set masing-masing)
CREATE PROCEDURE sp_laporan_peminjaman(IN p_awal DATE, IN p_akhir DATE)
BEGIN
  SELECT id_peminjaman, no_anggota, nama_anggota, judul, tanggal_pinjam,
         tanggal_jatuh_tempo, tanggal_kembali, status_aktual, kondisi_buku,
         hari_terlambat, total_denda, status_denda
  FROM v_riwayat_transaksi
  WHERE tanggal_pinjam BETWEEN p_awal AND p_akhir
  ORDER BY tanggal_pinjam;
END$$

CREATE PROCEDURE sp_rekap_peminjaman(IN p_awal DATE, IN p_akhir DATE)
BEGIN
  SELECT COUNT(*)                                         AS total_transaksi,
         COALESCE(SUM(status_aktual = 'dikembalikan'),0)  AS dikembalikan,
         COALESCE(SUM(status_aktual = 'dipinjam'),0)      AS masih_dipinjam,
         COALESCE(SUM(status_aktual = 'terlambat'),0)     AS terlambat,
         COALESCE(SUM(total_denda),0)                     AS total_denda,
         COALESCE(SUM(CASE WHEN status_denda = 'lunas' THEN total_denda END),0) AS denda_terbayar
  FROM v_riwayat_transaksi
  WHERE tanggal_pinjam BETWEEN p_awal AND p_akhir;
END$$

-- Dijalankan Scheduler Laravel tiap hari 00.05 WIB (aman dipanggil berkali-kali)
CREATE PROCEDURE sp_perbarui_status_harian()
BEGIN
  DECLARE v_hari DATE DEFAULT fn_hari_ini();

  UPDATE peminjaman SET status = 'terlambat'
  WHERE status = 'dipinjam' AND tanggal_jatuh_tempo < v_hari;

  INSERT INTO notifikasi (id_pengguna, jenis, judul, pesan, id_peminjaman, id_buku, created_at)
  SELECT a.id_pengguna, 'pengembalian', 'Pengembalian Jatuh Tempo Besok',
         CONCAT('"', b.judul, '" jatuh tempo besok.'), p.id_peminjaman, p.id_buku, fn_sekarang()
  FROM peminjaman p
  JOIN anggota a ON a.id_anggota = p.id_anggota
  JOIN buku b    ON b.id_buku = p.id_buku
  WHERE p.status = 'dipinjam' AND p.tanggal_jatuh_tempo = v_hari + INTERVAL 1 DAY
    AND NOT EXISTS (SELECT 1 FROM notifikasi n
                     WHERE n.id_peminjaman = p.id_peminjaman
                       AND n.judul = 'Pengembalian Jatuh Tempo Besok');

  INSERT INTO notifikasi (id_pengguna, jenis, judul, pesan, id_peminjaman, id_buku, created_at)
  SELECT a.id_pengguna, 'pengembalian', 'Pengembalian Terlambat',
         CONCAT('"', b.judul, '" melewati jatuh tempo. Denda Rp',
                FORMAT(fn_atur('tarif_denda_per_hari'), 0, 'id_ID'), ' per hari berjalan.'),
         p.id_peminjaman, p.id_buku, fn_sekarang()
  FROM peminjaman p
  JOIN anggota a ON a.id_anggota = p.id_anggota
  JOIN buku b    ON b.id_buku = p.id_buku
  WHERE p.status = 'terlambat'
    AND NOT EXISTS (SELECT 1 FROM notifikasi n
                     WHERE n.id_peminjaman = p.id_peminjaman
                       AND n.judul = 'Pengembalian Terlambat');
END$$

-- Hapus akun anggota yang tidak memverifikasi email dalam N hari (pengaturan
-- hari_hapus_belum_verifikasi). Hanya pendaftaran mandiri tanpa transaksi apa pun.
CREATE PROCEDURE sp_hapus_akun_belum_verifikasi()
BEGIN
  DECLARE v_batas DATETIME;
  DECLARE v_jumlah INT DEFAULT 0;
  SET v_batas = fn_sekarang() - INTERVAL fn_atur('hari_hapus_belum_verifikasi') DAY;

  DROP TEMPORARY TABLE IF EXISTS tmp_hapus;
  CREATE TEMPORARY TABLE tmp_hapus (id_pengguna INT PRIMARY KEY, id_anggota INT);
  INSERT INTO tmp_hapus
  SELECT u.id_pengguna, a.id_anggota
  FROM pengguna u
  JOIN anggota a ON a.id_pengguna = u.id_pengguna
  WHERE u.role = 'anggota' AND u.email_verified_at IS NULL AND u.created_at < v_batas
    AND a.didaftarkan_oleh IS NULL
    AND NOT EXISTS (SELECT 1 FROM peminjaman p WHERE p.id_anggota = a.id_anggota);

  SELECT COUNT(*) INTO v_jumlah FROM tmp_hapus;
  DELETE a FROM anggota a JOIN tmp_hapus t ON t.id_anggota = a.id_anggota;
  DELETE u FROM pengguna u JOIN tmp_hapus t ON t.id_pengguna = u.id_pengguna;
  DROP TEMPORARY TABLE tmp_hapus;

  SELECT v_jumlah AS akun_dihapus;
END$$

DELIMITER ;
