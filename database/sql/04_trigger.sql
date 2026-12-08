-- =====================================================================
--  db_perpustakaan v4 — 04 TRIGGER (aturan bisnis + log admin)
-- =====================================================================

DELIMITER $$

-- ============================ pengguna ============================
CREATE TRIGGER trg_pengguna_bi BEFORE INSERT ON pengguna
FOR EACH ROW
BEGIN
  SET NEW.email      = LOWER(TRIM(NEW.email));
  SET NEW.username   = LOWER(TRIM(NEW.username));
  SET NEW.nama       = TRIM(NEW.nama);
  SET NEW.email_baru = NULLIF(LOWER(TRIM(NEW.email_baru)), '');

  -- KF-17: membuat akun admin hanya oleh admin yang login
  IF NEW.role = 'admin' THEN
    CALL sp_catat_log('buat_admin', 'pengguna', NEW.username, CONCAT('Akun admin baru: ', NEW.nama));
  END IF;
  -- Persetujuan data pribadi wajib untuk anggota (kecuali migrasi data lama)
  IF NEW.role = 'anggota' AND NEW.setuju_ketentuan_pada IS NULL AND fn_migrasi() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Anggota wajib menyetujui ketentuan dan pengolahan data pribadi';
  END IF;
END$$

CREATE TRIGGER trg_pengguna_bu BEFORE UPDATE ON pengguna
FOR EACH ROW
BEGIN
  DECLARE v_id_anggota INT;
  SET NEW.email      = LOWER(TRIM(NEW.email));
  SET NEW.username   = LOWER(TRIM(NEW.username));
  SET NEW.nama       = TRIM(NEW.nama);
  SET NEW.email_baru = NULLIF(LOWER(TRIM(NEW.email_baru)), '');

  SELECT id_anggota INTO v_id_anggota FROM anggota WHERE id_pengguna = NEW.id_pengguna;

  -- Persetujuan yang sudah tercatat tidak bisa dihapus
  IF OLD.setuju_ketentuan_pada IS NOT NULL AND NEW.setuju_ketentuan_pada IS NULL THEN
    SET NEW.setuju_ketentuan_pada = OLD.setuju_ketentuan_pada;
  END IF;

  -- Email hanya berganti lewat verifikasi (sp_konfirmasi_email_baru)
  IF NEW.email <> OLD.email AND @konfirmasi_email IS NULL AND fn_migrasi() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email hanya dapat diganti melalui verifikasi email baru';
  END IF;
  IF NEW.email_baru IS NOT NULL AND NOT (NEW.email_baru <=> OLD.email_baru)
     AND EXISTS (SELECT 1 FROM pengguna WHERE email = NEW.email_baru AND id_pengguna <> NEW.id_pengguna) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email sudah dipakai akun lain';
  END IF;

  -- Password diganti sendiri oleh pengguna -> kewajiban ganti password selesai
  IF NEW.password <> OLD.password AND @reset_oleh_admin IS NULL THEN
    SET NEW.wajib_ganti_password = 0;
  END IF;

  -- Keputusan 12: satu akun satu peran
  IF NEW.role <> OLD.role THEN
    IF NEW.role = 'admin' AND v_id_anggota IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Akun anggota tidak dapat dijadikan admin; buat akun admin terpisah';
    END IF;
    CALL sp_catat_log('ubah_peran', 'pengguna', NEW.id_pengguna, CONCAT(OLD.role, ' -> ', NEW.role));
  END IF;

  -- Keputusan 13 + KF-17: ubah status akun hanya oleh admin, tidak boleh bila masih bertanggungan
  IF NEW.status <> OLD.status THEN
    IF NEW.status = 'nonaktif' AND v_id_anggota IS NOT NULL
       AND fn_anggota_punya_tanggungan(v_id_anggota) = 1 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Anggota masih memegang buku atau punya denda; gunakan status diblokir';
    END IF;
    CALL sp_catat_log('ubah_status_akun', 'pengguna', NEW.id_pengguna, CONCAT(OLD.status, ' -> ', NEW.status));
  END IF;
