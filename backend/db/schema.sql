-- Jalankan SQL ini di Supabase SQL Editor
-- v2: model upah borongan per ha (lihat migration_002_borongan_per_ha.sql untuk changelog)
-- v3: verifikasi email saat daftar + ganti/lupa password via PIN 6 digit
-- v4: (dihapus 11 Jul 2026 — modul agronomi lama di luar scope, lihat catatan v6)
-- v5: sertifikat tanah + status lahan kosong/ditanam (lihat migration_005_sertifikat.sql)
-- v6: modul agronomi baru — cuaca, hama, pemupukan (lihat migration_006_agronomi.sql).
--     Dibangun ulang dari nol (bukan restore v4) — skema, scope, dan cakupan fitur beda.
-- v7: Dashboard Koperasi (Admin) + Card Status Koperasi (Pemilik) — tabel koperasi_config
--     + view v_koperasi_stats_bulan_ini (lihat migration_007_koperasi.sql, PRD v2.2 §6.9-6.10).
-- v8: Modul Manajemen Kemitraan Formal (Fase 2.1) — tabel keanggotaan + kontrak_keanggotaan,
--     definisi total_anggota_aktif di v_koperasi_stats_bulan_ini diubah dari
--     lahan.status_verifikasi='verified' jadi keanggotaan.status='aktif' (lihat docs/PRD-fase2.md §1).
-- v9: Modul Distribusi & Penjualan ke PT (Fase 2.2) — tabel invoice_pt + invoice_pt_detail +
--     pembayaran_pt (lihat docs/PRD-fase2.md §2). Perlu bucket Supabase Storage 'invoice-pt'
--     (privat, dibuat manual di dashboard — sama seperti bucket 'dokumen-sertifikat').
-- v10: Modul Pemberdayaan Ekonomi & Keuangan — SHU Final (Fase 2.3) — tabel simpanan_anggota +
--      shu_final, kolom rasio SHU baru di koperasi_config (lihat docs/PRD-fase2.md §3).
-- v11: Modul Peningkatan Kapasitas & Saprotan (Fase 2.4) — tabel inventaris_saprotan +
--      mutasi_saprotan + pengajuan_pinjaman + cicilan_pinjaman + pembayaran_mandiri_pinjaman
--      (lihat docs/PRD-fase2.md §4). cicilan_pinjaman.shu_final_id_sumber FK ke shu_final(id)
--      dari v10 — urutan v10 sebelum v11 di file ini WAJIB dijaga.
-- v12: kolom sesi_panen.client_local_id (+ unique index parsial) — perbaikan bug data
--      panen dobel di dashboard Pemilik akibat race condition sync offline Mandor.

CREATE TABLE IF NOT EXISTS users (
  id                 SERIAL PRIMARY KEY,
  username           TEXT    NOT NULL UNIQUE,
  full_name          TEXT    NOT NULL,
  password           TEXT    NOT NULL,
  role               TEXT    NOT NULL CHECK(role IN ('admin','owner','mandor')),
  email              TEXT    UNIQUE,
  email_verified_at  TIMESTAMPTZ,
  created_at         TIMESTAMPTZ DEFAULT NOW()
);

-- Retrofit aman jika tabel users sudah ada dari sebelum kolom ini ditambahkan
ALTER TABLE users ADD COLUMN IF NOT EXISTS full_name TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS email TEXT UNIQUE;
ALTER TABLE users ADD COLUMN IF NOT EXISTS email_verified_at TIMESTAMPTZ;

-- Kode OTP 6 digit untuk verifikasi email & reset/ganti password (di-hash, tidak disimpan plain text)
CREATE TABLE IF NOT EXISTS email_otps (
  id             SERIAL PRIMARY KEY,
  user_id        INTEGER NOT NULL REFERENCES users(id),
  pin_hash       TEXT    NOT NULL,
  purpose        TEXT    NOT NULL CHECK (purpose IN ('verify_email', 'reset_password')),
  expires_at     TIMESTAMPTZ NOT NULL,
  consumed_at    TIMESTAMPTZ,
  attempt_count  INTEGER NOT NULL DEFAULT 0,
  created_at     TIMESTAMPTZ DEFAULT NOW()
);

