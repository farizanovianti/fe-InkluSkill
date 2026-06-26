-- ================================================================
-- INKLUSKILL — Database Schema Final
-- Roles user: guru / orang_tua / dinas (semuanya di tabel `users`)
-- Seed password untuk semua akun: 'password'
-- ================================================================

CREATE DATABASE IF NOT EXISTS inkluskill
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;
USE inkluskill;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS log_sistem;
DROP TABLE IF EXISTS notifikasi;
DROP TABLE IF EXISTS pipeline_penyaluran;
DROP TABLE IF EXISTS lowongan_mitra;
DROP TABLE IF EXISTS mitra_industri;
DROP TABLE IF EXISTS pengajuan_ke_dinas;
DROP TABLE IF EXISTS log_latihan_rumah;
DROP TABLE IF EXISTS langkah_modul;
DROP TABLE IF EXISTS modul_ajar;
DROP TABLE IF EXISTS validasi_kompetensi;
DROP TABLE IF EXISTS media_log;
DROP TABLE IF EXISTS log_aktivitas;
DROP TABLE IF EXISTS keterampilan;
DROP TABLE IF EXISTS guru_siswa;
DROP TABLE IF EXISTS siswa_orang_tua;
DROP TABLE IF EXISTS siswa_abk;
DROP TABLE IF EXISTS kategori_disabilitas;
DROP TABLE IF EXISTS sekolah;
DROP TABLE IF EXISTS users;
SET FOREIGN_KEY_CHECKS = 1;

-- ================================================================
-- 1. USERS — guru, orang_tua, dinas. Tidak ada role admin/sekolah.
-- Kolom role-specific: nullable, hanya diisi sesuai role.
-- ================================================================
CREATE TABLE users (
  id_user          INT NOT NULL AUTO_INCREMENT,
  nama_lengkap     VARCHAR(100) NOT NULL,
  email            VARCHAR(150) NOT NULL,
  password_hash    VARCHAR(255) NOT NULL,
  role             ENUM('guru','orang_tua','dinas') NOT NULL,
  status           ENUM('pending','aktif','suspend') NOT NULL DEFAULT 'pending',
  nomor_hp         VARCHAR(20)  NULL,
  foto_profil      VARCHAR(255) NULL,
  id_sekolah       INT NULL,                                   -- hanya untuk role=guru
  kelas_ajar       VARCHAR(50)  NULL,                          -- hanya untuk role=guru
  hubungan_abk     ENUM('orang_tua','wali','saudara') NULL,    -- hanya untuk role=orang_tua
  preferensi_notif ENUM('harian','mingguan','bulanan') NULL DEFAULT 'mingguan',
  channel_notif    VARCHAR(50)  NULL DEFAULT 'app',
  mode_tampilan    ENUM('detail','sederhana') NULL DEFAULT 'detail',
  nip              VARCHAR(20)  NULL,                          -- hanya untuk role=dinas
  unit_kerja       VARCHAR(100) NULL,                          -- hanya untuk role=dinas
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id_user),
  UNIQUE KEY uq_email (email)
) ENGINE=InnoDB;

-- ================================================================
-- 2. SEKOLAH (SLB)
-- ================================================================
CREATE TABLE sekolah (
  id_sekolah         INT NOT NULL AUTO_INCREMENT,
  nama_sekolah       VARCHAR(150) NOT NULL,
  alamat             TEXT NULL,
  kota_kabupaten     VARCHAR(100) NOT NULL,
  provinsi           VARCHAR(100) NULL,
  nomor_telepon      VARCHAR(20)  NULL,
  email_sekolah      VARCHAR(150) NULL,
  status_verifikasi  ENUM('pending','terverifikasi','ditolak') NOT NULL DEFAULT 'pending',
  id_verifikator     INT NULL,                                 -- users(role=dinas)
  catatan_verifikasi TEXT NULL,
  created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_sekolah),
  FOREIGN KEY (id_verifikator) REFERENCES users(id_user) ON DELETE SET NULL
) ENGINE=InnoDB;

ALTER TABLE users ADD CONSTRAINT fk_users_sekolah
  FOREIGN KEY (id_sekolah) REFERENCES sekolah(id_sekolah) ON DELETE SET NULL;

