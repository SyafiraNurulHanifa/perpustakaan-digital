-- =====================================================================
--  fitur_tambahan_figma.sql  —  OPSIONAL, versi 4
--  Fitur yang hanya muncul di rancangan Figma (Gambar 4.19, 4.23) dan
--  TIDAK ada di KF, Use Case, maupun Kamus Data. Jalankan setelah
--  php artisan migrate HANYA jika tim memutuskan membangunnya:
--    buat migration baru yang memanggil App\Support\SqlFile::run(
--      database_path('sql/opsional/fitur_tambahan_figma.sql'));
--  Tidak ada objek inti yang bergantung pada file ini.
-- =====================================================================

-- Menu "Buku Favorit" (Gambar 4.19)
CREATE TABLE buku_favorit (
  id_anggota  INT(11)  NOT NULL COMMENT 'Mengacu ke anggota.id_anggota',
  id_buku     INT(11)  NOT NULL COMMENT 'Mengacu ke buku.id_buku',
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu ditandai favorit',
  PRIMARY KEY (id_anggota, id_buku),
  KEY idx_fav_buku (id_buku),
  CONSTRAINT fk_fav_anggota FOREIGN KEY (id_anggota)
    REFERENCES anggota (id_anggota) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_fav_buku FOREIGN KEY (id_buku)
    REFERENCES buku (id_buku) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Buku yang ditandai favorit oleh anggota';

-- Rating bintang di panel Detail Buku (Gambar 4.19)
CREATE TABLE ulasan (
  id_ulasan   INT(11)    NOT NULL AUTO_INCREMENT COMMENT 'ID unik ulasan',
  id_anggota  INT(11)    NOT NULL COMMENT 'Mengacu ke anggota.id_anggota',
  id_buku     INT(11)    NOT NULL COMMENT 'Mengacu ke buku.id_buku',
  rating      TINYINT(1) NOT NULL COMMENT 'Nilai 1 sampai 5',
  komentar    TEXT       NULL COMMENT 'Komentar anggota',
  created_at  DATETIME   NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu ulasan dibuat',
  PRIMARY KEY (id_ulasan),
  UNIQUE KEY uq_ulasan_anggota_buku (id_anggota, id_buku),
  KEY idx_ulasan_buku (id_buku),
  CONSTRAINT fk_ulasan_anggota FOREIGN KEY (id_anggota)
    REFERENCES anggota (id_anggota) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_ulasan_buku FOREIGN KEY (id_buku)
    REFERENCES buku (id_buku) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT ck_ulasan_rating CHECK (rating BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Rating dan komentar anggota terhadap buku';

-- Halaman Langganan (Gambar 4.23). Catatan: Tabel 4.24 no. 11 hanya menguji
-- tampilnya ajakan berlangganan, jadi tabel ini baru perlu jika email benar-benar disimpan.
CREATE TABLE langganan (
  id_langganan   INT(11)      NOT NULL AUTO_INCREMENT COMMENT 'ID unik langganan',
  email          VARCHAR(100) NOT NULL COMMENT 'Email pelanggan',
  id_pengguna    INT(11)      NULL COMMENT 'Akun terkait bila ada',
  status         ENUM('aktif','berhenti') NOT NULL DEFAULT 'aktif' COMMENT 'Status langganan',
  token_berhenti CHAR(32)     NOT NULL COMMENT 'Token link berhenti berlangganan (bin2hex(random_bytes(16)))',
  created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu berlangganan',
  PRIMARY KEY (id_langganan),
  UNIQUE KEY uq_langganan_email (email),
  UNIQUE KEY uq_langganan_token (token_berhenti),
  CONSTRAINT fk_langganan_pengguna FOREIGN KEY (id_pengguna)
    REFERENCES pengguna (id_pengguna) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Email pengunjung yang berlangganan kabar buku baru';

CREATE OR REPLACE VIEW v_rating_buku AS
SELECT id_buku, ROUND(AVG(rating),1) AS rata_rating, COUNT(*) AS jumlah_ulasan
FROM ulasan GROUP BY id_buku;

DELIMITER $$

-- Ulasan hanya dari anggota yang pernah meminjam dan mengembalikan buku tersebut
CREATE TRIGGER trg_ulasan_bi BEFORE INSERT ON ulasan
FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM peminjaman
                  WHERE id_anggota = NEW.id_anggota AND id_buku = NEW.id_buku
                    AND status = 'dikembalikan') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ulasan hanya dapat diberikan setelah meminjam buku ini';
  END IF;
END$$

-- Buku kembali tersedia (0 -> >0): beri tahu anggota yang memfavoritkannya
CREATE TRIGGER trg_buku_au_favorit AFTER UPDATE ON buku
FOR EACH ROW
BEGIN
  IF OLD.stok_tersedia = 0 AND NEW.stok_tersedia > 0 THEN
    INSERT INTO notifikasi (id_pengguna, jenis, judul, pesan, id_buku, created_at)
    SELECT a.id_pengguna, 'info', 'Buku Favorit Sudah Tersedia',
           CONCAT('"', NEW.judul, '" kini bisa dipinjam.'), NEW.id_buku, fn_sekarang()
    FROM buku_favorit f
    JOIN anggota a ON a.id_anggota = f.id_anggota
    WHERE f.id_buku = NEW.id_buku;
  END IF;
END$$

DELIMITER ;
