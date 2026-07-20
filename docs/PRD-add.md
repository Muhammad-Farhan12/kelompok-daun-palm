# PALM PRD — Lampiran Fase 2: Sistem Koperasi Utuh

| Field | Detail |
|---|---|
| **Versi** | v3.1 |
| **Tanggal** | 17 Juli 2026 |
| **Diturunkan dari** | PALM PRD v2.2 §13 (Roadmap Fase Berikutnya) |
| **Status** | 4 keputusan bisnis kritis dikonfirmasi (§5.2, 5.3, 5.5, 5.6) — sisa 3 pertanyaan terbuka (§5.1, 5.4, 5.7) sebelum sprint planning |
| **Cakupan** | Fase 2.1 Manajemen Kemitraan · Fase 2.2 Distribusi & Penjualan ke PT · Fase 2.3 Pemberdayaan Ekonomi (SHU Full) · Fase 2.4 Peningkatan Kapasitas & Saprotan |
| **Tidak dicakup** | Fase 2.5 (Integrasi Aktor Lanjutan — multi-koperasi/multi-PT, notifikasi silang) tetap di luar scope dokumen ini |

---

## 0. Prinsip Desain Wajib — Batasan Peran Koperasi vs Pemilik

Ini konstrain bisnis paling penting di seluruh dokumen ini dan **membatalkan pendekatan "Admin mengelola semua"** yang lazim di aplikasi manajemen kebun korporat. PALM adalah kebun **swadaya berklaster**: Pemilik Kebun adalah manajer independen atas lahannya sendiri (menugaskan mandor, membayar upah pekerja harian, merawat kebun). Koperasi **tidak pernah** ikut campur operasional harian itu.

Konsekuensi konkret untuk desain Fase 2 (diberi ID baru, menyambung DC-07/DC-08/DC-09 di PRD v2.2 §10):

| ID | Prinsip | Implikasi Teknis |
|---|---|---|
| **DC-10** | **Koperasi tidak pernah menulis data operasional lahan Pemilik** | Modul Fase 2 TIDAK BOLEH punya endpoint yang mengubah `lahan`, `sesi_panen`, `ancak_pekerja`, atau assignment mandor. Semua akses Admin ke data itu tetap read-only agregat (mengikuti DC-07 yang sudah ada) |
| **DC-11** | **Transaksi finansial Koperasi↔Pemilik terpisah total dari cash flow harian kebun** | Simpanan, pinjaman, dan SHU dicatat di tabel keuangan koperasi sendiri (§3, §4). Tidak pernah memotong atau menyentuh `upah_mandor`/`upah_pekerja` di `sesi_panen` — itu urusan Pemilik ke pekerjanya, bukan urusan koperasi |
| **DC-12** | **Status keanggotaan administratif ≠ izin operasional** | Pemilik berstatus `pending` di modul keanggotaan (§1) tetap bisa input panen & pakai semua fitur MVP. Status keanggotaan hanya menentukan kelayakan menerima SHU/pinjaman/subsidi — **bukan** gerbang akses aplikasi. *(❓ Ini asumsi saya — perlu dikonfirmasi ke stakeholder koperasi, lihat §5.1)* |
| **DC-13** | **Koperasi memfasilitasi, tidak mengeksekusi kebutuhan lapangan** | Modul Saprotan (§4) menyalurkan pupuk/modal berdasarkan pengajuan Pemilik — koperasi tidak menentukan kapan/berapa pupuk dipakai di kebun. Itu tetap keputusan agronomis Pemilik |

---

## 1. Modul 2.1 — Manajemen Kemitraan Formal

### 1.1 Tujuan
Mengubah "anggota koperasi" dari konsep implisit (siapapun yang punya lahan terverifikasi, per FR-K01 lama) menjadi **status keanggotaan eksplisit** dengan siklus hidup (pending → aktif → nonaktif/keluar), nomor anggota, kelas anggota, dan kontrak digital — prasyarat legal untuk modul keuangan di §3 (SHU/simpanan/pinjaman hanya boleh mengalir ke anggota yang sah).

### 1.2 Entitas Data Baru

```sql
CREATE TABLE keanggotaan (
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

CREATE TABLE kontrak_keanggotaan (
  id                      SERIAL PRIMARY KEY,
  keanggotaan_id          INTEGER NOT NULL REFERENCES keanggotaan(id),
  versi_template          TEXT NOT NULL,           -- versi teks kontrak standar koperasi saat itu
  isi_kontrak_snapshot    TEXT NOT NULL,           -- snapshot lengkap teks kontrak — TIDAK berubah walau template direvisi (audit trail)
  status                  TEXT NOT NULL DEFAULT 'menunggu_ttd'
                          CHECK (status IN ('menunggu_ttd','disetujui','ditolak','berakhir')),
  disetujui_at            TIMESTAMPTZ,
  bukti_persetujuan       TEXT,                    -- checkbox + timestamp + device info (e-signature sederhana, BUKAN PKI/tanda tangan digital resmi)
  created_at              TIMESTAMPTZ DEFAULT NOW()
);
```

> **Dampak ke fitur existing**: `v_koperasi_stats_bulan_ini.total_anggota_aktif` (PRD v2.2 §9.5) saat ini dihitung dari `lahan.status_verifikasi='verified'`. Setelah modul ini jalan, definisi **harus** diubah jadi `keanggotaan.status='aktif'` — anggota bisa punya lahan verified tapi belum resmi jadi anggota koperasi (belum tanda tangan kontrak). Ini perubahan breaking pada view yang sudah ada, wajib migration terpisah + regression test terhadap FR-K01.