END$$

-- ============================ anggota ============================
CREATE TRIGGER trg_anggota_bi BEFORE INSERT ON anggota
FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pengguna WHERE id_pengguna = NEW.id_pengguna AND role = 'anggota') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data anggota hanya untuk akun berperan anggota';
  END IF;
  IF NEW.tanggal_daftar IS NULL THEN
    SET NEW.tanggal_daftar = fn_hari_ini();
  END IF;
  IF NEW.didaftarkan_oleh IS NOT NULL THEN
    IF fn_admin_sesuai(NEW.didaftarkan_oleh) = 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pendaftar harus admin yang sedang login';
    END IF;
    CALL sp_catat_log('daftarkan_anggota', 'anggota', NEW.id_pengguna, 'Didaftarkan di meja layanan');
  END IF;
END$$

CREATE TRIGGER trg_anggota_bu BEFORE UPDATE ON anggota
FOR EACH ROW
BEGIN
  IF NEW.id_pengguna <> OLD.id_pengguna OR NOT (NEW.didaftarkan_oleh <=> OLD.didaftarkan_oleh) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pemilik dan pendaftar data anggota tidak dapat diubah';
  END IF;
  IF NEW.no_anggota <> OLD.no_anggota AND OLD.no_anggota NOT LIKE 'TMP-%' AND fn_migrasi() = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Nomor anggota tidak dapat diubah';
  END IF;
  IF NEW.tanggal_daftar IS NULL THEN
    SET NEW.tanggal_daftar = OLD.tanggal_daftar;
  END IF;
  IF NEW.status_keanggotaan <> OLD.status_keanggotaan THEN
    IF NEW.status_keanggotaan = 'nonaktif' AND fn_anggota_punya_tanggungan(OLD.id_anggota) = 1 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Anggota masih memegang buku atau punya denda; gunakan status diblokir';
    END IF;
    CALL sp_catat_log('ubah_status_anggota', 'anggota', OLD.id_anggota,
                      CONCAT(OLD.status_keanggotaan, ' -> ', NEW.status_keanggotaan));
  END IF;
END$$

-- ============================ kategori ============================
CREATE TRIGGER trg_kategori_ai AFTER INSERT ON kategori
FOR EACH ROW CALL sp_catat_log('tambah_kategori', 'kategori', NEW.id_kategori, NEW.nama_kategori)$$

CREATE TRIGGER trg_kategori_au AFTER UPDATE ON kategori
FOR EACH ROW
BEGIN
  IF NOT (OLD.nama_kategori <=> NEW.nama_kategori) OR NOT (OLD.deskripsi <=> NEW.deskripsi) THEN
    CALL sp_catat_log('ubah_kategori', 'kategori', NEW.id_kategori,
                      CONCAT(OLD.nama_kategori, ' -> ', NEW.nama_kategori));
  END IF;
END$$

CREATE TRIGGER trg_kategori_ad AFTER DELETE ON kategori
FOR EACH ROW CALL sp_catat_log('hapus_kategori', 'kategori', OLD.id_kategori, OLD.nama_kategori)$$

-- ============================ buku ============================
CREATE TRIGGER trg_buku_bi BEFORE INSERT ON buku
FOR EACH ROW
BEGIN
  SET NEW.judul   = TRIM(NEW.judul);
  SET NEW.penulis = TRIM(REGEXP_REPLACE(NEW.penulis, '[[:space:]]+', ' '));
  SET NEW.isbn    = NULLIF(REPLACE(REPLACE(TRIM(NEW.isbn), '-', ''), ' ', ''), '');
  SET NEW.stok_rusak    = 0;
  SET NEW.stok_tersedia = NEW.jumlah_stok;
END$$