-- ================================================================
-- 3. KATEGORI_DISABILITAS — master untuk dropdown FE DaftarSiswa
-- ================================================================
CREATE TABLE kategori_disabilitas (
  id_kategori  INT NOT NULL AUTO_INCREMENT,
  nama         VARCHAR(50)  NOT NULL,
  deskripsi    VARCHAR(255) NULL,
  status       ENUM('aktif','nonaktif') NOT NULL DEFAULT 'aktif',
  PRIMARY KEY (id_kategori),
  UNIQUE KEY uq_kategori_nama (nama)
) ENGINE=InnoDB;

-- ================================================================
-- 4. SISWA_ABK — data peserta didik ABK
-- kategori_disabilitas disimpan sebagai VARCHAR agar fleksibel + sinkron
-- dengan master kategori_disabilitas (validasi di sisi aplikasi).
-- ================================================================
CREATE TABLE siswa_abk (
  id_siswa             INT NOT NULL AUTO_INCREMENT,
  nama_lengkap         VARCHAR(100) NOT NULL,
  tanggal_lahir        DATE NULL,
  jenis_kelamin        ENUM('L','P') NULL,
  id_sekolah           INT NOT NULL,
  kelas                VARCHAR(50) NULL,
  kategori_disabilitas VARCHAR(50) NULL,                       -- sinkron dgn kategori_disabilitas.nama
  tahun_masuk          YEAR NULL,
  foto                 VARCHAR(255) NULL,
  status               ENUM('aktif','lulus','nonaktif') NOT NULL DEFAULT 'aktif',
  created_at           DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_siswa),
  FOREIGN KEY (id_sekolah) REFERENCES sekolah(id_sekolah) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ================================================================
-- 5. SISWA_ORANG_TUA — pivot anak ↔ orang tua/wali (1 anak bisa >1 wali)
-- id_user = users(role=orang_tua). Dipakai untuk kirim notifikasi
-- pipeline ke orang tua dan untuk endpoint /api/orangtua/anak.
-- ================================================================
CREATE TABLE siswa_orang_tua (
  id         INT NOT NULL AUTO_INCREMENT,
  id_siswa   INT NOT NULL,
  id_user    INT NOT NULL,                                     -- users(role=orang_tua)
  is_primary BOOLEAN NOT NULL DEFAULT TRUE,
  PRIMARY KEY (id),
  UNIQUE KEY uq_siswa_user (id_siswa, id_user),
  FOREIGN KEY (id_siswa) REFERENCES siswa_abk(id_siswa) ON DELETE CASCADE,
  FOREIGN KEY (id_user)  REFERENCES users(id_user)     ON DELETE CASCADE
) ENGINE=InnoDB;

-- ================================================================
-- 6. GURU_SISWA — pivot guru ↔ siswa per tahun ajaran
-- id_guru = users(role=guru). Dipakai untuk endpoint /api/guru/siswa
-- (guru hanya bisa melihat siswa yang ada di relasi ini).
-- ================================================================
CREATE TABLE guru_siswa (
  id           INT NOT NULL AUTO_INCREMENT,
  id_guru      INT NOT NULL,                                   -- users(role=guru)
  id_siswa     INT NOT NULL,
  tahun_ajaran VARCHAR(10) NOT NULL,
  is_aktif     BOOLEAN NOT NULL DEFAULT TRUE,
  PRIMARY KEY (id),
  UNIQUE KEY uq_guru_siswa (id_guru, id_siswa, tahun_ajaran),
  FOREIGN KEY (id_guru)  REFERENCES users(id_user)  ON DELETE CASCADE,
  FOREIGN KEY (id_siswa) REFERENCES siswa_abk(id_siswa) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ================================================================
-- 7. KETERAMPILAN — master keterampilan vokasional
-- ================================================================
CREATE TABLE keterampilan (
  id_keterampilan   INT NOT NULL AUTO_INCREMENT,
  nama_keterampilan VARCHAR(100) NOT NULL,
  kategori          VARCHAR(100) NOT NULL,
  deskripsi         TEXT NULL,
  status            ENUM('aktif','nonaktif') NOT NULL DEFAULT 'aktif',
  created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_keterampilan),
  UNIQUE KEY uq_nama_keterampilan (nama_keterampilan)
) ENGINE=InnoDB;