-- Lahan (klaster) milik Pemilik Kebun
-- tahun_tanam & nomor_sertifikat nullable: lahan kosong (belum ditanam) belum
-- punya umur pohon, dan lahan tanpa sertifikat resmi belum punya nomor.
-- Lihat CHECK constraint lahan_status_tahun_tanam_check di bawah (migration_005).
CREATE TABLE IF NOT EXISTS lahan (
  id                        SERIAL PRIMARY KEY,
  pemilik_id                INTEGER NOT NULL REFERENCES users(id),
  nama                      TEXT NOT NULL,
  kode                      TEXT NOT NULL,
  luas_ha                   NUMERIC(6,2) NOT NULL,
  nomor_sertifikat          TEXT UNIQUE,
  tahun_tanam               INTEGER,
  target_panen_kg_per_bulan NUMERIC(10,2),
  lokasi_desa               TEXT,
  is_active                 BOOLEAN DEFAULT TRUE,
  created_at                TIMESTAMPTZ DEFAULT NOW(),

  -- v5: status kepemilikan & sertifikat (lihat migration_005_sertifikat.sql)
  status_lahan              TEXT NOT NULL DEFAULT 'ditanam'
                             CHECK (status_lahan IN ('kosong', 'ditanam')),
  jenis_sertifikat          TEXT DEFAULT 'Belum ada' CHECK (jenis_sertifikat IN (
                              'SHM', 'HGU', 'HGB', 'SKT', 'Girik', 'AJB', 'Belum ada'
                            )),
  nama_pemilik_sertifikat   TEXT,   -- bisa beda dengan user (warisan blm balik nama)
  tanggal_terbit            DATE,
  masa_berlaku_sampai       DATE,   -- untuk HGU (35 tahun)
  punya_stdb                BOOLEAN NOT NULL DEFAULT FALSE,
  nomor_stdb                TEXT,
  koordinat_lat             NUMERIC(10,7),
  koordinat_lng             NUMERIC(10,7),
  status_verifikasi         TEXT NOT NULL DEFAULT 'pending' CHECK (status_verifikasi IN (
                              'pending', 'verified', 'ditolak', 'perlu_perbaikan'
                            )),
  verifikasi_catatan        TEXT,
  verified_by               INTEGER REFERENCES users(id),
  verified_at               TIMESTAMPTZ,
  riwayat_terkunci          BOOLEAN NOT NULL DEFAULT FALSE,

  UNIQUE (pemilik_id, kode),
  CONSTRAINT lahan_status_tahun_tanam_check CHECK (
    (status_lahan = 'kosong' AND tahun_tanam IS NULL)
    OR (status_lahan = 'ditanam' AND tahun_tanam IS NOT NULL)
  )
);

CREATE INDEX IF NOT EXISTS idx_lahan_status_verifikasi ON lahan(status_verifikasi);

-- Penugasan Mandor ke Lahan (many-to-many, dengan approval)
CREATE TABLE IF NOT EXISTS lahan_mandor (
  id          SERIAL PRIMARY KEY,
  lahan_id    INTEGER NOT NULL REFERENCES lahan(id),
  mandor_id   INTEGER NOT NULL REFERENCES users(id),
  status      TEXT NOT NULL DEFAULT 'approved' CHECK (status IN ('pending', 'approved', 'revoked')),
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (lahan_id, mandor_id)
);