### 1.3 Functional Requirements

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-M01 | Sistem | Membuat baris `keanggotaan` status `pending` otomatis saat Pemilik pertama kali register (FR-003) | Registrasi Pemilik baru | M |
| FR-M02 | Admin | Menampilkan daftar semua calon/anggota dengan filter status (pending/aktif/nonaktif/keluar) dan pencarian nama | Menu "Kemitraan" | M |
| FR-M03 | Admin | Menyetujui pendaftaran: sistem generate `nomor_anggota` otomatis (sequential per tahun), set `tanggal_bergabung`, status tetap `pending` sampai kontrak ditandatangani | Admin klik "Setujui" di detail calon anggota | M |
| FR-M04 | Sistem | Membuat `kontrak_keanggotaan` baru berstatus `menunggu_ttd` dari template aktif saat keanggotaan disetujui Admin | Setelah FR-M03 | M |
| FR-M05 | Pemilik | Melihat isi kontrak keanggotaan dan menyetujuinya via checkbox + tombol "Saya Setuju" | Pemilik buka notifikasi "Kontrak Menunggu Persetujuan" | M |
| FR-M06 | Sistem | Mengubah `keanggotaan.status` jadi `aktif` otomatis saat `kontrak_keanggotaan.status` jadi `disetujui` | Setelah FR-M05 | M |
| FR-M07 | Admin | Menandai anggota `nonaktif` (sementara, misal lahan bermasalah) atau `keluar` (permanen) dengan catatan alasan wajib diisi | Detail anggota → "Ubah Status" | M |
| FR-M08 | Sistem | Menolak SEMUA transaksi finansial baru (pinjaman baru, SHU tahun berjalan) untuk anggota berstatus `nonaktif`/`keluar` — tapi TIDAK memblokir input panen/operasional (lihat DC-12) | Setiap request ke endpoint modul §3 dan §4 | M |
| FR-M09 | Pemilik | Menampilkan halaman "Profil Keanggotaan": nomor anggota, kelas anggota, tanggal bergabung, status kontrak, link lihat isi kontrak yang ditandatangani | Menu profil Pemilik | M |
| FR-M10 | Admin | Menetapkan kelas anggota (`biasa`/`pengurus`/`kehormatan`) — dipakai sebagai filter di modul lain, bukan pembeda hak akses aplikasi | Detail anggota | S |
| FR-M11 | Admin | Mengelola template kontrak keanggotaan (buat versi baru, versi lama tetap tersimpan untuk kontrak yang sudah ditandatangani) | Menu "Template Kontrak" | C |
| FR-M12 | Sistem | Mengirim notifikasi ke Pemilik saat status keanggotaannya berubah (disetujui, kontrak menunggu, nonaktif) | Setiap perubahan status | S |

### 1.4 User Workflow — Onboarding Anggota Baru

**Goal**: Pemilik baru daftar → diverifikasi Admin → tanda tangan kontrak digital → resmi jadi anggota aktif, tanpa pernah terhalang dari fitur operasional selama proses berjalan.

| # | Langkah |
|---|---|
| 1 | Pemilik register akun (alur existing, FR-003) → `keanggotaan` dibuat otomatis status `pending` |
| 2 | Pemilik langsung bisa pakai app penuh: tambah lahan, lihat dashboard — **tidak menunggu approval** (DC-12) |
| 3 | Admin buka menu "Kemitraan" → lihat daftar `pending` → review profil + lahan Pemilik |
| 4 | Admin klik "Setujui" → sistem generate nomor anggota `KOP-2026-00XX`, buat kontrak dari template aktif |
| 5 | Pemilik dapat notifikasi "Kontrak Menunggu Persetujuan" → buka halaman kontrak → baca → centang "Saya Setuju" |
| 6 | Sistem set `kontrak_keanggotaan.status = disetujui`, `keanggotaan.status = aktif` |
| 7 | Card Status Koperasi & Dashboard Koperasi Admin sekarang menghitung Pemilik ini sebagai anggota aktif |

**Decision Points**:

| Kondisi | Jika Ya | Jika Tidak |
|---|---|---|
| Pemilik punya lahan terverifikasi saat diajukan? | Admin bisa langsung setujui | Admin bisa tetap setujui (keanggotaan tidak mensyaratkan lahan verified — dua hal terpisah) tapi disarankan tunda sampai verifikasi selesai *(❓ perlu keputusan bisnis)* |
| Pemilik menolak kontrak? | `kontrak_keanggotaan.status = ditolak`, Admin bisa kirim ulang versi revisi | — |
| Anggota nonaktif ingin aktif lagi? | Admin ubah status manual ke `aktif` tanpa kontrak baru (kontrak lama masih berlaku) | Kalau `keluar` (permanen), harus proses pendaftaran ulang dari awal |

---

## 2. Modul 2.2 — Distribusi & Penjualan ke PT

### 2.1 Tujuan
Koperasi menagih PT secara resmi (bukan lagi informal) berdasarkan agregasi tonase seluruh anggota dalam suatu periode, dan melacak pembayaran PT masuk ke rekening koperasi — dasar untuk menghitung SHU riil di §3 (bukan cuma simulasi).

### 2.2 Entitas Data Baru

```sql
CREATE TABLE invoice_pt (
  id                SERIAL PRIMARY KEY,
  nomor_invoice     TEXT UNIQUE NOT NULL,        -- format 'INV/KOP/2026/07/0001'
  periode_mulai     DATE NOT NULL,
  periode_selesai   DATE NOT NULL,
  total_berat_kg    NUMERIC(12,2) NOT NULL,
  harga_per_kg      NUMERIC(10,2) NOT NULL,      -- harga final yang dinegosiasikan dgn PT untuk invoice ini
  total_tagihan     NUMERIC(15,0) NOT NULL,      -- total_berat_kg * harga_per_kg
  status            TEXT NOT NULL DEFAULT 'draft'
                    CHECK (status IN ('draft','terkirim','dibayar_sebagian','lunas','dibatalkan')),
  file_pdf_url      TEXT,
  dibuat_oleh       INTEGER REFERENCES users(id),
  created_at        TIMESTAMPTZ DEFAULT NOW()
);

-- Setiap sesi_panen HANYA boleh masuk 1 invoice (UNIQUE sesi_panen_id) — mencegah tagih ganda
CREATE TABLE invoice_pt_detail (
  id                SERIAL PRIMARY KEY,
  invoice_id        INTEGER NOT NULL REFERENCES invoice_pt(id),
  sesi_panen_id     INTEGER NOT NULL REFERENCES sesi_panen(id) UNIQUE,
  pemilik_id        INTEGER NOT NULL REFERENCES users(id),
  berat_bersih_kg   NUMERIC(10,2) NOT NULL
);

CREATE TABLE pembayaran_pt (
  id                SERIAL PRIMARY KEY,
  invoice_id        INTEGER NOT NULL REFERENCES invoice_pt(id),
  jumlah_dibayar    NUMERIC(15,0) NOT NULL CHECK (jumlah_dibayar > 0),
  tanggal_bayar     DATE NOT NULL,
  metode            TEXT,                        -- transfer bank, cek, tunai — pencatatan manual, BUKAN payment gateway
  bukti_url         TEXT,
  dicatat_oleh      INTEGER REFERENCES users(id),
  created_at        TIMESTAMPTZ DEFAULT NOW()
);
```

