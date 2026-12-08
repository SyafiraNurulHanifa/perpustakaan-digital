-- =====================================================================
--  db_perpustakaan v4 — 01 TABEL
--  Dijalankan oleh migration 2026_12_01_000100 (atau manual lewat mysql CLI).
--  Tabel Laravel (password_reset_tokens, sessions, cache, jobs) dibuat oleh
--  migration bawaan Laravel, bukan di file ini.
-- =====================================================================

CREATE TABLE pengguna (
  id_pengguna             INT(11)      NOT NULL AUTO_INCREMENT COMMENT 'ID unik pengguna (auto increment)',
  username                VARCHAR(50)  NOT NULL COMMENT 'Nama pengguna untuk login, huruf kecil, tanpa @',
  password                VARCHAR(255) NOT NULL COMMENT 'Kata sandi dalam bentuk hash (bcrypt Laravel)',
  nama                    VARCHAR(100) NOT NULL COMMENT 'Nama lengkap pengguna',
  email                   VARCHAR(100) NOT NULL COMMENT 'Alamat email pengguna, huruf kecil',
  email_verified_at       DATETIME     NULL COMMENT 'Waktu email diverifikasi (WIB); kosong = belum, tidak bisa login',
  email_baru              VARCHAR(100) NULL COMMENT 'Email pengganti yang menunggu verifikasi',
  email_baru_diminta_pada DATETIME     NULL COMMENT 'Waktu penggantian email diminta (WIB)',
  role                    ENUM('admin','anggota') NOT NULL DEFAULT 'anggota' COMMENT 'Peran pengguna: admin, anggota',
  status                  ENUM('aktif','nonaktif') NOT NULL DEFAULT 'aktif' COMMENT 'Status akun: aktif, nonaktif',
  wajib_ganti_password    TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '1 = harus mengganti password setelah login (akun dari petugas/di-reset admin)',
  setuju_ketentuan_pada   DATETIME     NULL COMMENT 'Waktu menyetujui ketentuan & pengolahan data pribadi (wajib untuk anggota)',
  remember_token          VARCHAR(100) NULL COMMENT 'Token "ingat saya" Laravel',
  last_login              DATETIME     NULL COMMENT 'Waktu login berhasil terakhir (WIB)',
  created_at              DATETIME     NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu akun dibuat',
  updated_at              DATETIME     NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Waktu data akun terakhir diubah',
  PRIMARY KEY (id_pengguna),
  UNIQUE KEY uq_pengguna_username (username),
  UNIQUE KEY uq_pengguna_email (email),
  KEY idx_pengguna_verifikasi (role, email_verified_at, created_at),
  CONSTRAINT ck_pengguna_username CHECK (username NOT LIKE '%@%' AND CHAR_LENGTH(username) >= 3),
  CONSTRAINT ck_pengguna_email CHECK (email LIKE '_%@_%._%'),
  CONSTRAINT ck_pengguna_email_baru CHECK (email_baru IS NULL OR (email_baru LIKE '_%@_%._%' AND email_baru <> email))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Menyimpan data akun dan hak akses seluruh pengguna sistem';

CREATE TABLE anggota (
  id_anggota          INT(11)     NOT NULL AUTO_INCREMENT COMMENT 'ID unik anggota (auto increment)',
  id_pengguna         INT(11)     NOT NULL COMMENT 'Mengacu ke pengguna.id_pengguna (role harus anggota)',
  no_anggota          VARCHAR(20) NOT NULL COMMENT 'Nomor kartu anggota digital, format AGT-YYYY-NNNNN',
  jenis_kelamin       ENUM('L','P') NULL COMMENT 'Jenis kelamin: L, P (boleh kosong)',
  alamat              TEXT        NULL COMMENT 'Alamat anggota (boleh kosong)',
  no_telepon          VARCHAR(15) NULL COMMENT 'Nomor telepon anggota (boleh kosong)',
  tanggal_daftar      DATE        NULL COMMENT 'Tanggal anggota terdaftar (diisi otomatis)',
  status_keanggotaan  ENUM('aktif','nonaktif','diblokir') NOT NULL DEFAULT 'aktif' COMMENT 'Status: aktif, nonaktif, diblokir',
  didaftarkan_oleh    INT(11)     NULL COMMENT 'Petugas yang mendaftarkan di meja layanan; kosong = daftar mandiri',
  PRIMARY KEY (id_anggota),
  UNIQUE KEY uq_anggota_pengguna (id_pengguna),
  UNIQUE KEY uq_anggota_no (no_anggota),
  KEY idx_anggota_pendaftar (didaftarkan_oleh),
  CONSTRAINT fk_anggota_pengguna FOREIGN KEY (id_pengguna)
    REFERENCES pengguna (id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_anggota_pendaftar FOREIGN KEY (didaftarkan_oleh)
    REFERENCES pengguna (id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Menyimpan data rinci anggota perpustakaan';

CREATE TABLE kategori (
  id_kategori    INT(11)     NOT NULL AUTO_INCREMENT COMMENT 'ID unik kategori (auto increment)',
  nama_kategori  VARCHAR(50) NOT NULL COMMENT 'Nama kategori buku',
  deskripsi      TEXT        NULL COMMENT 'Penjelasan kategori',
  PRIMARY KEY (id_kategori),
  UNIQUE KEY uq_kategori_nama (nama_kategori)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Menyimpan data kategori koleksi buku';

-- Rumus stok: jumlah_stok = stok_tersedia + stok_rusak + eksemplar sedang dipinjam
CREATE TABLE buku (
  id_buku        INT(11)       NOT NULL AUTO_INCREMENT COMMENT 'ID unik buku (auto increment)',
  id_kategori    INT(11)       NOT NULL COMMENT 'Mengacu ke kategori.id_kategori',
  isbn           VARCHAR(20)   NULL COMMENT 'Nomor ISBN tanpa tanda hubung (boleh kosong)',
  judul          VARCHAR(200)  NOT NULL COMMENT 'Judul buku',
  penulis        VARCHAR(100)  NOT NULL COMMENT 'Nama penulis',
  penerbit       VARCHAR(100)  NULL COMMENT 'Nama penerbit',
  tahun_terbit   YEAR          NULL COMMENT 'Tahun terbit buku',
  jumlah_stok    INT(5)        NOT NULL DEFAULT 0 COMMENT 'Jumlah total eksemplar yang dimiliki',
  stok_tersedia  INT(5)        NOT NULL DEFAULT 0 COMMENT 'Jumlah eksemplar yang dapat dipinjam (dikelola sistem)',
  stok_rusak     INT(5)        NOT NULL DEFAULT 0 COMMENT 'Jumlah eksemplar rusak menunggu perbaikan (dikelola sistem)',
  lokasi_rak     VARCHAR(20)   NULL COMMENT 'Kode lokasi rak buku',
  sinopsis       TEXT          NULL COMMENT 'Ringkasan isi buku',
  cover          VARCHAR(255)  NULL COMMENT 'Lokasi berkas sampul di server (storage/app/public/cover/...)',
  harga_buku     DECIMAL(10,2) NULL COMMENT 'Harga buku, dasar denda buku hilang',
  sumber_data    ENUM('manual','google_books','open_library') NOT NULL DEFAULT 'manual' COMMENT 'Asal data bibliografis: manual, google_books, open_library',
  id_sumber      VARCHAR(50)   NULL COMMENT 'ID buku di sumber API (volumeId Google / OLID Open Library)',
  created_at     DATETIME      NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu data buku ditambahkan',
  updated_at     DATETIME      NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Waktu data buku terakhir diubah',
  PRIMARY KEY (id_buku),
  UNIQUE KEY uq_buku_isbn (isbn),
  KEY idx_buku_kategori (id_kategori),
  KEY idx_buku_penulis (penulis),
  FULLTEXT KEY ft_buku_cari (judul, penulis, penerbit),
  CONSTRAINT fk_buku_kategori FOREIGN KEY (id_kategori)
    REFERENCES kategori (id_kategori) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_buku_stok CHECK (jumlah_stok >= 0 AND stok_tersedia >= 0 AND stok_rusak >= 0
                                 AND stok_tersedia + stok_rusak <= jumlah_stok),
  CONSTRAINT ck_buku_harga CHECK (harga_buku IS NULL OR harga_buku >= 0),
  CONSTRAINT ck_buku_sumber CHECK (sumber_data = 'manual' OR id_sumber IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Menyimpan data koleksi buku perpustakaan';

CREATE TABLE peminjaman (
  id_peminjaman        INT(11) NOT NULL AUTO_INCREMENT COMMENT 'ID unik peminjaman (auto increment)',
  id_anggota           INT(11) NOT NULL COMMENT 'Mengacu ke anggota.id_anggota',
  id_buku              INT(11) NOT NULL COMMENT 'Mengacu ke buku.id_buku',
  id_admin             INT(11) NOT NULL COMMENT 'Petugas pencatat, mengacu ke pengguna.id_pengguna',
  tanggal_pinjam       DATE    NULL COMMENT 'Tanggal buku dipinjam (diisi otomatis = hari ini)',
  tanggal_jatuh_tempo  DATE    NULL COMMENT 'Batas pengembalian (diisi otomatis dari pengaturan)',
  status               ENUM('dipinjam','dikembalikan','terlambat') NOT NULL DEFAULT 'dipinjam' COMMENT 'Status: dipinjam, dikembalikan, terlambat',
  created_at           DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu transaksi dicatat',
  PRIMARY KEY (id_peminjaman),
  KEY idx_pinjam_anggota_status (id_anggota, status),
  KEY idx_pinjam_buku (id_buku),
  KEY idx_pinjam_admin (id_admin),
  KEY idx_pinjam_status_tempo (status, tanggal_jatuh_tempo),
  KEY idx_pinjam_tanggal (tanggal_pinjam),
  CONSTRAINT fk_pinjam_anggota FOREIGN KEY (id_anggota)
    REFERENCES anggota (id_anggota) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pinjam_buku FOREIGN KEY (id_buku)
    REFERENCES buku (id_buku) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pinjam_admin FOREIGN KEY (id_admin)
    REFERENCES pengguna (id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_pinjam_tempo CHECK (tanggal_jatuh_tempo IS NULL
                                    OR tanggal_jatuh_tempo >= tanggal_pinjam)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Menyimpan data transaksi peminjaman buku';

CREATE TABLE pengembalian (
  id_pengembalian  INT(11)       NOT NULL AUTO_INCREMENT COMMENT 'ID unik pengembalian (auto increment)',
  id_peminjaman    INT(11)       NOT NULL COMMENT 'Mengacu ke peminjaman.id_peminjaman',
  id_admin         INT(11)       NOT NULL COMMENT 'Petugas pencatat, mengacu ke pengguna.id_pengguna',
  tanggal_kembali  DATE          NULL COMMENT 'Tanggal buku dikembalikan (diisi otomatis = hari ini)',
  hari_terlambat   INT(3)        NOT NULL DEFAULT 0 COMMENT 'Jumlah hari keterlambatan (dihitung sistem)',
  denda            DECIMAL(10,2) NOT NULL DEFAULT 0 COMMENT 'Hari terlambat x tarif denda per hari (dihitung sistem)',
  kondisi_buku     ENUM('baik','rusak','hilang') NOT NULL DEFAULT 'baik' COMMENT 'Kondisi: baik, rusak, hilang',
  denda_kondisi    DECIMAL(10,2) NOT NULL DEFAULT 0 COMMENT 'Denda buku rusak/hilang (dihitung sistem)',
  status_denda     ENUM('tidak_ada','belum_lunas','lunas') NOT NULL DEFAULT 'tidak_ada' COMMENT 'Status denda: tidak_ada, belum_lunas, lunas',
  tanggal_lunas    DATE          NULL COMMENT 'Tanggal denda dibayar',
  id_admin_lunas   INT(11)       NULL COMMENT 'Petugas penerima pembayaran denda, mengacu ke pengguna.id_pengguna',
  catatan          VARCHAR(255)  NULL COMMENT 'Catatan petugas',
  created_at       DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu pengembalian dicatat',
  PRIMARY KEY (id_pengembalian),
  UNIQUE KEY uq_kembali_peminjaman (id_peminjaman),
  KEY idx_kembali_admin (id_admin),
  KEY idx_kembali_tanggal (tanggal_kembali),
  KEY idx_kembali_status_denda (status_denda),
  CONSTRAINT fk_kembali_peminjaman FOREIGN KEY (id_peminjaman)
    REFERENCES peminjaman (id_peminjaman) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_kembali_admin FOREIGN KEY (id_admin)
    REFERENCES pengguna (id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_kembali_admin_lunas FOREIGN KEY (id_admin_lunas)
    REFERENCES pengguna (id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_kembali_nilai CHECK (hari_terlambat >= 0 AND denda >= 0 AND denda_kondisi >= 0),
  CONSTRAINT ck_kembali_lunas CHECK (status_denda <> 'lunas' OR tanggal_lunas IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Menyimpan data pengembalian buku dan denda';

CREATE TABLE preferensi_anggota (
  id_preferensi  INT(11)  NOT NULL AUTO_INCREMENT COMMENT 'ID unik preferensi (auto increment)',
  id_anggota     INT(11)  NOT NULL COMMENT 'Mengacu ke anggota.id_anggota',
  id_kategori    INT(11)  NOT NULL COMMENT 'Mengacu ke kategori.id_kategori',
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu preferensi disimpan',
  PRIMARY KEY (id_preferensi),
  UNIQUE KEY uq_pref_anggota_kategori (id_anggota, id_kategori),
  KEY idx_pref_kategori (id_kategori),
  CONSTRAINT fk_pref_anggota FOREIGN KEY (id_anggota)
    REFERENCES anggota (id_anggota) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pref_kategori FOREIGN KEY (id_kategori)
    REFERENCES kategori (id_kategori) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Menyimpan kategori bacaan favorit anggota';

CREATE TABLE aktivitas_pengguna (
  id_aktivitas     INT(11)      NOT NULL AUTO_INCREMENT COMMENT 'ID unik aktivitas (auto increment)',
  id_anggota       INT(11)      NOT NULL COMMENT 'Mengacu ke anggota.id_anggota',
  id_buku          INT(11)      NULL COMMENT 'Mengacu ke buku.id_buku (kosong untuk pencarian)',
  jenis_aktivitas  ENUM('lihat','cari','pinjam') NOT NULL COMMENT 'Jenis: lihat, cari, pinjam',
  kata_kunci       VARCHAR(100) NULL COMMENT 'Kata kunci pencarian (jika ada)',
  waktu            DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu aktivitas terjadi',
  PRIMARY KEY (id_aktivitas),
  KEY idx_akt_anggota_waktu (id_anggota, jenis_aktivitas, waktu),
  KEY idx_akt_buku (id_buku),
  CONSTRAINT fk_akt_anggota FOREIGN KEY (id_anggota)
    REFERENCES anggota (id_anggota) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_akt_buku FOREIGN KEY (id_buku)
    REFERENCES buku (id_buku) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Mencatat aktivitas anggota sebagai dasar rekomendasi';

CREATE TABLE pengaturan (
  kunci       VARCHAR(50)  NOT NULL COMMENT 'Nama aturan',
  nilai       VARCHAR(20)  NOT NULL COMMENT 'Nilai aturan (angka)',
  keterangan  VARCHAR(255) NULL COMMENT 'Penjelasan aturan',
  updated_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Waktu aturan terakhir diubah',
  PRIMARY KEY (kunci),
  CONSTRAINT ck_pengaturan_angka CHECK (nilai REGEXP '^[0-9]+(\\.[0-9]+)?$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Menyimpan aturan operasional yang dapat diubah admin';

CREATE TABLE notifikasi (
  id_notifikasi  INT(11)      NOT NULL AUTO_INCREMENT COMMENT 'ID unik notifikasi (auto increment)',
  id_pengguna    INT(11)      NOT NULL COMMENT 'Penerima, mengacu ke pengguna.id_pengguna',
  jenis          ENUM('peminjaman','pengembalian','denda','info') NOT NULL COMMENT 'Jenis: peminjaman, pengembalian, denda, info',
  judul          VARCHAR(100) NOT NULL COMMENT 'Judul pemberitahuan',
  pesan          VARCHAR(255) NOT NULL COMMENT 'Isi pemberitahuan',
  id_peminjaman  INT(11)      NULL COMMENT 'Transaksi terkait, mengacu ke peminjaman.id_peminjaman',
  id_buku        INT(11)      NULL COMMENT 'Buku terkait, mengacu ke buku.id_buku',
  sudah_dibaca   TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '0 = belum dibaca, 1 = sudah dibaca',
  created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'Waktu notifikasi dibuat',
  PRIMARY KEY (id_notifikasi),
  KEY idx_notif_pengguna (id_pengguna, sudah_dibaca, created_at),
  KEY idx_notif_pinjam (id_peminjaman, judul),
  KEY idx_notif_buku (id_buku),
  CONSTRAINT fk_notif_pengguna FOREIGN KEY (id_pengguna)
    REFERENCES pengguna (id_pengguna) ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_notif_pinjam FOREIGN KEY (id_peminjaman)
    REFERENCES peminjaman (id_peminjaman) ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_notif_buku FOREIGN KEY (id_buku)
    REFERENCES buku (id_buku) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Menyimpan pemberitahuan untuk anggota';

-- Jejak tindakan admin (KF-17). Baris log tidak dapat diubah atau dihapus.
CREATE TABLE log_admin (
  id_log        INT(11)      NOT NULL AUTO_INCREMENT COMMENT 'ID unik log (auto increment)',
  id_admin      INT(11)      NOT NULL COMMENT 'Admin pelaku, mengacu ke pengguna.id_pengguna',
  tindakan      VARCHAR(50)  NOT NULL COMMENT 'Jenis tindakan, mis. ubah_buku, reset_password, ubah_pengaturan',
  tabel_target  VARCHAR(50)  NOT NULL COMMENT 'Tabel yang disentuh',
  id_target     VARCHAR(50)  NULL COMMENT 'ID/kunci data yang disentuh',
  detail        VARCHAR(500) NULL COMMENT 'Ringkasan perubahan (nilai lama -> baru)',
  waktu         DATETIME     NOT NULL COMMENT 'Waktu tindakan (WIB)',
  PRIMARY KEY (id_log),
  KEY idx_log_admin_waktu (id_admin, waktu),
  KEY idx_log_target (tabel_target, id_target),
  CONSTRAINT fk_log_admin FOREIGN KEY (id_admin)
    REFERENCES pengguna (id_pengguna) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Mencatat setiap tindakan admin terhadap data master dan akun';