CREATE TRIGGER trg_buku_ai AFTER INSERT ON buku
FOR EACH ROW CALL sp_catat_log('tambah_buku', 'buku', NEW.id_buku,
                               CONCAT(NEW.judul, ' (', NEW.jumlah_stok, ' eksemplar, sumber ', NEW.sumber_data, ')'))$$

CREATE TRIGGER trg_buku_bu BEFORE UPDATE ON buku
FOR EACH ROW
BEGIN
  DECLARE v_dipinjam INT;
  SET NEW.judul   = TRIM(NEW.judul);
  SET NEW.penulis = TRIM(REGEXP_REPLACE(NEW.penulis, '[[:space:]]+', ' '));
  SET NEW.isbn    = NULLIF(REPLACE(REPLACE(TRIM(NEW.isbn), '-', ''), ' ', ''), '');

  IF @stok_internal IS NULL THEN
    IF NEW.stok_tersedia <> OLD.stok_tersedia OR NEW.stok_rusak <> OLD.stok_rusak THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Stok tersedia dan stok rusak dikelola sistem; ubah jumlah_stok saja';
    END IF;
    IF NEW.jumlah_stok <> OLD.jumlah_stok THEN
      SET v_dipinjam = OLD.jumlah_stok - OLD.stok_tersedia - OLD.stok_rusak;
      IF NEW.jumlah_stok < v_dipinjam + OLD.stok_rusak THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Jumlah stok tidak boleh lebih kecil dari eksemplar yang dipinjam dan rusak';
      END IF;
      SET NEW.stok_tersedia = NEW.jumlah_stok - v_dipinjam - OLD.stok_rusak;
    END IF;
  END IF;
END$$

-- Perubahan oleh admin dicatat; perubahan stok oleh transaksi tidak (sudah tercatat di transaksinya)
CREATE TRIGGER trg_buku_au AFTER UPDATE ON buku
FOR EACH ROW
BEGIN
  DECLARE v_detail VARCHAR(500);
  IF @stok_internal IS NULL THEN
    SET v_detail = CONCAT_WS('; ',
      IF(NOT (OLD.judul <=> NEW.judul), CONCAT('judul: ', OLD.judul, ' -> ', NEW.judul), NULL),
      IF(NOT (OLD.jumlah_stok <=> NEW.jumlah_stok), CONCAT('jumlah_stok: ', OLD.jumlah_stok, ' -> ', NEW.jumlah_stok), NULL),
      IF(NOT (OLD.id_kategori <=> NEW.id_kategori), CONCAT('id_kategori: ', OLD.id_kategori, ' -> ', NEW.id_kategori), NULL),
      IF(NOT (OLD.lokasi_rak <=> NEW.lokasi_rak), CONCAT('lokasi_rak: ', IFNULL(OLD.lokasi_rak,'-'), ' -> ', IFNULL(NEW.lokasi_rak,'-')), NULL),
      IF(NOT (OLD.harga_buku <=> NEW.harga_buku), CONCAT('harga_buku: ', IFNULL(OLD.harga_buku,'-'), ' -> ', IFNULL(NEW.harga_buku,'-')), NULL),
      IF(NOT (OLD.isbn <=> NEW.isbn), CONCAT('isbn: ', IFNULL(OLD.isbn,'-'), ' -> ', IFNULL(NEW.isbn,'-')), NULL),
      IF(NOT (OLD.penulis <=> NEW.penulis) OR NOT (OLD.penerbit <=> NEW.penerbit)
         OR NOT (OLD.tahun_terbit <=> NEW.tahun_terbit) OR NOT (OLD.sinopsis <=> NEW.sinopsis)
         OR NOT (OLD.cover <=> NEW.cover), 'data bibliografis lain diubah', NULL));
    IF v_detail <> '' THEN
      CALL sp_catat_log('ubah_buku', 'buku', NEW.id_buku, v_detail);
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_buku_ad AFTER DELETE ON buku
FOR EACH ROW CALL sp_catat_log('hapus_buku', 'buku', OLD.id_buku, OLD.judul)$$