> **✅ Dikonfirmasi (17 Jul 2026)**: `harga_per_kg` invoice **boleh berbeda** dari `harga_tbs` yang dipakai di `sesi_panen` — tidak ada validasi pemblokiran. Konsekuensi tambahan dari keputusan ini (bukan cuma "boleh beda", tapi perubahan cara mengedukasi anggota): **field `harga_tbs` yang ditampilkan ke Mandor/Pemilik harus di-relabel dari "Harga TBS/kg" menjadi "Harga Dasar Koperasi"** di seluruh UI mobile (kolom database `harga_tbs` sendiri **tidak** direname, hanya label tampilan). Tujuannya: sejak awal anggota paham bahwa angka harian yang mereka lihat adalah harga dasar/lantai, bukan harga jual final — dan selisih ("margin kolektif") antara `harga_per_kg` invoice dan harga dasar itulah yang menjadi sumber utama SHU pool (lihat §3.2 untuk formula `total_shu_pool_tahunan` yang sudah disesuaikan). Lihat FR-D12 baru di bawah dan dampak ke kode existing di §6.

### 2.3 Functional Requirements

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-D01 | Admin | Menampilkan daftar sesi panen dalam rentang tanggal yang **belum** masuk invoice manapun (belum ada baris di `invoice_pt_detail`) | Menu "Buat Invoice" → pilih periode | M |
| FR-D02 | Sistem | Menghitung total berat bersih dari sesi terpilih dan menyarankan `harga_per_kg` default = rata-rata `harga_tbs` snapshot berlaku di periode tersebut (bisa diedit Admin) | Setelah periode dipilih | M |
| FR-D03 | Admin | Membuat invoice draft: generate `nomor_invoice` otomatis, insert semua sesi terpilih ke `invoice_pt_detail` (atomik — gagal semua jika ada sesi yang ternyata sudah terpakai invoice lain) | Admin klik "Buat Invoice" | M |
| FR-D04 | Sistem | Menolak membuat invoice jika ada sesi panen yang `is_locked=FALSE` (belum lewat 15 menit lock, masih bisa berubah) — cegah tagih data yang belum final | Saat FR-D03 divalidasi | M |
| FR-D05 | Sistem | Men-generate file PDF invoice resmi (kop koperasi, rincian per anggota/lahan, total, nomor invoice, tanggal) | Admin klik "Generate PDF" pada invoice draft | M |
| FR-D06 | Admin | Mengubah status invoice ke `terkirim` (menandai sudah dikirim manual ke PT via email/fisik — sistem tidak mengirim otomatis ke PT) | Admin klik "Tandai Terkirim" | M |
| FR-D07 | Admin | Mencatat pembayaran masuk dari PT (jumlah, tanggal, metode, upload bukti transfer) — bisa dicatat bertahap (cicilan PT) | Menu detail invoice → "Catat Pembayaran" | M |
| FR-D08 | Sistem | Mengubah status invoice otomatis: `dibayar_sebagian` jika total `pembayaran_pt` < `total_tagihan`, `lunas` jika sama/lebih | Setiap kali FR-D07 dijalankan | M |
| FR-D09 | Admin | Membatalkan invoice draft (belum `terkirim`) — mengembalikan sesi panen ke pool "belum ditagih" | Invoice masih draft | S |
| FR-D10 | Admin | Menampilkan dashboard rekonsiliasi: total `nilai_jual` seluruh `sesi_panen` (harga per Pemilik) vs total `total_tagihan` seluruh invoice (harga riil ke PT) — deteksi selisih | Menu "Rekonsiliasi" | S |
| FR-D11 | Admin | Mengekspor daftar invoice + status pembayaran periode tertentu (CSV) untuk laporan pengurus | Tombol ekspor | C |
| FR-D12 | Sistem/Mobile | Mengganti seluruh label UI terkait `harga_tbs` dari "Harga TBS/kg" (atau variasi sejenis) menjadi **"Harga Dasar Koperasi"**, disertai info singkat/tooltip: "Selisih dari harga jual final ke pabrik masuk ke Pool SHU tahunan Anda" | Setiap tampilan harga di `timbang_screen.dart`, `upah_calc_card.dart`, `admin_dashboard_screen.dart`, dan layar dashboard Pemilik terkait harga | M |
| FR-D13 | Sistem | Menghitung `margin_kolektif` per invoice = `total_tagihan` − Σ `nilai_jual` (harga dasar) dari `sesi_panen` yang termasuk invoice tsb, ditampilkan di dashboard Rekonsiliasi (FR-D10) sebagai basis transparansi sumber SHU pool | Menu "Rekonsiliasi" | S |

### 2.4 User Workflow — Tagih PT & Lacak Pembayaran

**Goal**: Admin tutup periode (mis. 2 minggu) → tagih PT resmi dengan PDF → uang masuk terlacak sampai lunas.

| # | Langkah |
|---|---|
| 1 | Admin buka menu "Buat Invoice" → pilih rentang tanggal (mis. 1–15 Juli) |
| 2 | Sistem tampilkan semua sesi panen terkunci (`is_locked=TRUE`) di rentang itu yang belum ditagih, total kg, harga rata-rata usulan |
| 3 | Admin cek/edit harga per kg final (hasil negosiasi PT) → klik "Buat Invoice" |
| 4 | Sistem generate nomor invoice, kunci sesi-sesi itu ke invoice ini (tidak bisa dipakai invoice lain) |
| 5 | Admin klik "Generate PDF" → preview → download/kirim manual ke PT |
| 6 | Admin tandai invoice `terkirim` |
| 7 | Saat PT transfer, Admin buka invoice → "Catat Pembayaran" → isi jumlah + bukti |
| 8 | Sistem update status invoice otomatis (`dibayar_sebagian`/`lunas`) |
| 9 | Data total tagihan yang `lunas` menjadi basis pool pendapatan riil koperasi untuk kalkulasi SHU tahunan (§3) |

**Edge Cases**:

| Kondisi | Respons Sistem |
|---|---|
| Sesi panen belum lewat lock 15 menit saat periode invoice dibuat | Sesi itu dikecualikan otomatis dari invoice ini, masuk ke invoice periode berikutnya |
| PT bayar lebih dari `total_tagihan` (kelebihan bayar) | Sistem tetap set status `lunas`, selisih lebih dicatat di `catatan` — tidak auto-refund (proses manual di luar sistem) |
| Invoice sudah `terkirim` tapi Admin menemukan sesi yang terlewat | Tidak bisa ditambahkan ke invoice yang sama — buat invoice tambahan/koreksi terpisah untuk sesi tersebut |

---

## 3. Modul 2.3 — Pemberdayaan Ekonomi & Keuangan (SHU Final)

### 3.1 Tujuan
Mengganti **simulasi** SHU bulanan (PRD v2.2 §3, berbasis `MONTHLY_SHU_POOL` yang diketik manual Admin) dengan **perhitungan final tahunan** yang riil: berbasis kontribusi hasil panen aktual + partisipasi simpanan anggota, siap disahkan di RAT dan dibayarkan. Simulasi bulanan yang sudah ada **tetap dipakai apa adanya** sebagai perkiraan berjalan — modul ini menambah lapisan final di akhir tahun buku, tidak menggantikannya.

### 3.2 Entitas Data Baru

```sql
CREATE TABLE simpanan_anggota (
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
-- Saldo TIDAK disimpan sebagai kolom — selalu dihitung SUM(setor) - SUM(tarik) per pemilik per jenis,
-- supaya auditable dan tidak ada risiko saldo "drift" dari bug update.

-- Rasio alokasi SHU (mis. 60% dari kontribusi panen, 40% dari partisipasi simpanan) HARUS
-- datang dari AD/ART koperasi riil, bukan angka yang dihardcode developer.
ALTER TABLE koperasi_config ADD COLUMN IF NOT EXISTS rasio_shu_dari_panen_persen NUMERIC(5,2) DEFAULT 60;
ALTER TABLE koperasi_config ADD COLUMN IF NOT EXISTS rasio_shu_dari_simpanan_persen NUMERIC(5,2) DEFAULT 40;

CREATE TABLE shu_final (
  id                            SERIAL PRIMARY KEY,
  tahun_buku                    INTEGER NOT NULL,
  pemilik_id                    INTEGER NOT NULL REFERENCES users(id),
  total_kg_kontribusi           NUMERIC(12,2) NOT NULL,
  persen_kontribusi_panen       NUMERIC(6,3) NOT NULL,
  total_simpanan_tahun_ini      NUMERIC(15,0) NOT NULL,
  persen_partisipasi_simpanan   NUMERIC(6,3) NOT NULL,
  total_shu_pool_tahunan        NUMERIC(15,0) NOT NULL,   -- = Σ margin_kolektif (FR-D13) invoice LUNAS tahun itu, dikurangi biaya operasional koperasi (input manual Admin) — BUKAN total_tagihan mentah, karena porsi harga dasar sudah "milik" Pemilik (lihat §2.2 keputusan 17 Jul 2026)
  shu_dari_panen                NUMERIC(15,0) NOT NULL,
  shu_dari_simpanan             NUMERIC(15,0) NOT NULL,
  potongan_cicilan_pinjaman     NUMERIC(15,0) NOT NULL DEFAULT 0,
  shu_final_diterima            NUMERIC(15,0) NOT NULL,   -- shu_dari_panen + shu_dari_simpanan - potongan_cicilan_pinjaman
  status_pembayaran             TEXT NOT NULL DEFAULT 'draft'
                                CHECK (status_pembayaran IN ('draft','disahkan_rat','dibayar')),
  tanggal_dibayar                DATE,
  created_at                    TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (tahun_buku, pemilik_id)
);
```

> **✅ Dikonfirmasi (17 Jul 2026)**: Rasio 60% dari kontribusi panen / 40% dari partisipasi simpanan dipakai sebagai default final di `koperasi_config` (bukan sekadar placeholder) — nilai di atas tidak perlu diganti developer. Boleh diubah lagi lewat FR-E-config (Admin edit `koperasi_config`) jika suatu saat AD/ART koperasi riil menetapkan angka lain.
>
> **❓ Masih terbuka**: `total_shu_pool_tahunan` kini dihitung dari Σ `margin_kolektif` (§2.3 FR-D13), bukan `total_tagihan` mentah — ini menjawab sebagian dari mana "surplus" berasal. Tapi **biaya operasional koperasi tidak dicatat di sistem manapun** (gaji staf admin, biaya gudang saprotan, dll) sehingga tetap harus dikurangkan manual oleh Admin sebagai satu angka per tahun untuk MVP Fase 2. Apakah ini cukup, atau perlu modul pembukuan operasional koperasi terpisah? (tetap §5.4)

### 3.3 Functional Requirements

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-E01 | Admin | Mencatat setoran/tarikan simpanan anggota (pokok/wajib/sukarela) manual per transaksi | Menu "Simpanan Anggota" | M |
| FR-E02 | Pemilik | Melihat saldo simpanan sendiri per jenis + riwayat transaksi | Menu "Simpanan Saya" | M |
| FR-E03 | Admin | Menetapkan besaran simpanan pokok (sekali) & wajib (berkala, mis. bulanan) sebagai referensi — bukan auto-debit, tetap dicatat manual per transaksi (DC-11: tidak ada payment gateway) | Menu Kelola Koperasi | S |
| FR-E04 | Admin | Menutup buku tahunan: memicu kalkulasi draft `shu_final` untuk SEMUA anggota berstatus `aktif` sekaligus | Admin klik "Hitung SHU Tahun [X]" | M |
| FR-E05 | Sistem | Menghitung `persen_kontribusi_panen` = total kg kontribusi anggota tahun itu ÷ total kg koperasi tahun itu (dari `sesi_panen`, BUKAN estimasi) | Saat FR-E04 | M |
| FR-E06 | Sistem | Menghitung `persen_partisipasi_simpanan` = total simpanan anggota tahun itu ÷ total simpanan seluruh anggota aktif tahun itu | Saat FR-E04 | M |
| FR-E07 | Sistem | Menghitung `shu_dari_panen` & `shu_dari_simpanan` sesuai rasio di `koperasi_config`, lalu kurangi `potongan_cicilan_pinjaman` jatuh tempo tahun itu (lihat §4.3 FR-SAP12) untuk dapat `shu_final_diterima` | Saat FR-E04 | M |
| FR-E08 | Admin | Meninjau & mengoreksi manual hasil draft per anggota sebelum disahkan (kasus khusus, sengketa data) dengan catatan wajib | Tabel hasil SHU draft | M |
| FR-E09 | Admin | Mengesahkan hasil SHU (`status_pembayaran → disahkan_rat`) — setelah disahkan, baris `shu_final` **terkunci**, tidak bisa diedit lagi kecuali oleh proses reversal khusus | Admin klik "Sahkan (Hasil RAT)" | M |
| FR-E10 | Admin | Mencatat pembayaran SHU aktual per anggota (`status_pembayaran → dibayar`, tanggal, metode) | Menu "Pembayaran SHU" | M |
| FR-E11 | Pemilik | Melihat laporan SHU final miliknya: breakdown kontribusi panen vs simpanan, potongan pinjaman (jika ada), nilai bersih diterima, status pembayaran, riwayat tahun-tahun sebelumnya | Menu "SHU Saya" | M |
| FR-E12 | Admin | Mengekspor laporan distribusi SHU seluruh anggota (CSV/PDF) untuk RAT | Tombol ekspor | M |
| FR-E13 | Sistem | Menampilkan disclaimer bahwa `shu_final` berstatus `draft` masih bisa berubah, hanya `disahkan_rat` yang final (konsisten dengan DC-08 simulasi bulanan yang sudah ada) | Tab SHU Final saat status draft | M |