-- ================================================================
-- 8. LOG_AKTIVITAS — catatan sesi latihan siswa oleh guru
-- ================================================================
CREATE TABLE log_aktivitas (
  id_log          INT NOT NULL AUTO_INCREMENT,
  id_siswa        INT NOT NULL,
  id_guru         INT NOT NULL,                                -- users(role=guru)
  id_keterampilan INT NOT NULL,
  level_tercapai  ENUM('belum','dasar','mahir','ahli') NOT NULL,
  catatan_guru    TEXT NULL,
  tanggal_sesi    DATE NOT NULL,
  status_validasi ENUM('menunggu','tervalidasi','perlu_revisi') NOT NULL DEFAULT 'menunggu',
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_log),
  FOREIGN KEY (id_siswa)        REFERENCES siswa_abk(id_siswa)         ON DELETE CASCADE,
  FOREIGN KEY (id_guru)         REFERENCES users(id_user)              ON DELETE RESTRICT,
  FOREIGN KEY (id_keterampilan) REFERENCES keterampilan(id_keterampilan) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ================================================================
-- 9. MEDIA_LOG — foto/video bukti latihan, lampiran log_aktivitas
-- Dipakai untuk galeri orang tua & profil siswa.
-- ================================================================
CREATE TABLE media_log (
  id_media    INT NOT NULL AUTO_INCREMENT,
  id_log      INT NOT NULL,
  path_file   VARCHAR(255) NOT NULL,
  tipe_file   ENUM('foto','video') NOT NULL,
  caption     TEXT NULL,
  uploaded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_media),
  FOREIGN KEY (id_log) REFERENCES log_aktivitas(id_log) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ================================================================
-- 10. VALIDASI_KOMPETENSI — guru memvalidasi log aktivitas
-- id_validator = users(role=guru). 1 log = 1 validasi.
-- ================================================================
CREATE TABLE validasi_kompetensi (
  id_validasi      INT NOT NULL AUTO_INCREMENT,
  id_log           INT NOT NULL,
  id_validator     INT NOT NULL,                               -- users(role=guru)
  keputusan        ENUM('disetujui','perlu_revisi') NOT NULL,
  catatan_validasi TEXT NULL,
  nilai_rubrik     JSON NULL,
  tanggal_validasi DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_validasi),
  UNIQUE KEY uq_validasi_log (id_log),
  FOREIGN KEY (id_log)       REFERENCES log_aktivitas(id_log) ON DELETE CASCADE,
  FOREIGN KEY (id_validator) REFERENCES users(id_user)        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ================================================================
