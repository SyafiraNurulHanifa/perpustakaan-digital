-- =====================================================================
--  db_perpustakaan v4 — 02 FUNGSI BANTU + PROSEDUR LOG
--
--  Variabel sesi yang dipakai (diatur middleware Laravel per permintaan):
--    @id_admin       id admin yang sedang login (NULL untuk anggota/tamu)
--    @mode_migrasi   1 hanya di sesi import data lama / seeder
--    @stok_internal  1 saat sistem sendiri mengubah stok (dipakai trigger)
-- =====================================================================

DELIMITER $$

-- Waktu & tanggal WIB, tidak bergantung zona waktu server/hosting
CREATE FUNCTION fn_sekarang() RETURNS DATETIME
NOT DETERMINISTIC NO SQL
RETURN CONVERT_TZ(UTC_TIMESTAMP(), '+00:00', '+07:00')$$

CREATE FUNCTION fn_hari_ini() RETURNS DATE
NOT DETERMINISTIC NO SQL
RETURN DATE(CONVERT_TZ(UTC_TIMESTAMP(), '+00:00', '+07:00'))$$

CREATE FUNCTION fn_migrasi() RETURNS TINYINT
NOT DETERMINISTIC NO SQL
RETURN IF(@mode_migrasi = 1, 1, 0)$$

CREATE FUNCTION fn_atur(p_kunci VARCHAR(50)) RETURNS DECIMAL(12,2)
NOT DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v DECIMAL(12,2);
  SELECT CAST(nilai AS DECIMAL(12,2)) INTO v FROM pengaturan WHERE kunci = p_kunci;
  IF v IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kunci pengaturan tidak ditemukan';
  END IF;
  RETURN v;
END$$

CREATE FUNCTION fn_admin_aktif(p_id INT) RETURNS TINYINT
NOT DETERMINISTIC READS SQL DATA
RETURN EXISTS (SELECT 1 FROM pengguna
                WHERE id_pengguna = p_id AND role = 'admin' AND status = 'aktif')$$

-- 1 jika p_id adalah admin aktif yang SEDANG LOGIN (sama dengan @id_admin),
-- atau sesi sedang dalam mode migrasi. Mencegah transaksi dicatat atas nama admin lain.
CREATE FUNCTION fn_admin_sesuai(p_id INT) RETURNS TINYINT
NOT DETERMINISTIC READS SQL DATA
RETURN fn_migrasi() = 1
    OR (@id_admin IS NOT NULL AND @id_admin = p_id AND fn_admin_aktif(p_id) = 1)$$

CREATE FUNCTION fn_anggota_punya_tanggungan(p_id_anggota INT) RETURNS TINYINT
NOT DETERMINISTIC READS SQL DATA
RETURN EXISTS (SELECT 1 FROM peminjaman
                WHERE id_anggota = p_id_anggota AND status <> 'dikembalikan')
    OR EXISTS (SELECT 1 FROM pengembalian k JOIN peminjaman p ON p.id_peminjaman = k.id_peminjaman
                WHERE p.id_anggota = p_id_anggota AND k.status_denda = 'belum_lunas')$$

-- Catat tindakan admin. Dipanggil oleh trigger dan prosedur.
-- Tanpa admin yang login -> tindakan DITOLAK (kecuali mode migrasi tanpa admin).
CREATE PROCEDURE sp_catat_log(IN p_tindakan VARCHAR(50), IN p_tabel VARCHAR(50),
                              IN p_id VARCHAR(50), IN p_detail VARCHAR(500))
BEGIN
  IF fn_migrasi() = 1 AND @id_admin IS NULL THEN
    SET @log_dilewati = 1;
  ELSEIF @id_admin IS NULL OR fn_admin_aktif(@id_admin) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tindakan ini hanya dapat dilakukan admin yang sedang login';
  ELSE
    INSERT INTO log_admin (id_admin, tindakan, tabel_target, id_target, detail, waktu)
    VALUES (@id_admin, p_tindakan, p_tabel, p_id, LEFT(p_detail, 500), fn_sekarang());
  END IF;
END$$

DELIMITER ;