### 3.4 User Workflow — Tutup Buku Tahunan & Distribusi SHU

**Goal**: Akhir tahun, Admin menghitung SHU riil seluruh anggota dari data aktual (bukan lagi simulasi), mengesahkannya di RAT, lalu membayar dan melapor ke tiap anggota.

| # | Langkah |
|---|---|
| 1 | Admin input total biaya operasional koperasi tahun berjalan (manual, sampai ada modul pembukuan terpisah) |
| 2 | Admin klik "Hitung SHU Tahun 2026" → sistem generate draft `shu_final` untuk semua anggota aktif |
| 3 | Admin review tabel hasil: kontribusi panen %, partisipasi simpanan %, potongan pinjaman (jika ada), nilai bersih |
| 4 | Admin ekspor laporan draft untuk dibawa ke Rapat Anggota Tahunan (RAT) |
| 5 | (Di RAT, offline) Pengurus & anggota membahas dan menyepakati angka final — bisa ada revisi manual |
| 6 | Admin input revisi (jika ada) di sistem → klik "Sahkan (Hasil RAT)" → semua baris terkunci |
| 7 | Sistem kirim notifikasi ke semua Pemilik: "SHU Tahun 2026 Anda telah disahkan: Rp X" |
| 8 | Admin proses pembayaran riil (transfer/tunai di luar sistem) → catat di sistem satu per satu |
| 9 | Pemilik buka "SHU Saya" → lihat breakdown lengkap + status "Sudah Dibayar" |

**Decision Points**:

| Kondisi | Jika Ya | Jika Tidak |
|---|---|---|
| Anggota punya pinjaman aktif dengan `sumber_potongan='shu_tahunan'`? | Cicilan jatuh tempo dipotong otomatis dari `shu_final_diterima` sebelum ditampilkan ke anggota | SHU penuh tanpa potongan |
| Anggota baru bergabung di tengah tahun? | `persen_kontribusi_panen` tetap dihitung proporsional dari kg yang benar-benar disetor (otomatis lebih kecil) — tidak perlu logika prorata tanggal khusus | — |
| Total simpanan koperasi tahun itu = 0 (belum ada modul ini dipakai sebelumnya)? | `shu_dari_simpanan` = 0 untuk semua, 100% SHU dari komponen kontribusi panen | — |

---

## 4. Modul 2.4 — Peningkatan Kapasitas & Saprotan

### 4.1 Tujuan
Koperasi menyediakan sarana produksi (pupuk, obat hama) dan modal ke anggota, dengan skema cicilan yang otomatis mengurangi SHU/estimasi SHU mereka di masa depan — **tanpa** melibatkan payment gateway atau bank (di luar scope MVP, sesuai DC-11 & batasan Asumsi PRD v2.2 §4.3).

> **✅ Dikonfirmasi (17 Jul 2026)**: "Estimasi panen atau SHU" dari brief awal diselesaikan jadi **dua mekanisme berdampingan**, bukan satu modul distribusi berkala baru: (1) **potongan wajib/otomatis** tetap hanya dari `shu_final` tahunan (satu-satunya sumber yang benar-benar tercatat sebagai pembayaran koperasi→anggota, per roadmap v2.2 §13), memakai simulasi bulanan berjalan (`estimasi_shu_rp`, PRD v2.2 §9.6) hanya untuk *ditampilkan* sebagai proyeksi; (2) **pembayaran mandiri/sukarela** — fitur baru "Bayar Cicilan Mandiri" (§4.2 tabel `pembayaran_mandiri_pinjaman`, §4.3 FR-SAP16–19) yang memungkinkan Pemilik mencicil kapan saja dari uang panen hariannya sendiri, dicatat manual (bukan integrasi otomatis ke `sesi_panen`, tetap sesuai DC-11). Modul "Distribusi Hasil Panen Berkala" terpisah **tidak diperlukan**.

### 4.2 Entitas Data Baru