-- Harga TBS/kg dari PT — dasar nilai jual, TERPISAH dari upah
CREATE TABLE IF NOT EXISTS harga_tbs (
  id              SERIAL PRIMARY KEY,
  harga_per_kg    NUMERIC(10,0) NOT NULL CHECK (harga_per_kg > 0),
  berlaku_dari    DATE NOT NULL,
  berlaku_sampai  DATE,
  set_oleh        INTEGER REFERENCES users(id),
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Tarif borongan per ha — dasar upah pekerja & mandor (BUKAN per kg)
CREATE TABLE IF NOT EXISTS tarif_borongan (
  id                    SERIAL PRIMARY KEY,
  lahan_id              INTEGER REFERENCES lahan(id), -- NULL = tarif global (fallback)
  tarif_pekerja_per_ha  NUMERIC(10,0) NOT NULL CHECK (tarif_pekerja_per_ha > 0),
  tarif_mandor_per_ha   NUMERIC(10,0) NOT NULL CHECK (tarif_mandor_per_ha > 0),
  berlaku_dari          DATE NOT NULL,
  set_oleh              INTEGER REFERENCES users(id),
  created_at            TIMESTAMPTZ DEFAULT NOW()
);

-- Pekerja / pemanen per lahan
CREATE TABLE IF NOT EXISTS pekerja (
  id            SERIAL PRIMARY KEY,
  lahan_id      INTEGER NOT NULL REFERENCES lahan(id),
  mandor_id     INTEGER REFERENCES users(id),
  full_name     TEXT NOT NULL,
  kode_pekerja  TEXT,
  role          TEXT DEFAULT 'pemanen' CHECK (role IN ('pemanen', 'supir')),
  is_active     BOOLEAN DEFAULT TRUE,
  created_at    TIMESTAMPTZ DEFAULT NOW()
);

-- Sesi Panen (header per lahan per hari)
CREATE TABLE IF NOT EXISTS sesi_panen (
  id                    SERIAL PRIMARY KEY,
  lahan_id              INTEGER NOT NULL REFERENCES lahan(id),
  mandor_id             INTEGER NOT NULL REFERENCES users(id),
  tanggal_panen         DATE NOT NULL,
  berat_bruto_kg        NUMERIC(10,2) NOT NULL,
  berat_tara_kg         NUMERIC(10,2) NOT NULL,
  berat_bersih_kg       NUMERIC(10,2) GENERATED ALWAYS AS (berat_bruto_kg - berat_tara_kg) STORED,
  harga_per_kg          NUMERIC(10,0) NOT NULL,       -- snapshot harga_tbs
  nilai_jual            NUMERIC(15,0) GENERATED ALWAYS AS ((berat_bruto_kg - berat_tara_kg) * harga_per_kg) STORED,
  total_luas_ha         NUMERIC(8,2) NOT NULL DEFAULT 0,  -- Σ ancak_pekerja.porsi_ha
  tarif_mandor_per_ha   NUMERIC(10,0) NOT NULL,       -- snapshot tarif_borongan
  upah_mandor           NUMERIC(12,0) GENERATED ALWAYS AS (total_luas_ha * tarif_mandor_per_ha) STORED,
  biaya_transport       NUMERIC(12,0) DEFAULT 0,
  catatan               TEXT,
  status                TEXT DEFAULT 'terkirim' CHECK (status IN ('draft', 'terkirim', 'dikonfirmasi')),
  is_locked             BOOLEAN DEFAULT FALSE,
  locked_at             TIMESTAMPTZ,
  synced                BOOLEAN DEFAULT TRUE,
  created_at            TIMESTAMPTZ DEFAULT NOW()
);

-- v12: kunci idempotensi kirim dari mobile (mobile/lib/models/sesi_panen.dart localId) —
-- mencegah sesi_panen dobel kalau request sync/submit terkirim >1x (race condition
-- reconnect di client, atau retry jaringan). NULL diperbolehkan untuk baris lama/
-- input admin yang tidak mengirim client_local_id. Index unik PARSIAL (hanya saat
-- tidak NULL) supaya banyak baris NULL tidak saling dianggap konflik.
ALTER TABLE sesi_panen ADD COLUMN IF NOT EXISTS client_local_id TEXT;
CREATE UNIQUE INDEX IF NOT EXISTS idx_sesi_panen_client_local_id
  ON sesi_panen(mandor_id, client_local_id) WHERE client_local_id IS NOT NULL;

-- Porsi ancak per pekerja per sesi — dasar upah pekerja
CREATE TABLE IF NOT EXISTS ancak_pekerja (
  id                    SERIAL PRIMARY KEY,
  sesi_panen_id         INTEGER NOT NULL REFERENCES sesi_panen(id),
  pekerja_id            INTEGER NOT NULL REFERENCES pekerja(id),
  porsi_ha              NUMERIC(6,2) NOT NULL CHECK (porsi_ha > 0),
  tarif_pekerja_per_ha  NUMERIC(10,0) NOT NULL,       -- snapshot tarif_borongan
  upah_pekerja          NUMERIC(12,0) GENERATED ALWAYS AS (porsi_ha * tarif_pekerja_per_ha) STORED,
  created_at            TIMESTAMPTZ DEFAULT NOW()
);

-- ── Add-on Sertifikat Tanah (v5) — lihat migration_005_sertifikat.sql untuk changelog ──

-- Dokumen sertifikat & pendukung (file disimpan di Supabase Storage)
CREATE TABLE IF NOT EXISTS dokumen_sertifikat (
  id                SERIAL PRIMARY KEY,
  lahan_id          INTEGER NOT NULL REFERENCES lahan(id) ON DELETE CASCADE,
  jenis_dokumen     TEXT NOT NULL CHECK (jenis_dokumen IN (
                      'sertifikat_utama', 'stdb', 'sppl', 'ajb',
                      'akta_waris', 'ktp_pemilik', 'peta_lahan', 'lainnya'
                    )),
  nama_file         TEXT NOT NULL,
  storage_path      TEXT NOT NULL,          -- path di bucket Supabase Storage 'dokumen-sertifikat'
  ukuran_kb         INTEGER,
  mime_type         TEXT,                    -- image/jpeg, application/pdf
  uploaded_by       INTEGER REFERENCES users(id),
  uploaded_at       TIMESTAMPTZ DEFAULT NOW(),
  catatan           TEXT
);

CREATE INDEX IF NOT EXISTS idx_dokumen_lahan ON dokumen_sertifikat(lahan_id);

-- Riwayat kepemilikan (warisan, jual-beli, hibah)
CREATE TABLE IF NOT EXISTS riwayat_kepemilikan (
  id                    SERIAL PRIMARY KEY,
  lahan_id              INTEGER NOT NULL REFERENCES lahan(id),
  pemilik_sebelumnya    TEXT NOT NULL,
  pemilik_sekarang      TEXT NOT NULL,
  pemilik_id_baru       INTEGER REFERENCES users(id),
  jenis_pengalihan      TEXT NOT NULL CHECK (jenis_pengalihan IN (
                          'warisan', 'jual_beli', 'hibah', 'balik_nama_awal'
                        )),
  tanggal_pengalihan    DATE NOT NULL,
  nomor_akta            TEXT,
  notaris               TEXT,
  catatan               TEXT,
  divalidasi_koperasi   BOOLEAN NOT NULL DEFAULT FALSE,
  validated_by          INTEGER REFERENCES users(id),
  validated_at          TIMESTAMPTZ,
  created_at            TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_riwayat_lahan ON riwayat_kepemilikan(lahan_id);

-- Alert sertifikat otomatis (di-generate cron job harian)
CREATE TABLE IF NOT EXISTS alert_sertifikat (
  id                SERIAL PRIMARY KEY,
  lahan_id          INTEGER NOT NULL REFERENCES lahan(id),
  jenis_alert       TEXT NOT NULL CHECK (jenis_alert IN (
                      'hgu_akan_expired',
                      'sertifikat_expired',
                      'belum_ada_sertifikat',
                      'belum_ada_stdb',
                      'nama_tidak_cocok',
                      'sengketa',
                      'perlu_verifikasi_ulang'
                    )),
  tingkat_urgensi   TEXT NOT NULL CHECK (tingkat_urgensi IN ('rendah','sedang','tinggi','kritis')),
  pesan             TEXT NOT NULL,
  ditangani         BOOLEAN NOT NULL DEFAULT FALSE,
  created_at        TIMESTAMPTZ DEFAULT NOW(),
  resolved_at       TIMESTAMPTZ,
  resolved_by       INTEGER REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_alert_lahan ON alert_sertifikat(lahan_id, ditangani);

-- View gabungan status sertifikat untuk dashboard admin
CREATE OR REPLACE VIEW lahan_dengan_status_sertifikat AS
SELECT
  l.id,
  l.pemilik_id,
  l.nama                      AS nama_lahan,
  l.kode,
  l.luas_ha,
  l.status_lahan,
  l.tahun_tanam,
  l.jenis_sertifikat,
  l.nomor_sertifikat,
  l.nama_pemilik_sertifikat,
  l.tanggal_terbit,
  l.masa_berlaku_sampai,
  l.status_verifikasi,
  l.verifikasi_catatan,
  l.punya_stdb,
  l.nomor_stdb,
  l.koordinat_lat,
  l.koordinat_lng,
  l.riwayat_terkunci,
  l.created_at,

  (SELECT full_name FROM users WHERE id = l.pemilik_id) AS nama_user,

  CASE
    WHEN l.nama_pemilik_sertifikat IS NULL OR TRIM(l.nama_pemilik_sertifikat) = '' THEN NULL
    WHEN LOWER(TRIM(l.nama_pemilik_sertifikat)) =
         LOWER(TRIM((SELECT full_name FROM users WHERE id = l.pemilik_id)))
    THEN TRUE
    ELSE FALSE
  END                          AS nama_cocok,

  CASE
    WHEN l.jenis_sertifikat = 'HGU' AND l.masa_berlaku_sampai < CURRENT_DATE
      THEN 'expired'
    WHEN l.jenis_sertifikat = 'HGU' AND l.masa_berlaku_sampai < CURRENT_DATE + INTERVAL '2 years'
      THEN 'akan_expired'
    WHEN l.jenis_sertifikat = 'HGU'
      THEN 'aktif'
    ELSE NULL
  END                          AS status_hgu,

  (SELECT COUNT(*) FROM alert_sertifikat
   WHERE lahan_id = l.id AND ditangani = FALSE)
                               AS jumlah_alert_aktif,

  (SELECT COUNT(*) FROM dokumen_sertifikat WHERE lahan_id = l.id)
                               AS jumlah_dokumen,

  -- Skor kelayakan 0-100, dipakai admin untuk sortir prioritas verifikasi
  (
    CASE WHEN l.status_verifikasi = 'verified' THEN 40 ELSE 0 END +
    CASE WHEN l.jenis_sertifikat IN ('SHM','HGU') THEN 30 ELSE 0 END +
    CASE WHEN l.punya_stdb = TRUE THEN 20 ELSE 0 END +
    CASE WHEN l.koordinat_lat IS NOT NULL THEN 10 ELSE 0 END
  )                            AS skor_kelayakan

FROM lahan l
WHERE l.is_active = TRUE;

-- ============================================================
-- v6: Modul Agronomi — cuaca, hama, pemupukan
-- Lihat migration_006_agronomi.sql untuk changelog & rasional.
-- ============================================================

-- Log cuaca harian per lahan — 'aktual' diinput manual, 'prediksi' dihasilkan
-- sistem dari rata-rata + tren N hari terakhir (lihat agronomyController.js).
CREATE TABLE IF NOT EXISTS cuaca_harian (
  id                 SERIAL PRIMARY KEY,
  lahan_id           INTEGER NOT NULL REFERENCES lahan(id),
  tanggal            DATE NOT NULL,
  suhu_celsius       NUMERIC(4,1),
  curah_hujan_mm     NUMERIC(6,1),
  kelembapan_persen  NUMERIC(5,2),
  kondisi            TEXT CHECK (kondisi IN (
                       'cerah', 'berawan', 'hujan_ringan', 'hujan_lebat', 'badai'
                     )),
  sumber             TEXT NOT NULL DEFAULT 'aktual' CHECK (sumber IN ('aktual', 'prediksi')),
  dicatat_oleh       INTEGER REFERENCES users(id),
  created_at         TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (lahan_id, tanggal, sumber)
);

CREATE INDEX IF NOT EXISTS idx_cuaca_lahan_tanggal ON cuaca_harian(lahan_id, tanggal DESC);

-- Laporan serangan hama per lahan
CREATE TABLE IF NOT EXISTS laporan_hama (
  id                  SERIAL PRIMARY KEY,
  lahan_id            INTEGER NOT NULL REFERENCES lahan(id),
  tanggal_laporan     DATE NOT NULL,
  jenis_hama          TEXT NOT NULL CHECK (jenis_hama IN (
                        'ulat_api', 'tikus', 'kumbang_tanduk', 'tungau', 'babi_hutan', 'lainnya'
                      )),
  tingkat_serangan    TEXT NOT NULL CHECK (tingkat_serangan IN ('ringan', 'sedang', 'berat')),
  area_terdampak_ha   NUMERIC(6,2),
  tindakan            TEXT,
  status              TEXT NOT NULL DEFAULT 'baru' CHECK (status IN ('baru', 'ditangani', 'selesai')),
  dilaporkan_oleh     INTEGER REFERENCES users(id),
  catatan             TEXT,
  created_at          TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_hama_lahan ON laporan_hama(lahan_id, status);

-- Riwayat pemupukan per lahan — dipakai untuk hitung frekuensi & status keterlambatan
CREATE TABLE IF NOT EXISTS pemupukan (
  id                       SERIAL PRIMARY KEY,
  lahan_id                 INTEGER NOT NULL REFERENCES lahan(id),
  tanggal_pemupukan        DATE NOT NULL,
  jenis_pupuk              TEXT NOT NULL CHECK (jenis_pupuk IN (
                             'urea', 'npk', 'kcl', 'dolomit', 'organik', 'lainnya'
                           )),
  dosis_kg                 NUMERIC(8,2),
  luas_diaplikasi_ha       NUMERIC(6,2),
  interval_rekomendasi_hari INTEGER NOT NULL DEFAULT 120, -- default: pemupukan sawit dewasa ~3x/tahun
  dilakukan_oleh           INTEGER REFERENCES users(id),
  catatan                  TEXT,
  created_at               TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_pemupukan_lahan_tanggal ON pemupukan(lahan_id, tanggal_pemupukan DESC);

-- View: status pemupukan per lahan (dipakai admin/pemilik untuk lihat lahan yang "telat pupuk")
CREATE OR REPLACE VIEW lahan_status_pemupukan AS
SELECT
  l.id                        AS lahan_id,
  l.nama                      AS nama_lahan,
  l.pemilik_id,
  terakhir.tanggal_pemupukan  AS pemupukan_terakhir,
  terakhir.interval_rekomendasi_hari,
  (CURRENT_DATE - terakhir.tanggal_pemupukan) AS hari_sejak_pemupukan,
  CASE
    WHEN terakhir.tanggal_pemupukan IS NULL THEN 'belum_pernah'
    WHEN (CURRENT_DATE - terakhir.tanggal_pemupukan) > terakhir.interval_rekomendasi_hari THEN 'terlambat'
    WHEN (CURRENT_DATE - terakhir.tanggal_pemupukan) > (terakhir.interval_rekomendasi_hari - 14) THEN 'perlu_segera'
    ELSE 'aman'
  END                          AS status_pemupukan
FROM lahan l
LEFT JOIN LATERAL (
  SELECT tanggal_pemupukan, interval_rekomendasi_hari
  FROM pemupukan
  WHERE pemupukan.lahan_id = l.id
  ORDER BY tanggal_pemupukan DESC
  LIMIT 1
) terakhir ON TRUE
WHERE l.is_active = TRUE;

-- ============================================================
-- v7: Dashboard Koperasi (Admin) + Card Status Koperasi (Pemilik)
-- Lihat migration_007_koperasi.sql untuk changelog & rasional.
-- ============================================================

-- Konfigurasi koperasi — saat ini hanya MONTHLY_SHU_POOL per bulan (basis simulasi SHU FR-K07/KP02).
CREATE TABLE IF NOT EXISTS koperasi_config (
  id                SERIAL PRIMARY KEY,
  monthly_shu_pool  NUMERIC(15,0) NOT NULL CHECK (monthly_shu_pool >= 0),
  berlaku_bulan     DATE NOT NULL,      -- selalu tanggal 1, format YYYY-MM-01
  catatan           TEXT,
  set_oleh          INTEGER REFERENCES users(id),
  created_at        TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (berlaku_bulan)
);

-- View agregasi 4 kartu statistik utama Dashboard Koperasi (bulan berjalan) — FR-K01/K04, DC-09.
-- Top 5 kontributor & tren produksi tetap dihitung terpisah di koperasiHelper.js (butuh agregasi per-anggota).
-- Definisi total_anggota_aktif di sini masih basis lahan verified (versi v7 asli) — di-REPLACE
-- lagi jadi basis keanggotaan.status='aktif' di section v8 di bawah, SETELAH tabel keanggotaan
-- ada (CREATE VIEW mensyaratkan tabel yang dirujuk sudah ada, tidak bisa forward-reference).
CREATE OR REPLACE VIEW v_koperasi_stats_bulan_ini AS
SELECT
  DATE_TRUNC('month', CURRENT_DATE)::DATE AS periode,

  (SELECT COUNT(DISTINCT l.pemilik_id)
   FROM lahan l
   WHERE l.status_verifikasi = 'verified' AND l.is_active = TRUE) AS total_anggota_aktif,

  (SELECT COUNT(*) FROM lahan
   WHERE status_verifikasi = 'verified' AND is_active = TRUE) AS total_lahan_tersertifikat,

  (SELECT COALESCE(SUM(luas_ha), 0) FROM lahan
   WHERE status_verifikasi = 'verified' AND is_active = TRUE) AS total_luas_ha,

  (SELECT COALESCE(SUM(berat_bersih_kg), 0) / 1000
   FROM sesi_panen
   WHERE tanggal_panen >= DATE_TRUNC('month', CURRENT_DATE)) AS total_panen_ton,

  (SELECT COALESCE(SUM(nilai_jual), 0)
   FROM sesi_panen
   WHERE tanggal_panen >= DATE_TRUNC('month', CURRENT_DATE)) AS total_nilai_jual,

  (SELECT monthly_shu_pool FROM koperasi_config
   WHERE berlaku_bulan = DATE_TRUNC('month', CURRENT_DATE)::DATE) AS shu_pool_bulan_ini;

-- ============================================================
-- v8: Modul Manajemen Kemitraan Formal (Fase 2.1)
-- Lihat docs/PRD-fase2.md §1 untuk FR lengkap & rasional.
-- ============================================================

-- Status keanggotaan resmi per Pemilik (siklus hidup: pending → aktif → nonaktif/keluar).
-- Prasyarat legal untuk modul keuangan koperasi (SHU/simpanan/pinjaman) di fase berikutnya —
-- TAPI tidak pernah jadi gerbang akses fitur operasional (DC-12): Pemilik ber-status
-- 'pending' tetap bisa pakai semua fitur MVP.
CREATE TABLE IF NOT EXISTS keanggotaan (
  id                  SERIAL PRIMARY KEY,
  pemilik_id          INTEGER NOT NULL REFERENCES users(id) UNIQUE,
  nomor_anggota       TEXT UNIQUE,                 -- diisi sistem saat disetujui, format 'KOP-2026-0001'
  kelas_anggota       TEXT NOT NULL DEFAULT 'biasa' CHECK (kelas_anggota IN ('biasa','pengurus','kehormatan')),
  status              TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','aktif','nonaktif','keluar')),
  tanggal_bergabung   DATE,
  tanggal_keluar      DATE,
  alasan_keluar       TEXT,
  disetujui_oleh      INTEGER REFERENCES users(id),
  catatan_admin       TEXT,
  created_at          TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_keanggotaan_status ON keanggotaan(status);

-- Definisi ULANG v_koperasi_stats_bulan_ini (dibuat pertama kali di section v7 di atas) —
-- total_anggota_aktif sekarang basis keanggotaan.status='aktif', bukan lagi lahan verified.
-- Ini breaking change disengaja (anggota bisa punya lahan verified tapi belum resmi jadi
-- anggota koperasi / belum tanda tangan kontrak) — lihat docs/PRD-fase2.md §1.2.
CREATE OR REPLACE VIEW v_koperasi_stats_bulan_ini AS
SELECT
  DATE_TRUNC('month', CURRENT_DATE)::DATE AS periode,

  (SELECT COUNT(*) FROM keanggotaan WHERE status = 'aktif') AS total_anggota_aktif,

  (SELECT COUNT(*) FROM lahan
   WHERE status_verifikasi = 'verified' AND is_active = TRUE) AS total_lahan_tersertifikat,

  (SELECT COALESCE(SUM(luas_ha), 0) FROM lahan
   WHERE status_verifikasi = 'verified' AND is_active = TRUE) AS total_luas_ha,

  (SELECT COALESCE(SUM(berat_bersih_kg), 0) / 1000
   FROM sesi_panen
   WHERE tanggal_panen >= DATE_TRUNC('month', CURRENT_DATE)) AS total_panen_ton,

  (SELECT COALESCE(SUM(nilai_jual), 0)
   FROM sesi_panen
   WHERE tanggal_panen >= DATE_TRUNC('month', CURRENT_DATE)) AS total_nilai_jual,

  (SELECT monthly_shu_pool FROM koperasi_config
   WHERE berlaku_bulan = DATE_TRUNC('month', CURRENT_DATE)::DATE) AS shu_pool_bulan_ini;

-- Kontrak keanggotaan digital — snapshot teks kontrak per persetujuan (audit trail,
-- tidak berubah walau template direvisi di masa depan).
CREATE TABLE IF NOT EXISTS kontrak_keanggotaan (
  id                      SERIAL PRIMARY KEY,
  keanggotaan_id          INTEGER NOT NULL REFERENCES keanggotaan(id),
  versi_template          TEXT NOT NULL,
  isi_kontrak_snapshot    TEXT NOT NULL,
  status                  TEXT NOT NULL DEFAULT 'menunggu_ttd'
                          CHECK (status IN ('menunggu_ttd','disetujui','ditolak','berakhir')),
  disetujui_at            TIMESTAMPTZ,
  bukti_persetujuan       TEXT,                    -- checkbox + timestamp + device info (e-signature sederhana, BUKAN PKI/tanda tangan digital resmi)
  created_at              TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_kontrak_keanggotaan ON kontrak_keanggotaan(keanggotaan_id);

-- Backfill: akun Pemilik yang sudah ada sebelum v8 belum punya baris keanggotaan
-- (FR-M01 hanya jalan otomatis untuk registrasi baru) — idempoten, aman diulang.
INSERT INTO keanggotaan (pemilik_id, status)
SELECT u.id, 'pending' FROM users u
WHERE u.role = 'owner' AND NOT EXISTS (SELECT 1 FROM keanggotaan k WHERE k.pemilik_id = u.id);

-- ============================================================
-- v9: Modul Distribusi & Penjualan ke PT (Fase 2.2)
-- Lihat docs/PRD-fase2.md §2 untuk FR lengkap & rasional.
-- ============================================================

CREATE TABLE IF NOT EXISTS invoice_pt (
  id                SERIAL PRIMARY KEY,
  nomor_invoice     TEXT UNIQUE NOT NULL,        -- format 'INV/KOP/2026/07/0001'
  periode_mulai     DATE NOT NULL,
  periode_selesai   DATE NOT NULL,
  total_berat_kg    NUMERIC(12,2) NOT NULL,
  harga_per_kg      NUMERIC(10,2) NOT NULL,      -- harga final hasil negosiasi PT — boleh beda dari harga_tbs (lihat §1 v8 & docs/PRD-fase2.md §2.2)
  total_tagihan     NUMERIC(15,0) NOT NULL,      -- total_berat_kg * harga_per_kg
  status            TEXT NOT NULL DEFAULT 'draft'
                    CHECK (status IN ('draft','terkirim','dibayar_sebagian','lunas','dibatalkan')),
  file_pdf_url      TEXT,                        -- storage_path di bucket 'invoice-pt', bukan URL publik langsung
  dibuat_oleh       INTEGER REFERENCES users(id),
  created_at        TIMESTAMPTZ DEFAULT NOW()
);

-- Setiap sesi_panen HANYA boleh masuk 1 invoice (UNIQUE sesi_panen_id) — mencegah tagih ganda.
-- nilai_jual_dasar = snapshot sesi_panen.nilai_jual (harga dasar) saat masuk invoice — dasar
-- perhitungan margin_kolektif (FR-D13) tanpa perlu re-join sesi_panen tiap kali dihitung.
CREATE TABLE IF NOT EXISTS invoice_pt_detail (
  id                SERIAL PRIMARY KEY,
  invoice_id        INTEGER NOT NULL REFERENCES invoice_pt(id),
  sesi_panen_id     INTEGER NOT NULL REFERENCES sesi_panen(id) UNIQUE,
  pemilik_id        INTEGER NOT NULL REFERENCES users(id),
  berat_bersih_kg   NUMERIC(10,2) NOT NULL,
  nilai_jual_dasar  NUMERIC(15,0) NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_invoice_pt_detail_invoice ON invoice_pt_detail(invoice_id);

CREATE TABLE IF NOT EXISTS pembayaran_pt (
  id                SERIAL PRIMARY KEY,
  invoice_id        INTEGER NOT NULL REFERENCES invoice_pt(id),
  jumlah_dibayar    NUMERIC(15,0) NOT NULL CHECK (jumlah_dibayar > 0),
  tanggal_bayar     DATE NOT NULL,
  metode            TEXT,                        -- transfer bank, cek, tunai — pencatatan manual, BUKAN payment gateway
  bukti_url         TEXT,
  catatan           TEXT,
  dicatat_oleh      INTEGER REFERENCES users(id),
  created_at        TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_pembayaran_pt_invoice ON pembayaran_pt(invoice_id);

-- ============================================================
-- v10: Modul Pemberdayaan Ekonomi & Keuangan — SHU Final (Fase 2.3)
-- Lihat docs/PRD-fase2.md §3 untuk FR lengkap & rasional.
-- ============================================================

CREATE TABLE IF NOT EXISTS simpanan_anggota (
  id                SERIAL PRIMARY KEY,
  pemilik_id        INTEGER NOT NULL REFERENCES users(id),
  jenis             TEXT NOT NULL CHECK (jenis IN ('pokok','wajib','sukarela')),
  tipe_transaksi    TEXT NOT NULL CHECK (tipe_transaksi IN ('setor','tarik')),
  jumlah            NUMERIC(15,0) NOT NULL CHECK (jumlah > 0),
  tanggal           DATE NOT NULL,
  keterangan        TEXT,
  dicatat_oleh      INTEGER REFERENCES users(id),
  created_at        TIMESTAMPTZ DEFAULT NOW()
);
-- Saldo TIDAK disimpan sebagai kolom — selalu dihitung SUM(setor) - SUM(tarik) per pemilik per
-- jenis di shuHelper.js, supaya auditable dan tidak ada risiko saldo "drift" dari bug update.

CREATE INDEX IF NOT EXISTS idx_simpanan_pemilik ON simpanan_anggota(pemilik_id);

-- Rasio alokasi SHU (60% dari kontribusi panen, 40% dari partisipasi simpanan) dikonfirmasi
-- sebagai default FINAL 17 Jul 2026 (bukan placeholder) — boleh diubah Admin lewat
-- PUT /api/admin/koperasi-config kalau AD/ART koperasi riil menetapkan angka lain.
ALTER TABLE koperasi_config ADD COLUMN IF NOT EXISTS rasio_shu_dari_panen_persen NUMERIC(5,2) DEFAULT 60;
ALTER TABLE koperasi_config ADD COLUMN IF NOT EXISTS rasio_shu_dari_simpanan_persen NUMERIC(5,2) DEFAULT 40;

CREATE TABLE IF NOT EXISTS shu_final (
  id                            SERIAL PRIMARY KEY,
  tahun_buku                    INTEGER NOT NULL,
  pemilik_id                    INTEGER NOT NULL REFERENCES users(id),
  total_kg_kontribusi           NUMERIC(12,2) NOT NULL,
  persen_kontribusi_panen       NUMERIC(6,3) NOT NULL,
  total_simpanan_tahun_ini      NUMERIC(15,0) NOT NULL,
  persen_partisipasi_simpanan   NUMERIC(6,3) NOT NULL,
  total_shu_pool_tahunan        NUMERIC(15,0) NOT NULL,   -- = margin_kolektif (invoice LUNAS tahun itu) dikurangi biaya operasional koperasi (input manual Admin)
  shu_dari_panen                NUMERIC(15,0) NOT NULL,
  shu_dari_simpanan             NUMERIC(15,0) NOT NULL,
  potongan_cicilan_pinjaman     NUMERIC(15,0) NOT NULL DEFAULT 0,
  shu_final_diterima            NUMERIC(15,0) NOT NULL,   -- shu_dari_panen + shu_dari_simpanan - potongan_cicilan_pinjaman
  catatan_koreksi               TEXT,                     -- wajib diisi kalau Admin koreksi manual sebelum sahkan (FR-E08)
  status_pembayaran             TEXT NOT NULL DEFAULT 'draft'
                                CHECK (status_pembayaran IN ('draft','disahkan_rat','dibayar')),
  tanggal_dibayar                DATE,
  created_at                    TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (tahun_buku, pemilik_id)
);

-- ============================================================
-- v11: Modul Peningkatan Kapasitas & Saprotan (Fase 2.4)
-- Lihat docs/PRD-fase2.md §4 untuk FR lengkap & rasional.
-- ============================================================

CREATE TABLE IF NOT EXISTS inventaris_saprotan (
  id                    SERIAL PRIMARY KEY,
  nama_item             TEXT NOT NULL,
  kategori              TEXT NOT NULL CHECK (kategori IN ('pupuk','obat_hama','lainnya')),
  satuan                TEXT NOT NULL,             -- kg, liter, sak
  stok_saat_ini         NUMERIC(12,2) NOT NULL DEFAULT 0,
  harga_per_satuan      NUMERIC(12,0) NOT NULL,    -- harga koperasi ke anggota (bisa disubsidi)
  stok_minimum_alert    NUMERIC(12,2) DEFAULT 0,
  created_at            TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS mutasi_saprotan (
  id                      SERIAL PRIMARY KEY,
  item_id                 INTEGER NOT NULL REFERENCES inventaris_saprotan(id),
  tipe                    TEXT NOT NULL CHECK (tipe IN ('masuk','keluar')),
  jumlah                  NUMERIC(12,2) NOT NULL CHECK (jumlah > 0),
  pemilik_id              INTEGER REFERENCES users(id),        -- NULL jika 'masuk' (restock dari supplier)
  pengajuan_pinjaman_id   INTEGER,                              -- FK ditambahkan setelah tabel di bawah dibuat
  tanggal                 DATE NOT NULL,
  dicatat_oleh            INTEGER REFERENCES users(id),
  created_at              TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS pengajuan_pinjaman (
  id                    SERIAL PRIMARY KEY,
  pemilik_id            INTEGER NOT NULL REFERENCES users(id),
  jenis                 TEXT NOT NULL CHECK (jenis IN ('modal_tunai','saprotan')),
  item_id               INTEGER REFERENCES inventaris_saprotan(id),   -- wajib diisi jika jenis='saprotan'
  jumlah_diminta        NUMERIC(12,2) NOT NULL,     -- Rupiah utk modal_tunai, kuantitas utk saprotan
  nilai_rupiah          NUMERIC(15,0) NOT NULL,     -- total nilai pinjaman dalam Rupiah
  tujuan                TEXT,
  status                TEXT NOT NULL DEFAULT 'diajukan'
                        CHECK (status IN ('diajukan','disetujui','ditolak','disalurkan','lunas','macet')),
  jumlah_cicilan        INTEGER NOT NULL DEFAULT 1, -- dalam satuan "tahun buku SHU", bukan bulan
  sumber_potongan       TEXT NOT NULL DEFAULT 'shu_tahunan' CHECK (sumber_potongan IN ('shu_tahunan')),
  catatan_admin         TEXT,
  disetujui_oleh        INTEGER REFERENCES users(id),
  created_at            TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE mutasi_saprotan
  DROP CONSTRAINT IF EXISTS fk_mutasi_pinjaman;
ALTER TABLE mutasi_saprotan
  ADD CONSTRAINT fk_mutasi_pinjaman FOREIGN KEY (pengajuan_pinjaman_id) REFERENCES pengajuan_pinjaman(id);

CREATE TABLE IF NOT EXISTS cicilan_pinjaman (
  id                    SERIAL PRIMARY KEY,
  pinjaman_id           INTEGER NOT NULL REFERENCES pengajuan_pinjaman(id),
  cicilan_ke            INTEGER NOT NULL,
  tahun_buku_jatuh_tempo INTEGER NOT NULL,
  jumlah_wajib          NUMERIC(15,0) NOT NULL,
  jumlah_terpotong      NUMERIC(15,0) NOT NULL DEFAULT 0,
  shu_final_id_sumber   INTEGER REFERENCES shu_final(id),  -- diisi otomatis saat SHU memotong cicilan ini (FR-SAP12) — batch SHU TERAKHIR yang menyentuh baris ini, bukan satu-satunya sumber (lihat pembayaran_mandiri_pinjaman)
  status                TEXT NOT NULL DEFAULT 'belum_jatuh_tempo'
                        CHECK (status IN ('belum_jatuh_tempo','lunas','terpotong_sebagian','gagal_potong')),
  created_at            TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (pinjaman_id, cicilan_ke)
);

CREATE INDEX IF NOT EXISTS idx_cicilan_pinjaman_jatuh_tempo ON cicilan_pinjaman(tahun_buku_jatuh_tempo, status);

-- Pembayaran cicilan sukarela oleh Pemilik dari uang panen harian sendiri — terpisah dari
-- potongan otomatis SHU tahunan (FR-SAP12). Dicatat manual, BUKAN payment gateway (DC-11).
CREATE TABLE IF NOT EXISTS pembayaran_mandiri_pinjaman (
  id                SERIAL PRIMARY KEY,
  pinjaman_id       INTEGER NOT NULL REFERENCES pengajuan_pinjaman(id),
  jumlah            NUMERIC(15,0) NOT NULL CHECK (jumlah > 0),
  tanggal           DATE NOT NULL,
  keterangan        TEXT,
  dicatat_oleh      INTEGER REFERENCES users(id),   -- Pemilik yang bersangkutan, atau Admin atas nama Pemilik
  created_at        TIMESTAMPTZ DEFAULT NOW()
);
-- Alokasi: tiap pembayaran mandiri diterapkan ke cicilan_pinjaman ber-status BUKAN 'lunas' dengan
-- tahun_buku_jatuh_tempo PALING AWAL dulu (waterfall) — lihat alokasikanPembayaranMandiri()
-- di backend/js/saprotanHelper.js. jumlah_terpotong pada cicilan_pinjaman jadi akumulasi dari
-- DUA sumber (potongan SHU otomatis + pembayaran mandiri).