-- ============================ pengaturan ============================
CREATE TRIGGER trg_pengaturan_ai AFTER INSERT ON pengaturan
FOR EACH ROW CALL sp_catat_log('tambah_pengaturan', 'pengaturan', NEW.kunci, NEW.nilai)$$

CREATE TRIGGER trg_pengaturan_au AFTER UPDATE ON pengaturan
FOR EACH ROW
BEGIN
  IF NOT (OLD.nilai <=> NEW.nilai) THEN
    CALL sp_catat_log('ubah_pengaturan', 'pengaturan', NEW.kunci, CONCAT(OLD.nilai, ' -> ', NEW.nilai));
  END IF;
END$$

CREATE TRIGGER trg_pengaturan_bd BEFORE DELETE ON pengaturan
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pengaturan tidak dapat dihapus, hanya diubah nilainya';
END$$

-- ============================ peminjaman ============================
CREATE TRIGGER trg_peminjaman_bi BEFORE INSERT ON peminjaman
FOR EACH ROW
BEGIN
  DECLARE v_status_agt  VARCHAR(20);
  DECLARE v_status_akun VARCHAR(20);
  DECLARE v_stok        INT;
  DECLARE v_aktif       INT;
  DECLARE v_mig         TINYINT DEFAULT fn_migrasi();

  IF fn_admin_sesuai(NEW.id_admin) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pencatat harus admin aktif yang sedang login';
  END IF;

  SELECT a.status_keanggotaan, u.status INTO v_status_agt, v_status_akun
  FROM anggota a JOIN pengguna u ON u.id_pengguna = a.id_pengguna
  WHERE a.id_anggota = NEW.id_anggota;
  IF v_status_agt IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Anggota tidak ditemukan';
  END IF;
  IF v_mig = 0 AND (v_status_agt <> 'aktif' OR v_status_akun <> 'aktif') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Keanggotaan tidak aktif atau diblokir';
  END IF;

  IF v_mig = 0 THEN
    IF NEW.tanggal_pinjam IS NOT NULL AND NEW.tanggal_pinjam <> fn_hari_ini() THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tanggal pinjam harus hari ini';
    END IF;
    IF NEW.tanggal_jatuh_tempo IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tanggal jatuh tempo ditetapkan sistem';
    END IF;
    SET NEW.tanggal_pinjam = fn_hari_ini();
  ELSE
    IF NEW.tanggal_pinjam IS NULL OR NEW.tanggal_pinjam > fn_hari_ini() THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Migrasi: tanggal pinjam wajib diisi dan tidak boleh di masa depan';
    END IF;
  END IF;
  IF NEW.tanggal_jatuh_tempo IS NULL THEN
    SET NEW.tanggal_jatuh_tempo = DATE_ADD(NEW.tanggal_pinjam, INTERVAL fn_atur('lama_pinjam_hari') DAY);
  END IF;

  SELECT stok_tersedia INTO v_stok FROM buku WHERE id_buku = NEW.id_buku FOR UPDATE;
  IF v_stok IS NULL OR v_stok < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stok buku tidak tersedia';
  END IF;

  IF v_mig = 0 THEN
    SELECT COUNT(*) INTO v_aktif FROM peminjaman
     WHERE id_anggota = NEW.id_anggota AND status <> 'dikembalikan';
    IF v_aktif >= fn_atur('maks_pinjam_aktif') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Batas jumlah pinjaman aktif tercapai';
    END IF;
    IF EXISTS (SELECT 1 FROM peminjaman
                WHERE id_anggota = NEW.id_anggota AND id_buku = NEW.id_buku
                  AND status <> 'dikembalikan') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Anggota masih meminjam judul buku yang sama';
    END IF;
    IF fn_atur('blokir_jika_terlambat') = 1 AND EXISTS (
         SELECT 1 FROM peminjaman
          WHERE id_anggota = NEW.id_anggota AND status <> 'dikembalikan'
            AND tanggal_jatuh_tempo < fn_hari_ini()) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Anggota masih memiliki pinjaman yang terlambat';
    END IF;
    IF fn_atur('blokir_jika_ada_denda') = 1 AND EXISTS (
         SELECT 1 FROM pengembalian k JOIN peminjaman p ON p.id_peminjaman = k.id_peminjaman
          WHERE p.id_anggota = NEW.id_anggota AND k.status_denda = 'belum_lunas') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Anggota masih memiliki denda belum lunas';
    END IF;
  END IF;

  SET NEW.status = IF(NEW.tanggal_jatuh_tempo < fn_hari_ini(), 'terlambat', 'dipinjam');