```sql
CREATE TABLE inventaris_saprotan (
  id                    SERIAL PRIMARY KEY,
  nama_item             TEXT NOT NULL,
  kategori              TEXT NOT NULL CHECK (kategori IN ('pupuk','obat_hama','lainnya')),
  satuan                TEXT NOT NULL,             -- kg, liter, sak
  stok_saat_ini         NUMERIC(12,2) NOT NULL DEFAULT 0,
  harga_per_satuan      NUMERIC(12,0) NOT NULL,    -- harga koperasi ke anggota (bisa disubsidi)
  stok_minimum_alert    NUMERIC(12,2) DEFAULT 0,
  created_at            TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE mutasi_saprotan (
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

CREATE TABLE pengajuan_pinjaman (
  id                    SERIAL PRIMARY KEY,
  pemilik_id            INTEGER NOT NULL REFERENCES users(id),
  jenis                 TEXT NOT NULL CHECK (jenis IN ('modal_tunai','saprotan')),
  item_id               INTEGER REFERENCES inventaris_saprotan(id),   -- wajib diisi jika jenis='saprotan'
  jumlah_diminta        NUMERIC(12,2) NOT NULL,     -- Rupiah utk modal_tunai, kuantitas utk saprotan
  nilai_rupiah          NUMERIC(15,0) NOT NULL,     -- total nilai pinjaman dalam Rupiah
  tujuan                TEXT,
  status                TEXT NOT NULL DEFAULT 'diajukan'
                        CHECK (status IN ('diajukan','disetujui','ditolak','disalurkan','lunas','macet')),
  jumlah_cicilan        INTEGER NOT NULL DEFAULT 1, -- dalam satuan "tahun buku SHU", bukan bulan (lihat §4.1)
  sumber_potongan       TEXT NOT NULL DEFAULT 'shu_tahunan' CHECK (sumber_potongan IN ('shu_tahunan')),
  catatan_admin         TEXT,
  disetujui_oleh        INTEGER REFERENCES users(id),
  created_at            TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE mutasi_saprotan
  ADD CONSTRAINT fk_mutasi_pinjaman FOREIGN KEY (pengajuan_pinjaman_id) REFERENCES pengajuan_pinjaman(id);

CREATE TABLE cicilan_pinjaman (
  id                    SERIAL PRIMARY KEY,
  pinjaman_id           INTEGER NOT NULL REFERENCES pengajuan_pinjaman(id),
  cicilan_ke            INTEGER NOT NULL,
  tahun_buku_jatuh_tempo INTEGER NOT NULL,
  jumlah_wajib          NUMERIC(15,0) NOT NULL,
  jumlah_terpotong      NUMERIC(15,0) NOT NULL DEFAULT 0,
  shu_final_id_sumber   INTEGER REFERENCES shu_final(id),  -- diisi otomatis saat FR-E07 memotong cicilan ini
  status                TEXT NOT NULL DEFAULT 'belum_jatuh_tempo'
                        CHECK (status IN ('belum_jatuh_tempo','lunas','terpotong_sebagian','gagal_potong')),
  created_at            TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (pinjaman_id, cicilan_ke)
);

-- BARU (17 Jul 2026): pembayaran cicilan sukarela oleh Pemilik dari uang panen harian sendiri —
-- terpisah dari potongan otomatis SHU tahunan (FR-SAP12). Dicatat manual, BUKAN payment gateway
-- (DC-11 tetap berlaku), sama pola pencatatannya dengan simpanan_anggota/pembayaran_pt.
CREATE TABLE pembayaran_mandiri_pinjaman (
  id                SERIAL PRIMARY KEY,
  pinjaman_id       INTEGER NOT NULL REFERENCES pengajuan_pinjaman(id),
  jumlah            NUMERIC(15,0) NOT NULL CHECK (jumlah > 0),
  tanggal           DATE NOT NULL,
  keterangan        TEXT,
  dicatat_oleh      INTEGER REFERENCES users(id),   -- Pemilik yang bersangkutan, atau Admin atas nama Pemilik
  created_at        TIMESTAMPTZ DEFAULT NOW()
);
-- Alokasi: tiap pembayaran mandiri diterapkan ke cicilan_pinjaman ber-status BUKAN 'lunas' dengan
-- tahun_buku_jatuh_tempo PALING AWAL dulu (waterfall), menambah jumlah_terpotong baris itu sampai
-- jumlah_wajib terpenuhi, sisa (jika ada) diteruskan ke baris berikutnya. jumlah_terpotong pada
-- cicilan_pinjaman jadi akumulasi dari DUA sumber (potongan SHU otomatis + pembayaran mandiri) —
-- shu_final_id_sumber hanya mencatat batch SHU TERAKHIR yang menyentuh baris ini, bukan sumber tunggal.
```

### 4.3 Functional Requirements

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-SAP01 | Admin | Mengelola inventaris saprotan: tambah item, restock (`mutasi_saprotan` tipe `masuk`), lihat stok terkini | Menu "Gudang Saprotan" | M |
| FR-SAP02 | Sistem | Menampilkan alert saat `stok_saat_ini` ≤ `stok_minimum_alert` | Otomatis, dashboard admin | S |
| FR-SAP03 | Pemilik | Mengajukan pinjaman modal tunai atau saprotan: pilih jenis, jumlah, tujuan | Menu "Ajukan Pinjaman" |M |
| FR-SAP04 | Sistem | Menampilkan estimasi kapasitas bayar anggota ke Admin saat review: rata-rata kontribusi panen 6 bulan terakhir × harga TBS terkini (referensi kelayakan, bukan syarat otomatis-tolak) | Detail pengajuan (Admin) | S |
| FR-SAP05 | Admin | Menyetujui/menolak pengajuan dengan catatan, menentukan `jumlah_cicilan` (berapa tahun buku SHU cicilan dipotong) | Detail pengajuan | M |
| FR-SAP06 | Sistem | Saat disetujui & jenis `saprotan`: memvalidasi stok cukup, membuat `mutasi_saprotan` tipe `keluar`, mengurangi `stok_saat_ini` | Admin klik "Setujui & Salurkan" | M |
| FR-SAP07 | Sistem | Menolak persetujuan jika stok saprotan diminta > stok tersedia | Saat FR-SAP06 divalidasi | M |
| FR-SAP08 | Sistem | Membuat jadwal `cicilan_pinjaman` otomatis: bagi rata `nilai_rupiah` ke `jumlah_cicilan` baris, `tahun_buku_jatuh_tempo` dimulai tahun berjalan +1 dst | Setelah FR-SAP06/pinjaman modal tunai disalurkan | M |
| FR-SAP09 | Admin | Mencatat pinjaman modal tunai sebagai `disalurkan` (transfer dilakukan manual di luar sistem, sesuai DC-11) | Detail pengajuan modal tunai | M |
| FR-SAP10 | Pemilik | Melihat daftar pinjaman aktif miliknya: sisa pokok, jadwal cicilan per tahun, status tiap cicilan | Menu "Pinjaman Saya" | M |
| FR-SAP11 | Sistem | Menampilkan proyeksi "SHU bersih setelah potongan" di Card Status Koperasi (simulasi bulanan) jika anggota punya pinjaman aktif — estimasi, bukan potongan final | Card Status Koperasi, saat ada pinjaman aktif | S |
| FR-SAP12 | Sistem | Saat `shu_final` dihitung (FR-E07): mencari `cicilan_pinjaman` dengan `tahun_buku_jatuh_tempo` = tahun berjalan & status ≠ `lunas`, potong sebesar **sisa** `jumlah_wajib − jumlah_terpotong` (atau sisa `shu_dari_panen+shu_dari_simpanan` jika lebih kecil), update status jadi `lunas`/`terpotong_sebagian`/`gagal_potong` | Saat FR-E04/FR-E07 | M |
| FR-SAP13 | Sistem | Menandai `pengajuan_pinjaman.status = lunas` otomatis saat seluruh `cicilan_pinjaman` terkait berstatus `lunas` | Setelah FR-SAP12 atau FR-SAP17 | M |
| FR-SAP14 | Admin | Menandai pinjaman `macet` manual jika `gagal_potong` berulang (SHU anggota tidak cukup menutupi cicilan) — untuk tindak lanjut di luar sistem | Menu "Pinjaman Bermasalah" | S |
| FR-SAP15 | Admin | Mengekspor laporan pinjaman aktif & histori pelunasan (CSV) | Tombol ekspor | C |
| FR-SAP16 | Pemilik | Mencatat pembayaran cicilan mandiri (jumlah, tanggal, keterangan opsional) dari uang panen harian sendiri, di luar jadwal potongan SHU otomatis | Menu "Pinjaman Saya" → "Bayar Cicilan Mandiri" | M |
| FR-SAP17 | Sistem | Mengalokasikan `pembayaran_mandiri_pinjaman` ke `cicilan_pinjaman` ber-status ≠ `lunas` dengan `tahun_buku_jatuh_tempo` paling awal (waterfall), menambah `jumlah_terpotong`, update status; sisa pembayaran diteruskan ke baris berikutnya jika baris pertama sudah lunas | Setelah FR-SAP16 | M |
| FR-SAP18 | Pemilik | Menampilkan riwayat pembayaran per cicilan dengan sumber jelas ("Dipotong dari SHU Tahun X" vs "Bayar Mandiri tgl Y") di "Pinjaman Saya" | Menu "Pinjaman Saya" | S |
| FR-SAP19 | Sistem | Saat cicilan jatuh tempo (FR-SAP12) tidak tertutupi penuh (`terpotong_sebagian`/`gagal_potong`), menambahkan sisa kekurangan (`jumlah_wajib − jumlah_terpotong`) ke `jumlah_wajib` baris `cicilan_pinjaman` tahun berikutnya untuk pinjaman yang sama; jika baris itu adalah cicilan terakhir yang dijadwalkan, sistem membuat satu baris `cicilan_pinjaman` tambahan (`tahun_buku_jatuh_tempo` + 1) berisi sisa kekurangan | Setelah FR-SAP12, jika ada kekurangan | M |