-- 11. MODUL_AJAR + LANGKAH_MODUL — bahan ajar untuk guru & orangtua
-- ================================================================
CREATE TABLE modul_ajar (
  id_modul           INT NOT NULL AUTO_INCREMENT,
  id_keterampilan    INT NOT NULL,
  judul_modul        VARCHAR(200) NOT NULL,
  tingkat_kesulitan  ENUM('dasar','menengah','lanjut') NOT NULL,
  deskripsi          TEXT NULL,
  relevansi_industri VARCHAR(255) NULL,
  status             ENUM('aktif','nonaktif') NOT NULL DEFAULT 'aktif',
  created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_modul),
  FOREIGN KEY (id_keterampilan) REFERENCES keterampilan(id_keterampilan) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE langkah_modul (
  id_langkah    INT NOT NULL AUTO_INCREMENT,
  id_modul      INT NOT NULL,
  urutan        TINYINT NOT NULL,
  judul_langkah VARCHAR(200) NOT NULL,
  deskripsi     TEXT NULL,
  video_url     VARCHAR(255) NULL,
  tip_guru      TEXT NULL,
  PRIMARY KEY (id_langkah),
  FOREIGN KEY (id_modul) REFERENCES modul_ajar(id_modul) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ================================================================
-- 12. LOG_LATIHAN_RUMAH — orang tua catat latihan anak di rumah
-- Diisi via endpoint POST /api/orangtua/latihan.
-- id_user = users(role=orang_tua).
-- ================================================================
CREATE TABLE log_latihan_rumah (
  id_latihan INT NOT NULL AUTO_INCREMENT,
  id_siswa   INT NOT NULL,
  id_user    INT NOT NULL,                                     -- users(role=orang_tua)
  id_langkah INT NOT NULL,
  path_file  VARCHAR(255) NULL,
  catatan    TEXT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_latihan),
  FOREIGN KEY (id_siswa)   REFERENCES siswa_abk(id_siswa)       ON DELETE CASCADE,
  FOREIGN KEY (id_user)    REFERENCES users(id_user)            ON DELETE CASCADE,
  FOREIGN KEY (id_langkah) REFERENCES langkah_modul(id_langkah) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ================================================================
-- 13. PENGAJUAN_KE_DINAS — guru mengajukan siswa untuk disalurkan
-- ================================================================
CREATE TABLE pengajuan_ke_dinas (
  id_pengajuan      INT NOT NULL AUTO_INCREMENT,
  id_siswa          INT NOT NULL,
  id_guru           INT NOT NULL,                              -- users(role=guru)
  keterangan        TEXT NULL,
  status            ENUM('diajukan','diterima','dikembalikan') NOT NULL DEFAULT 'diajukan',
  catatan_dinas     TEXT NULL,
  id_reviewer       INT NULL,                                  -- users(role=dinas)
  tanggal_pengajuan DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  tanggal_review    DATETIME NULL,
  PRIMARY KEY (id_pengajuan),
  FOREIGN KEY (id_siswa)    REFERENCES siswa_abk(id_siswa) ON DELETE RESTRICT,
  FOREIGN KEY (id_guru)     REFERENCES users(id_user)      ON DELETE RESTRICT,
  FOREIGN KEY (id_reviewer) REFERENCES users(id_user)      ON DELETE SET NULL
) ENGINE=InnoDB;

-- ================================================================
-- 14. MITRA_INDUSTRI + LOWONGAN_MITRA
-- Lowongan menyimpan 1 id_keterampilan utama (kebutuhan banyak skill
-- tidak diperlukan sistem ini — keluhan #7 sudah teratasi).
-- ================================================================
CREATE TABLE mitra_industri (
  id_mitra        INT NOT NULL AUTO_INCREMENT,
  nama_perusahaan VARCHAR(150) NOT NULL,
  bidang_usaha    VARCHAR(100) NULL,
  alamat          TEXT NULL,
  kota_kabupaten  VARCHAR(100) NULL,
  kontak_pic      VARCHAR(100) NULL,
  nomor_telepon   VARCHAR(20)  NULL,
  email           VARCHAR(150) NULL,
  status          ENUM('aktif','nonaktif') NOT NULL DEFAULT 'aktif',
  id_pengelola    INT NULL,                                    -- users(role=dinas)
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_mitra),
  FOREIGN KEY (id_pengelola) REFERENCES users(id_user) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE lowongan_mitra (
  id_lowongan     INT NOT NULL AUTO_INCREMENT,
  id_mitra        INT NOT NULL,
  id_keterampilan INT NULL,
  judul_posisi    VARCHAR(150) NOT NULL,
  jumlah_posisi   TINYINT NOT NULL DEFAULT 1,
  deskripsi       TEXT NULL,
  deadline        DATE NULL,
  status          ENUM('buka','tutup','selesai') NOT NULL DEFAULT 'buka',
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_lowongan),
  FOREIGN KEY (id_mitra)        REFERENCES mitra_industri(id_mitra)       ON DELETE CASCADE,
  FOREIGN KEY (id_keterampilan) REFERENCES keterampilan(id_keterampilan)  ON DELETE SET NULL
) ENGINE=InnoDB;

-- ================================================================
-- 15. PIPELINE_PENYALURAN — siswa diterima → match ke lowongan
-- ================================================================
CREATE TABLE pipeline_penyaluran (
  id_pipeline      INT NOT NULL AUTO_INCREMENT,
  id_pengajuan     INT NOT NULL,
  id_siswa         INT NOT NULL,
  id_lowongan      INT NULL,
  persentase_match DECIMAL(5,2) NULL,
  status_tahap     ENUM('direkomendasikan','wawancara','penawaran','diterima','ditolak') NOT NULL DEFAULT 'direkomendasikan',
  catatan          TEXT NULL,
  id_update_oleh   INT NOT NULL,                               -- users(role=dinas)
  updated_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id_pipeline),
  UNIQUE KEY uq_siswa_lowongan (id_siswa, id_lowongan),
  FOREIGN KEY (id_pengajuan)   REFERENCES pengajuan_ke_dinas(id_pengajuan) ON DELETE RESTRICT,
  FOREIGN KEY (id_siswa)       REFERENCES siswa_abk(id_siswa)              ON DELETE RESTRICT,
  FOREIGN KEY (id_lowongan)    REFERENCES lowongan_mitra(id_lowongan)      ON DELETE SET NULL,
  FOREIGN KEY (id_update_oleh) REFERENCES users(id_user)                   ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ================================================================
-- 16. NOTIFIKASI — per user (semua role)
-- ================================================================
CREATE TABLE notifikasi (
  id_notif   INT NOT NULL AUTO_INCREMENT,
  id_user    INT NOT NULL,
  tipe       VARCHAR(50) NOT NULL,
  judul      VARCHAR(200) NOT NULL,
  pesan      TEXT NOT NULL,
  is_read    BOOLEAN NOT NULL DEFAULT FALSE,
  url_target VARCHAR(255) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_notif),
  FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ================================================================
-- 17. LOG_SISTEM — audit log untuk monitoring di pages/dinas/MasterData
-- ================================================================
CREATE TABLE log_sistem (
  id_log_sistem INT NOT NULL AUTO_INCREMENT,
  id_user       INT NULL,
  tipe_aksi     VARCHAR(100) NOT NULL,
  level         ENUM('info','warning','error') NOT NULL DEFAULT 'info',
  deskripsi     TEXT NOT NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_log_sistem),
  FOREIGN KEY (id_user) REFERENCES users(id_user) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ================================================================
-- SEED DATA
-- ================================================================
INSERT INTO kategori_disabilitas (nama, deskripsi) VALUES
  ('Tunarungu',     'Hambatan pendengaran'),
  ('Tunagrahita',   'Hambatan intelektual'),
  ('Tunadaksa',     'Hambatan fisik / motorik'),
  ('Tunanetra',     'Hambatan penglihatan'),
  ('Autisme',       'Spektrum autisme'),
  ('Down Syndrome', 'Kondisi genetik trisomy 21'),
  ('Lainnya',       'Kategori lain di luar daftar');

INSERT INTO keterampilan (nama_keterampilan, kategori, deskripsi) VALUES
  ('Menjahit',          'Tata Busana',     'Menjahit pakaian dan aksesori'),
  ('Tata Boga',         'Kuliner',         'Memasak dan mengolah makanan'),
  ('Sablon',            'Industri Kreatif','Mencetak desain pada kain'),
  ('Pertukangan',       'Seni Kriya',      'Membuat furniture kayu'),
  ('Laundry',           'Jasa',            'Mencuci dan menyetrika pakaian'),
  ('Berkebun',          'Agribisnis',      'Menanam dan merawat tanaman'),
  ('Pembuatan Kue',     'Kuliner',         'Membuat kue dan roti'),
  ('Kerajinan Tangan',  'Seni Kriya',      'Berbagai produk kerajinan'),
  ('Komputer Dasar',    'Teknologi',       'Mengoperasikan komputer dasar'),
  ('Batik',             'Seni Kriya',      'Membuat kain batik tulis dan cap');

INSERT INTO sekolah (nama_sekolah, alamat, kota_kabupaten, provinsi, status_verifikasi) VALUES
  ('SLB Negeri 1 Bandung','Jl. Pajajaran No. 52',     'Bandung','Jawa Barat','terverifikasi'),
  ('SLB Widya Bhakti',    'Jl. Gatot Subroto No. 10', 'Bandung','Jawa Barat','terverifikasi'),
  ('SLB Negeri Cileunyi', 'Jl. Cileunyi Raya No. 5',  'Bandung','Jawa Barat','terverifikasi');

-- Password hash di bawah ini = 'password' (bcrypt cost 10)
INSERT INTO users (nama_lengkap,email,password_hash,role,status,id_sekolah,kelas_ajar) VALUES
  ('Dita Rahayu',  'guru@inkluskill.id',  '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uDutWQ5um','guru','aktif',1,'Kelas X'),
  ('Budi Santoso', 'guru2@inkluskill.id', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uDutWQ5um','guru','aktif',1,'Kelas XI');
INSERT INTO users (nama_lengkap,email,password_hash,role,status,hubungan_abk) VALUES
  ('Siti Aminah','ortu@inkluskill.id','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uDutWQ5um','orang_tua','aktif','orang_tua');
INSERT INTO users (nama_lengkap,email,password_hash,role,status,unit_kerja) VALUES
  ('Ahmad Fauzi','dinas@inkluskill.id','$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uDutWQ5um','dinas','aktif','Dinas Sosial Kota Bandung');

INSERT INTO siswa_abk (nama_lengkap,tanggal_lahir,jenis_kelamin,id_sekolah,kelas,kategori_disabilitas,tahun_masuk) VALUES
  ('Farhan Maulana','2005-03-15','L',1,'Kelas X', 'Tunarungu',          2021),
  ('Sari Dewi',     '2006-07-22','P',1,'Kelas X', 'Tunagrahita',        2022),
  ('Rizky Pratama', '2004-11-10','L',1,'Kelas XI','Tunarungu',          2020),
  ('Ayu Lestari',   '2005-05-30','P',2,'Kelas XI','Tunagrahita',        2021);

INSERT INTO guru_siswa (id_guru,id_siswa,tahun_ajaran) VALUES
  (1,1,'2024/2025'),(1,2,'2024/2025'),(2,3,'2024/2025');

INSERT INTO siswa_orang_tua (id_siswa,id_user,is_primary) VALUES
  (1,3,TRUE),(2,3,FALSE);

INSERT INTO log_aktivitas (id_siswa,id_guru,id_keterampilan,level_tercapai,catatan_guru,tanggal_sesi,status_validasi) VALUES
  (1,1,1,'dasar','Farhan mulai mengenal mesin jahit', '2025-06-01','tervalidasi'),
  (1,1,1,'mahir','Farhan sudah bisa menjahit lurus',  '2025-06-08','tervalidasi'),
  (1,1,2,'dasar','Farhan mencoba membuat nasi goreng','2025-06-10','menunggu'),
  (2,1,7,'dasar','Sari antusias membuat cupcake',     '2025-06-05','tervalidasi'),
  (3,2,3,'dasar','Rizky mencoba teknik sablon dasar', '2025-06-03','tervalidasi');

INSERT INTO media_log (id_log,path_file,tipe_file,caption) VALUES
  (1,'/uploads/farhan-jahit-1.jpg','foto','Farhan latihan menjahit lurus'),
  (2,'/uploads/farhan-jahit-2.jpg','foto','Hasil jahitan rapi pertama Farhan'),
  (4,'/uploads/sari-cupcake.jpg',  'foto','Sari menghias cupcake'),
  (5,'/uploads/rizky-sablon.jpg',  'foto','Rizky praktik sablon manual');

INSERT INTO validasi_kompetensi (id_log,id_validator,keputusan,catatan_validasi,nilai_rubrik) VALUES
  (1,1,'disetujui','Kompetensi dasar menjahit terpenuhi','{"ketelitian":3,"kerapian":3,"kecepatan":2}'),
  (2,1,'disetujui','Level mahir terkonfirmasi',          '{"ketelitian":4,"kerapian":4,"kecepatan":3}'),
  (4,1,'disetujui','Sari menunjukkan kemampuan baik',    '{"ketelitian":3,"kerapian":4,"kecepatan":3}'),
  (5,2,'disetujui','Teknik dasar sablon dikuasai',       '{"ketelitian":3,"kerapian":3,"kecepatan":2}');

INSERT INTO modul_ajar (id_keterampilan,judul_modul,tingkat_kesulitan,deskripsi,relevansi_industri) VALUES
  (1,'Pengenalan Mesin Jahit','dasar',   'Belajar bagian mesin jahit',     'Konveksi, Fashion'),
  (1,'Pola Dasar Pakaian',    'menengah','Membuat pola baju sederhana',    'Konveksi, Boutique'),
  (2,'Teknik Memasak Dasar',  'dasar',   'Alat masak dan teknik dasar',    'Katering, Restoran'),
  (7,'Membuat Kue Kering',    'dasar',   'Aneka kue kering cemilan',       'Bakeri, Toko Kue'),
  (3,'Sablon Manual Dasar',   'dasar',   'Sablon screen dan cat tekstil',  'Percetakan, Konveksi');

INSERT INTO langkah_modul (id_modul,urutan,judul_langkah,deskripsi,tip_guru) VALUES
  (1,1,'Mengenal Bagian Mesin', 'Nama dan fungsi setiap bagian mesin jahit', 'Gunakan gambar besar'),
  (1,2,'Memasang Benang',       'Cara pasang benang atas dan bawah',         'Lakukan bersama siswa'),
  (1,3,'Jahit Lurus Pertama',   'Praktik menjahit garis lurus di kain bekas','Beri apresiasi saat berhasil'),
  (3,1,'Mengenal Peralatan Dapur','Nama dan fungsi alat masak dasar',        'Tunjukkan alat nyata'),
  (3,2,'Teknik Memotong Bahan', 'Memotong sayuran dengan aman',              'Awasi ketat, pakai pisau plastik untuk pemula');

INSERT INTO mitra_industri (nama_perusahaan,bidang_usaha,kota_kabupaten,kontak_pic,nomor_telepon,status,id_pengelola) VALUES
  ('CV Bandung Konveksi','Konveksi Pakaian',  'Bandung','Pak Hendra','08123456001','aktif',4),
  ('UD Roti Mama',       'Bakeri dan Kuliner','Bandung','Bu Ratna',  '08123456002','aktif',4),
  ('Laundry Bersih Jaya','Laundry',           'Bandung','Pak Dani',  '08123456003','aktif',4);

INSERT INTO lowongan_mitra (id_mitra,id_keterampilan,judul_posisi,jumlah_posisi,deskripsi,deadline,status) VALUES
  (1,1,'Asisten Penjahit',     2,'Membantu proses penjahitan di konveksi','2025-08-31','buka'),
  (2,7,'Asisten Pembuat Kue',  1,'Membantu produksi kue harian',          '2025-09-30','buka'),
  (3,5,'Operator Laundry',     2,'Mencuci dan menyetrika pakaian',        '2025-08-15','buka');

INSERT INTO pengajuan_ke_dinas (id_siswa,id_guru,keterangan,status) VALUES
  (1,1,'Farhan sudah menguasai menjahit level mahir, siap disalurkan','diterima'),
  (2,1,'Sari menguasai pembuatan kue dasar, rekomendasi ke bakeri',    'diajukan');

INSERT INTO pipeline_penyaluran (id_pengajuan,id_siswa,id_lowongan,persentase_match,status_tahap,id_update_oleh) VALUES
  (1,1,1,85.00,'wawancara',4);

INSERT INTO notifikasi (id_user,tipe,judul,pesan,url_target) VALUES
  (1,'pengajuan',     'Pengajuan Diterima',     'Pengajuan Farhan Maulana telah diterima dinas',          '/guru/laporan-pengajuan'),
  (4,'pengajuan_baru','Pengajuan Baru Masuk',   'Guru Dita mengajukan Sari Dewi untuk penyaluran',        '/dinas/database-abk'),
  (3,'progress',      'Update Progress Farhan', 'Farhan berhasil meningkat ke level mahir menjahit',      '/orangtua/feed');

-- Log sistem seed (dipakai pages/dinas/MasterData → tab Monitoring)
INSERT INTO log_sistem (id_user, tipe_aksi, level, deskripsi, created_at) VALUES
  (NULL,'system_backup',        'info',   'Scheduled daily backup completed successfully',         NOW() - INTERVAL 30 MINUTE),
  (NULL,'auth_unauthorized',    'warning','Unauthorized access attempt from 192.168.1.55',         NOW() - INTERVAL 45 MINUTE),
  (4,   'master_data_update',   'info',   'Master data Provinsi diperbarui oleh dinas',            NOW() - INTERVAL 60 MINUTE),
  (4,   'user_register',        'info',   'Pengguna baru terdaftar: orang tua Siti Aminah',        NOW() - INTERVAL 90 MINUTE),
  (NULL,'api_latency',          'warning','High latency detected in Matching API',                 NOW() - INTERVAL 110 MINUTE),
  (NULL,'db_timeout',           'error',  'Database connection timeout: pool_exhausted',           NOW() - INTERVAL 125 MINUTE),
  (1,   'pengajuan_create',     'info',   'Guru Dita mengajukan Farhan Maulana untuk penyaluran',  NOW() - INTERVAL 2 HOUR),
  (4,   'pengajuan_review',     'info',   'Pengajuan #1 (Farhan Maulana) direview: diterima',      NOW() - INTERVAL 3 HOUR);