END$$

CREATE TRIGGER trg_peminjaman_ai AFTER INSERT ON peminjaman
FOR EACH ROW
BEGIN
  SET @stok_internal = 1;
  UPDATE buku SET stok_tersedia = stok_tersedia - 1 WHERE id_buku = NEW.id_buku;
  SET @stok_internal = NULL;

  INSERT INTO aktivitas_pengguna (id_anggota, id_buku, jenis_aktivitas, waktu)
  VALUES (NEW.id_anggota, NEW.id_buku, 'pinjam', fn_sekarang());

  IF fn_migrasi() = 0 THEN
    INSERT INTO notifikasi (id_pengguna, jenis, judul, pesan, id_peminjaman, id_buku, created_at)
    SELECT a.id_pengguna, 'peminjaman', 'Peminjaman Berhasil',
           CONCAT('"', b.judul, '" wajib dikembalikan paling lambat ',
                  DATE_FORMAT(NEW.tanggal_jatuh_tempo, '%d-%m-%Y'), '.'),
           NEW.id_peminjaman, NEW.id_buku, fn_sekarang()
    FROM anggota a, buku b
    WHERE a.id_anggota = NEW.id_anggota AND b.id_buku = NEW.id_buku;
  END IF;
END$$

CREATE TRIGGER trg_peminjaman_bu BEFORE UPDATE ON peminjaman
FOR EACH ROW
BEGIN
  IF NEW.id_anggota <> OLD.id_anggota OR NEW.id_buku <> OLD.id_buku
     OR NEW.id_admin <> OLD.id_admin OR NEW.tanggal_pinjam <> OLD.tanggal_pinjam
     OR NEW.tanggal_jatuh_tempo <> OLD.tanggal_jatuh_tempo THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Data peminjaman tidak dapat diubah; batalkan di hari yang sama lalu catat ulang';
  END IF;
  IF NEW.status <> OLD.status THEN
    IF OLD.status = 'dikembalikan' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Peminjaman yang sudah dikembalikan tidak dapat dibuka kembali';
    END IF;
    IF NEW.status = 'dikembalikan'
       AND NOT EXISTS (SELECT 1 FROM pengembalian WHERE id_peminjaman = OLD.id_peminjaman) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status dikembalikan hanya melalui pencatatan pengembalian';
    END IF;
    IF NEW.status = 'terlambat' AND OLD.tanggal_jatuh_tempo >= fn_hari_ini() THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Peminjaman belum melewati jatuh tempo';
    END IF;
    IF NEW.status = 'dipinjam' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status terlambat tidak dapat dikembalikan ke dipinjam';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_peminjaman_bd BEFORE DELETE ON peminjaman
FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM pengembalian WHERE id_peminjaman = OLD.id_peminjaman) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaksi yang sudah dikembalikan tidak dapat dihapus';
  END IF;
  IF fn_migrasi() = 0 AND OLD.tanggal_pinjam <> fn_hari_ini() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Peminjaman hanya dapat dibatalkan pada hari yang sama';
  END IF;
  CALL sp_catat_log('batal_peminjaman', 'peminjaman', OLD.id_peminjaman,
                    CONCAT('anggota ', OLD.id_anggota, ', buku ', OLD.id_buku));
  -- dihapus di sini karena FK SET NULL berjalan sebelum trigger AFTER DELETE
  DELETE FROM notifikasi WHERE id_peminjaman = OLD.id_peminjaman;