### 4.4 User Workflow — Ajukan Pinjaman Saprotan & Auto-Potong Cicilan

**Goal**: Pemilik butuh pupuk tapi belum ada dana → ajukan ke koperasi → pupuk disalurkan dari gudang → cicilan otomatis terpotong dari SHU tahun-tahun berikutnya tanpa Pemilik perlu bayar manual.

| # | Langkah |
|---|---|
| 1 | Pemilik buka "Ajukan Pinjaman" → pilih jenis "Saprotan" → pilih item "Pupuk NPK 16-16-16" → isi jumlah (mis. 50 sak) |
| 2 | Sistem hitung `nilai_rupiah` = 50 × harga_per_satuan, tampilkan estimasi cicilan per tahun jika dicicil 2 tahun buku |
| 3 | Pemilik submit → status `diajukan` |
| 4 | Admin buka daftar pengajuan → cek stok gudang cukup → cek histori kontribusi panen anggota (referensi, bukan syarat kaku) |
| 5 | Admin setujui, tentukan cicilan 2 tahun buku → sistem kurangi stok gudang, buat 2 baris `cicilan_pinjaman` (jatuh tempo tahun ini+1, tahun ini+2) |
| 6 | Saprotan diambil/dikirim ke Pemilik secara fisik (di luar sistem) |
| 7 | Pemilik lihat di "Pinjaman Saya": sisa 2 cicilan, estimasi potongan tampil juga di Card Status Koperasi sebagai proyeksi |
| 7a | *(Opsional, jalur alternatif)* Sebelum jatuh tempo, Pemilik bisa buka "Bayar Cicilan Mandiri" kapan saja dan catat pembayaran sukarela dari uang panen hariannya sendiri — mengurangi (atau melunasi) cicilan yang akan datang lebih awal (FR-SAP16/SAP17) |
| 8 | Tahun buku berikutnya, saat Admin "Hitung SHU Tahun [X]" (§3.4), sistem otomatis potong **sisa** cicilan pertama (setelah dikurangi pembayaran mandiri jika ada) dari `shu_final_diterima` Pemilik ini |
| 9 | Pemilik lihat laporan SHU final: baris "Potongan Cicilan Pinjaman: Rp X" transparan tercantum sebelum nilai bersih diterima, dengan rincian sumber (SHU vs mandiri) di "Pinjaman Saya" |

**Edge Cases**:

| Kondisi | Respons Sistem |
|---|---|
| SHU anggota tahun itu lebih kecil dari cicilan wajib | **✅ Dikonfirmasi (17 Jul 2026)**: Potong sebanyak SHU yang tersedia (bisa Rp 0 jika SHU negatif/nihil), status `terpotong_sebagian`/`gagal_potong`. Sisa kekurangan **otomatis ditambahkan** ke `jumlah_wajib` cicilan tahun berikutnya (atau baris baru dibuat jika ini cicilan terakhir) — lihat FR-SAP19. Tidak perlu tindak lanjut manual Admin untuk kasus ini |
| Pemilik sudah bayar mandiri penuh sebelum jatuh tempo SHU | `cicilan_pinjaman.status = lunas` sebelum FR-SAP12 berjalan → baris itu dilewati saat potong SHU tahun itu, `shu_final_diterima` tidak terpotong untuk cicilan yang sudah lunas |
| Anggota keluar dari koperasi (`keanggotaan.status='keluar'`) saat masih ada cicilan aktif | Pinjaman otomatis ditandai perlu tindak lanjut manual Admin (FR-SAP14) — sistem tidak punya mekanisme penagihan di luar SHU |
| Stok saprotan habis saat pengajuan sedang diproses Admin (race condition dua pengajuan bersamaan) | FR-SAP07 validasi stok saat approve (bukan saat pengajuan dibuat), jadi pengajuan kedua yang stoknya sudah tidak cukup otomatis ditolak sistem dengan pesan jelas |

---