END$$

CREATE TRIGGER trg_peminjaman_ad AFTER DELETE ON peminjaman
FOR EACH ROW
BEGIN
  SET @stok_internal = 1;
  UPDATE buku SET stok_tersedia = stok_tersedia + 1 WHERE id_buku = OLD.id_buku;
  SET @stok_internal = NULL;
  DELETE FROM aktivitas_pengguna
   WHERE id_anggota = OLD.id_anggota AND id_buku = OLD.id_buku
     AND jenis_aktivitas = 'pinjam' AND DATE(waktu) = OLD.tanggal_pinjam
   LIMIT 1;
END$$

-- ============================ pengembalian ============================
CREATE TRIGGER trg_pengembalian_bi BEFORE INSERT ON pengembalian
FOR EACH ROW
BEGIN
  DECLARE v_pinjam DATE;
  DECLARE v_tempo  DATE;
  DECLARE v_status VARCHAR(20);
  DECLARE v_harga  DECIMAL(10,2);

  IF fn_admin_sesuai(NEW.id_admin) = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pencatat harus admin aktif yang sedang login';
  END IF;

  SELECT p.tanggal_pinjam, p.tanggal_jatuh_tempo, p.status, b.harga_buku
    INTO v_pinjam, v_tempo, v_status, v_harga
  FROM peminjaman p JOIN buku b ON b.id_buku = p.id_buku
  WHERE p.id_peminjaman = NEW.id_peminjaman FOR UPDATE;
  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data peminjaman tidak ditemukan';
  END IF;
  IF v_status = 'dikembalikan' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Buku pada transaksi ini sudah dikembalikan';
  END IF;

  IF fn_migrasi() = 0 THEN
    IF NEW.tanggal_kembali IS NOT NULL AND NEW.tanggal_kembali <> fn_hari_ini() THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tanggal kembali harus hari ini';
    END IF;
    SET NEW.tanggal_kembali = fn_hari_ini();
  ELSEIF NEW.tanggal_kembali IS NULL OR NEW.tanggal_kembali < v_pinjam
         OR NEW.tanggal_kembali > fn_hari_ini() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Migrasi: tanggal kembali harus di antara tanggal pinjam dan hari ini';
  END IF;

  SET NEW.hari_terlambat = GREATEST(DATEDIFF(NEW.tanggal_kembali, v_tempo), 0);
  -- Migrasi: nominal denda lama boleh dibawa apa adanya (tidak dihitung ulang)
  IF fn_migrasi() = 0 OR (NEW.denda = 0 AND NEW.denda_kondisi = 0) THEN
    SET NEW.denda         = NEW.hari_terlambat * fn_atur('tarif_denda_per_hari');
    SET NEW.denda_kondisi = CASE NEW.kondisi_buku
                              WHEN 'rusak'  THEN fn_atur('denda_buku_rusak')
                              WHEN 'hilang' THEN COALESCE(v_harga, fn_atur('denda_buku_hilang'))
                              ELSE 0 END;
  END IF;
  IF fn_migrasi() = 0 OR NEW.status_denda <> 'lunas' THEN
    SET NEW.status_denda   = IF(NEW.denda + NEW.denda_kondisi > 0, 'belum_lunas', 'tidak_ada');
    SET NEW.tanggal_lunas  = NULL;
    SET NEW.id_admin_lunas = NULL;
  END IF;
END$$

CREATE TRIGGER trg_pengembalian_ai AFTER INSERT ON pengembalian
FOR EACH ROW
BEGIN
  DECLARE v_buku     INT;
  DECLARE v_pengguna INT;
  DECLARE v_judul    VARCHAR(200);

  SELECT p.id_buku, a.id_pengguna, b.judul INTO v_buku, v_pengguna, v_judul
  FROM peminjaman p
  JOIN anggota a ON a.id_anggota = p.id_anggota
  JOIN buku b    ON b.id_buku = p.id_buku
  WHERE p.id_peminjaman = NEW.id_peminjaman;

  UPDATE peminjaman SET status = 'dikembalikan' WHERE id_peminjaman = NEW.id_peminjaman;

  SET @stok_internal = 1;
  CASE NEW.kondisi_buku
    WHEN 'baik'   THEN UPDATE buku SET stok_tersedia = stok_tersedia + 1 WHERE id_buku = v_buku;
    WHEN 'rusak'  THEN UPDATE buku SET stok_rusak = stok_rusak + 1 WHERE id_buku = v_buku;
    WHEN 'hilang' THEN UPDATE buku SET jumlah_stok = jumlah_stok - 1 WHERE id_buku = v_buku;
  END CASE;
  SET @stok_internal = NULL;

  IF fn_migrasi() = 0 THEN
    INSERT INTO notifikasi (id_pengguna, jenis, judul, pesan, id_peminjaman, id_buku, created_at)
    VALUES (v_pengguna, 'pengembalian', 'Pengembalian Tercatat',
            CONCAT('"', v_judul, '" telah dikembalikan dalam kondisi ', NEW.kondisi_buku, '.'),
            NEW.id_peminjaman, v_buku, fn_sekarang());
    IF NEW.denda + NEW.denda_kondisi > 0 THEN
      INSERT INTO notifikasi (id_pengguna, jenis, judul, pesan, id_peminjaman, id_buku, created_at)
      VALUES (v_pengguna, 'denda', 'Denda Perlu Dibayar',
              CONCAT('"', v_judul, '": denda Rp', FORMAT(NEW.denda + NEW.denda_kondisi, 0, 'id_ID'),
                     IF(NEW.hari_terlambat > 0, CONCAT(' (terlambat ', NEW.hari_terlambat, ' hari)'), ''),
                     IF(NEW.denda_kondisi > 0, CONCAT(' (buku ', NEW.kondisi_buku, ')'), ''), '.'),
              NEW.id_peminjaman, v_buku, fn_sekarang());
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_pengembalian_bu BEFORE UPDATE ON pengembalian
FOR EACH ROW
BEGIN
  IF NEW.denda <> OLD.denda OR NEW.denda_kondisi <> OLD.denda_kondisi
     OR NEW.hari_terlambat <> OLD.hari_terlambat OR NEW.kondisi_buku <> OLD.kondisi_buku
     OR NEW.id_peminjaman <> OLD.id_peminjaman OR NEW.tanggal_kembali <> OLD.tanggal_kembali
     OR NEW.id_admin <> OLD.id_admin THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data pengembalian yang sudah dicatat tidak dapat diubah';
  END IF;
  IF OLD.status_denda = 'lunas' AND NEW.status_denda <> 'lunas' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Denda yang sudah lunas tidak dapat dibuka kembali';
  END IF;
  IF OLD.status_denda = 'tidak_ada' AND NEW.status_denda <> 'tidak_ada' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaksi ini tidak memiliki denda';
  END IF;
  IF NEW.status_denda = 'lunas' AND OLD.status_denda <> 'lunas'
     AND (NEW.id_admin_lunas IS NULL OR fn_admin_sesuai(NEW.id_admin_lunas) = 0) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Pelunasan harus dicatat oleh admin aktif yang sedang login';
  END IF;
END$$

CREATE TRIGGER trg_pengembalian_bd BEFORE DELETE ON pengembalian
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Data pengembalian tidak dapat dihapus';
END$$

-- ============================ log_admin ============================
CREATE TRIGGER trg_log_admin_bu BEFORE UPDATE ON log_admin
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Log admin tidak dapat diubah';
END$$

CREATE TRIGGER trg_log_admin_bd BEFORE DELETE ON log_admin
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Log admin tidak dapat dihapus';
END$$

DELIMITER ;