## 5. Ringkasan Pertanyaan Terbuka (perlu dijawab sebelum sprint planning)

**Dikonfirmasi 17 Jul 2026** — 4 dari 7 pertanyaan sudah dijawab stakeholder:

| # | Pertanyaan | Keputusan | Mempengaruhi |
|---|---|---|---|
| 5.2 | Apakah harga per kg di invoice ke PT boleh berbeda dari harga yang dijanjikan ke Pemilik di `sesi_panen`? | **Boleh berbeda.** Label `harga_tbs` di UI direname jadi "Harga Dasar Koperasi"; selisih ke harga PT jadi sumber utama SHU pool | §2.2, §2.3 FR-D12/FR-D13, §3.2 |
| 5.3 | Rasio alokasi SHU (kontribusi panen vs partisipasi simpanan) — berapa angka riil sesuai AD/ART koperasi? | **60% panen / 40% simpanan**, dipakai sebagai default final (bukan placeholder) | §3.2 |
| 5.5 | "Cicilan dipotong dari estimasi panen atau SHU" — cukup SHU tahunan saja, atau perlu modul distribusi berkala terpisah? | **SHU tahunan tetap satu-satunya potongan wajib/otomatis** — TIDAK perlu modul distribusi bulanan terpisah. Ditambah fitur **"Bayar Cicilan Mandiri"** (opsional, sukarela) agar Pemilik bisa mencicil dari uang panen harian sendiri di luar jadwal SHU | §4.2 tabel `pembayaran_mandiri_pinjaman`, §4.3 FR-SAP16–19 |
| 5.6 | Sisa cicilan yang tidak tertutup SHU tahun berjalan — digeser otomatis atau jadi tunggakan manual? | **Digeser otomatis** ke `jumlah_wajib` cicilan tahun berikutnya (atau baris baru dibuat jika sudah cicilan terakhir) | §4.3 FR-SAP19, §4.4 edge case |

**Masih terbuka**:

| # | Pertanyaan | Mempengaruhi |
|---|---|---|
| 5.1 | Apakah status keanggotaan `pending` benar-benar tidak boleh menghalangi akses fitur operasional (DC-12), atau ada fitur tertentu yang memang harus dikunci sampai `aktif`? | §1 — scope FR-M08, alur onboarding |
| 5.4 | Biaya operasional koperasi tahunan — dicatat di modul baru, atau tetap input manual satu angka oleh Admin untuk MVP Fase 2? (Catatan: `total_shu_pool_tahunan` sekarang berbasis `margin_kolektif`, bukan `total_tagihan` mentah — lihat §3.2 — tapi biaya operasional tetap belum ada modul pencatatannya) | §3.2/§3.4 — `total_shu_pool_tahunan` |
| 5.7 | Library PDF generator backend (pdfkit / puppeteer / pdf-lib) — pilihan mana yang cocok dengan constraint hosting saat ini? Perlu update `docs/tech-stack.md` begitu diputuskan | §2.3 FR-D05 |

---

## 6. Dampak ke Dokumen & Fitur yang Sudah Ada

| Dokumen/Fitur | Perubahan Dibutuhkan |
|---|---|
| `docs/PRD.md` §9.5 `v_koperasi_stats_bulan_ini` | `total_anggota_aktif` ganti basis dari `lahan.status_verifikasi` ke `keanggotaan.status='aktif'` |
| `docs/PRD.md` §13 Roadmap | Tandai Fase 2.1–2.4 sebagai "spesifikasi selesai, siap sprint planning", link ke dokumen ini |
| `backend/db/schema.sql` | Naik ke v8: tambah 10 tabel baru (§1.2, §2.2, §3.2, §4.2 termasuk `pembayaran_mandiri_pinjaman`) + 2 kolom baru di `koperasi_config` |
| `docs/tech-stack.md` | Tambah dependency PDF generator backend (setelah §5.7 dijawab) — wajib update sebelum dipakai (aturan CLAUDE.md) |
| `mobile/lib/widgets/upah_calc_card.dart:42`, `mobile/lib/screens/timbang_screen.dart:334`, `mobile/lib/screens/admin_dashboard_screen.dart:116,260` | Label "Harga TBS/kg" → **"Harga Dasar Koperasi"** (FR-D12) — saat ini string literal langsung di widget (sudah menyalahi aturan CLAUDE.md #2), momentum bagus untuk sekalian pindahkan ke `app_strings.dart` saat direname |
| `mobile/lib/core/constants/app_strings.dart` & `app_constants.dart` | String & enum baru untuk 4 modul (status keanggotaan, jenis simpanan, status pinjaman, sumber pembayaran cicilan, dll) — ikuti aturan "tidak ada string literal di widget" |
| Struktur folder `features/` | 4 modul baru sebaiknya masuk `features/kemitraan/`, `features/distribusi/`, `features/keuangan/`, `features/saprotan/` sesuai target arsitektur di CLAUDE.md (folder `lib/` saat ini masih flat — evaluasi apakah Fase 2 jadi momentum migrasi struktur) |

---

## 7. Revision History

| Versi | Tanggal | Catatan |
|---|---|---|
| v3.0-draft | 17 Jul 2026 | Draft awal Lampiran Fase 2 — 4 modul (Kemitraan, Distribusi PT, Ekonomi/SHU Final, Saprotan) diturunkan dari PRD v2.2 §13 Roadmap, ditulis ulang mengikuti klarifikasi model bisnis: Koperasi murni agregator/fasilitator, tidak ikut campur operasional harian Pemilik |
| v3.1 | 17 Jul 2026 | 4 keputusan bisnis dikonfirmasi stakeholder (§5.2/5.3/5.5/5.6): (1) harga invoice PT boleh beda dari harga dasar Pemilik → label `harga_tbs` direname "Harga Dasar Koperasi" di UI (FR-D12), `total_shu_pool_tahunan` dihitung dari `margin_kolektif` bukan `total_tagihan` mentah (FR-D13); (2) rasio SHU 60/40 dikunci sebagai default final; (3) sumber potongan cicilan tetap SHU tahunan saja + fitur baru "Bayar Cicilan Mandiri" sukarela (tabel `pembayaran_mandiri_pinjaman`, FR-SAP16–19); (4) sisa cicilan tak tertutup SHU otomatis digeser ke tahun berikutnya (FR-SAP19). 3 pertanyaan (§5.1, 5.4, 5.7) masih terbuka |
