# architecture.md — Peta Navigasi Kode PALM

> **Status implementasi (6 Jul 2026)**: Kode Flutter yang sudah berjalan di `mobile/lib/`
> saat ini masih struktur flat (`models/`, `services/`, `screens/`, `widgets/`, `utils/`),
> BELUM memakai Provider/GoRouter/Hive seperti yang didokumentasikan di bawah — itu masih
> jadi arsitektur target untuk fase refactor berikutnya, belum dieksekusi. Yang SUDAH
> diimplementasikan dan berjalan sekarang: backend Node.js/Express dengan JWT custom
> (bukan Supabase Auth), offline queue pakai `shared_preferences` (bukan Hive), dan model
> upah borongan per ha lengkap dengan tabel `lahan`/`harga_tbs`/`tarif_borongan`/
> `sesi_panen`/`ancak_pekerja`/`lahan_mandor` (lihat skema di bawah — sama persis dengan
> `backend/db/schema.sql`), Mandor mendaftar akun sendiri (bukan dibuatkan Owner), DAN
> chatbot AI sudah pindah ke Gemini API (`@google/generative-ai`). Jalankan
> `backend/db/schema.sql` di Supabase SQL Editor untuk setup baru, atau
> `backend/db/migration_002_borongan_per_ha.sql` untuk migrasi dari skema lama (tabel
> `prices`/`harvest_sessions`/`owner_mandor_pairs` di-drop).

> **Status implementasi (11 Jul 2026) — Add-on Sertifikat Tanah**: `backend/db/schema.sql`
> (v5) + `migration_005_sertifikat.sql` menambah kolom sertifikat & `status_lahan`
> (`kosong`/`ditanam`) ke tabel `lahan` (`tahun_tanam` & `nomor_sertifikat` sekarang
> nullable, wajib konsisten lewat CHECK constraint), plus tabel baru
> `dokumen_sertifikat`, `riwayat_kepemilikan`, `alert_sertifikat`, dan view
> `lahan_dengan_status_sertifikat`. Endpoint baru: `backend/js/sertifikatController.js`
> (owner: upload dokumen ke Supabase Storage bucket `dokumen-sertifikat`, riwayat
> kepemilikan) dan `backend/js/adminSertifikatController.js` (admin: verifikasi, alert,
> ekspor CSV kredit bank/PSR). Cron harian (`node-cron`, 00:00 WIB) di
> `backend/js/sertifikatAlertJob.js` generate alert otomatis (HGU expired/akan expired,
> belum ada STDB, nama pemilik tidak cocok, dll). Chatbot Gemini sekarang juga melayani
> role `admin` dengan context ringkasan status sertifikat koperasi (lihat
> `chatbotController.js`). Flutter: `LahanFormScreen` (`features/pemilik/screens/`)
> menangani toggle lahan kosong/ditanam + form sertifikat lengkap;
> `DokumenSertifikatScreen` untuk upload dokumen (`image_picker`/`file_picker`) & riwayat
> kepemilikan; `AdminVerifikasiScreen`/`AdminLahanDetailScreen`/`AdminAlertScreen`/
> `AdminEksporScreen` (flat di `screens/`, mengikuti pola `admin_dashboard_screen.dart`
> yang sudah ada) untuk workflow verifikasi admin. Spesifikasi bisnis lengkap (FR-S00–S33,
> skema entity, workflow) ada di `docs/PRD.md` bagian 6.8 dan 9.2–9.5 — bukan lagi "add-on"
> terpisah, sudah digabung sebagai fitur utama (13 Jul 2026).

---

## Struktur Folder

```
sawitku/
├── lib/
│   ├── main.dart                    # Entry point, inisialisasi Supabase & Provider
│   ├── app.dart                     # MaterialApp + GoRouter setup
│   │
│   ├── core/                        # Fondasi app — tidak boleh import dari fitur lain
│   │   ├── constants/
│   │   │   ├── app_colors.dart      # Semua warna (tidak ada hardcode hex di luar sini)
│   │   │   ├── app_strings.dart     # Label UI & pesan error (tidak ada string literal di widget)
│   │   │   └── app_constants.dart   # Magic numbers: upah/kg default, interval autosave, dll
│   │   ├── router/
│   │   │   ├── app_router.dart      # Semua route GoRouter
│   │   │   └── route_guard.dart     # Redirect berdasarkan auth & role
│   │   ├── services/
│   │   │   ├── supabase_service.dart   # Wrapper init & singleton Supabase client
│   │   │   ├── auth_service.dart       # Login, logout, get current user & role
│   │   │   ├── sync_service.dart       # Upload antrian offline → Supabase saat online
│   │   │   └── ai_service.dart         # Panggil backend /api/chatbot/message (Gemini)
│   │   ├── utils/
│   │   │   ├── currency_formatter.dart  # Format Rupiah: formatRupiah(2150) → "Rp 2.150"
│   │   │   ├── date_formatter.dart      # Format tanggal Indonesia
│   │   │   └── weight_calculator.dart   # Hitung berat bersih, nilai panen
│   │   └── widgets/                     # Widget reusable lintas fitur
│   │       ├── loading_overlay.dart
│   │       ├── error_banner.dart
│   │       └── offline_banner.dart
│   │
│   ├── features/                    # Satu folder per fitur besar
│   │   │
│   │   ├── auth/
│   │   │   ├── screens/
│   │   │   │   ├── role_select_screen.dart    # Pilih peran: Pemilik Kebun / Mandor
│   │   │   │   ├── login_screen.dart          # Role-aware, tolak login jika role tak cocok
│   │   │   │   ├── register_screen.dart       # Daftar Pemilik (lahan didaftarkan terpisah)
│   │   │   │   └── register_mandor_screen.dart # Mandor daftar sendiri, belum terhubung lahan
│   │   │   └── providers/
│   │   │       └── auth_provider.dart
│   │   │
│   │   ├── pemilik/                 # Semua yang ada di role Pemilik Kebun
│   │   │   ├── screens/
│   │   │   │   ├── pemilik_dashboard_screen.dart
│   │   │   │   ├── lahan_list_screen.dart
│   │   │   │   ├── lahan_detail_screen.dart
│   │   │   │   ├── harga_chart_screen.dart
│   │   │   │   └── ai_chat_screen.dart
│   │   │   ├── widgets/
│   │   │   │   ├── lahan_card.dart
│   │   │   │   ├── panen_summary_card.dart
│   │   │   │   ├── harga_chart_widget.dart
│   │   │   │   ├── tree_timeline_widget.dart   # Visualisasi usia & siklus pohon
│   │   │   │   └── prediksi_card.dart
│   │   │   └── providers/
│   │   │       ├── pemilik_provider.dart        # Data pemilik, lahan, ringkasan
│   │   │       ├── panen_provider.dart          # Riwayat & agregasi panen
│   │   │       └── ai_chat_provider.dart        # State percakapan chatbot
│   │   │
│   │   ├── mandor/                  # Semua yang ada di role Mandor / TPS
│   │   │   ├── screens/
│   │   │   │   ├── mandor_dashboard_screen.dart
│   │   │   │   ├── timbang_screen.dart          # Input berat bruto & truk kosong
│   │   │   │   ├── pekerja_screen.dart          # Kelola daftar pemanen & kg
│   │   │   │   └── rekap_screen.dart            # Rekap harian sebelum kirim
│   │   │   ├── widgets/
│   │   │   │   ├── berat_input_card.dart
│   │   │   │   ├── pekerja_row.dart
│   │   │   │   └── rekap_summary.dart
│   │   │   └── providers/
│   │   │       ├── mandor_provider.dart         # State sesi input mandor
│   │   │       ├── pekerja_provider.dart        # Daftar pekerja + kalkulasi upah
│   │   │       └── offline_queue_provider.dart  # Antrian data offline (SharedPreferences JSON)
│   │   │
│   │   ├── admin/                    # Role Admin/PT — di app mobile yang sama, bukan panel web
│   │   │   ├── screens/
│   │   │   │   └── admin_dashboard_screen.dart  # Set harga TBS, tarif borongan, input data historis
│   │   │   └── providers/
│   │   │       └── admin_provider.dart
│   │   │
│   │   └── harga/
│   │       └── providers/
│   │           └── harga_provider.dart          # Ambil harga terbaru dari Supabase
│   │
│   └── models/                      # Data models bersama lintas fitur
│       ├── user_model.dart
│       ├── lahan_model.dart
│       ├── panen_model.dart
│       ├── pekerja_model.dart
│       ├── harga_model.dart
│       └── sesi_panen_model.dart    # Satu sesi input mandor = 1 record ini
│
├── test/
│   ├── unit/
│   │   ├── weight_calculator_test.dart
│   │   ├── currency_formatter_test.dart
│   │   └── panen_provider_test.dart
│   └── widget/
│       └── lahan_card_test.dart
│
├── .env                             # ❌ Tidak di-commit ke Git
├── .gitignore
├── pubspec.yaml
└── README.md
```

---

## Design Pattern

Proyek ini menggunakan **Feature-First + Provider (MVVM ringan)**:

```
Screen (View)
    │
    │  watch / read
    ▼
Provider (ViewModel)
    │
    │  call
    ▼
Service / Repository
    │
    │  query
    ▼
Backend API / SharedPreferences (Model/Data)
```

- **Screen** hanya bertugas render UI dan tangkap event user. Tidak ada logika bisnis di screen.
- **Provider** menyimpan state dan memanggil service. Satu provider per domain fungsional.
- **Service** adalah abstraksi akses data (backend API via `http`, SharedPreferences). Bisa di-mock untuk testing.
- **Model** adalah plain Dart class dengan `fromJson` / `toJson`. Tidak ada logika di sini.

---

## State Management — Provider

### Struktur Provider

```dart
// Contoh: MandorProvider
class MandorProvider extends ChangeNotifier {
  // State
  double _beratBruto = 0;
  double _beratTrukKosong = 0;
  bool _isLoading = false;
  String? _errorMessage;

  // Computed (tidak disimpan, selalu dihitung ulang)
  double get beratBersih => _beratBruto - _beratTrukKosong;

  // Mutators (selalu panggil notifyListeners() di akhir)
  void setBeratBruto(double value) {
    _beratBruto = value;
    notifyListeners();
  }
}
```

### Hierarki Provider (di main.dart / app.dart)

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => AuthProvider()),
    ChangeNotifierProvider(create: (_) => HargaProvider()),
    // Lazy — hanya dibuat saat pertama diakses
    ChangeNotifierProvider(create: (_) => PanenProvider()),
    ChangeNotifierProvider(create: (_) => MandorProvider()),
    ChangeNotifierProvider(create: (_) => OfflineQueueProvider()),
    ChangeNotifierProvider(create: (_) => AiChatProvider()),
  ],
  child: const App(),
)
```

---

## Routing — GoRouter

```
/                          → redirect ke /login atau /pemilik/dashboard (cek auth)
/login                     → LoginScreen
/pemilik/
  dashboard                → PemilikDashboardScreen
  lahan                    → LahanListScreen
  lahan/:lahanId           → LahanDetailScreen
  harga                    → HargaChartScreen
  chat                     → AiChatScreen
/mandor/
  dashboard                → MandorDashboardScreen
  timbang                  → TimbangScreen
  pekerja                  → PekerjaScreen
  rekap                    → RekapScreen
```

Route guard di `route_guard.dart` redirect otomatis berdasarkan `user.role` dari Supabase Auth metadata.

---

## Offline Mode — Alur Data Mandor

```
Mandor input data
      │
      ▼
MandorProvider (state di memori)
      │
      │ setiap 20 menit ATAU tekan "Simpan"
      ▼
OfflineQueueProvider
      │
      │ simpan sebagai JSON ke SharedPreferences, key: 'offline_queue'
      ▼
[ConnectivityPlus deteksi online?]
      │
   Ya ──────────────────────────────────────►  SyncService
      │                                              │
   Tidak                                             │ POST ke backend Node.js → Supabase
      │                                              │
      ▼                                              ▼
   Tunggu...                                 hapus dari antrian lokal (setelah backend konfirmasi sukses)
                                                     │
                                                     ▼
                                           Dashboard Pemilik polling / refresh
```

> Implementasi saat ini (`mobile/lib/services/offline_queue_service.dart` +
> `sync_service.dart`) memakai `shared_preferences` sebagai queue JSON, bukan Hive.
> Backend juga belum mem-broadcast lewat Supabase Realtime — dashboard Pemilik
> memuat ulang data lewat `GET /api/harvest/dashboard`. Realtime push adalah target
> fase berikutnya (lihat catatan status implementasi di atas).

---

## Skema Database Supabase (PostgreSQL)

> Backend Node.js mengakses semua tabel di bawah lewat service-role key
> (`backend/db/database.js`). Tidak ada Supabase Auth / client langsung dari Flutter —
> autentikasi & otorisasi ditegakkan di Express middleware (`authMiddleware.js` verifikasi
> JWT, `roleMiddleware.js` cek role), bukan Postgres RLS.
>
> **Semua id pakai `SERIAL` (integer), BUKAN `uuid`** — mengikuti konvensi tabel `users`
> yang sudah ada sejak awal proyek. Blok SQL di bawah adalah salinan persis dari
> `backend/db/schema.sql` (satu-satunya sumber kebenaran skema — jalankan file itu di
> Supabase SQL Editor, jangan copy-paste dari sini).

### Tabel: `users`
```sql
create table public.users (
  id          serial primary key,
  username    text not null unique,
  full_name   text not null,             -- diisi user sendiri saat registrasi
  password    text not null,             -- hash bcrypt
  role        text not null check (role in ('admin', 'owner', 'mandor')),
  created_at  timestamptz default now()
);
```

### Tabel: `lahan`
```sql
create table public.lahan (
  id                          serial primary key,
  pemilik_id                  integer not null references users(id),
  nama                        text not null,              -- "Lahan A — Blok Timur"
  kode                        text not null,              -- "LAHAN-A"
  luas_ha                     numeric(6,2) not null,
  nomor_sertifikat            text not null unique,       -- "HGU-2021-0045"
  tahun_tanam                 integer not null,           -- 2007
  target_panen_kg_per_bulan   numeric(10,2),
  lokasi_desa                 text,
  is_active                   boolean default true,
  created_at                  timestamptz default now(),
  unique (pemilik_id, kode)
);
```

### Tabel: `lahan_mandor`
```sql
-- Penugasan mandor ke lahan (many-to-many, dengan approval)
create table public.lahan_mandor (
  id          serial primary key,
  lahan_id    integer not null references lahan(id),
  mandor_id   integer not null references users(id),
  status      text not null default 'approved' check (status in ('pending', 'approved', 'revoked')),
  created_at  timestamptz default now(),
  unique (lahan_id, mandor_id)
);
```

### Tabel: `harga_tbs`
```sql
-- Harga beli TBS dari PT — dasar nilai_jual, TERPISAH dari perhitungan upah
create table public.harga_tbs (
  id              serial primary key,
  harga_per_kg    numeric(10,0) not null check (harga_per_kg > 0),
  berlaku_dari    date not null,
  berlaku_sampai  date,                        -- null = masih berlaku
  set_oleh        integer references users(id),  -- admin/PT
  created_at      timestamptz default now()
);
-- Query harga aktif: WHERE berlaku_dari <= today AND (berlaku_sampai IS NULL OR berlaku_sampai >= today)
```

### Tabel: `tarif_borongan`
```sql
-- Tarif upah borongan per hektare — dasar upah pekerja & mandor (BUKAN per kg)
create table public.tarif_borongan (
  id                    serial primary key,
  lahan_id              integer references lahan(id),  -- null = tarif global (fallback)
  tarif_pekerja_per_ha  numeric(10,0) not null check (tarif_pekerja_per_ha > 0),  -- Rp/ha pemanen
  tarif_mandor_per_ha   numeric(10,0) not null check (tarif_mandor_per_ha > 0),   -- Rp/ha mandor
  berlaku_dari          date not null,
  set_oleh              integer references users(id),
  created_at            timestamptz default now()
);
-- Query tarif aktif: cek lahan_id spesifik dulu, fallback ke lahan_id IS NULL
```

### Tabel: `pekerja`
```sql
create table public.pekerja (
  id            serial primary key,
  lahan_id      integer not null references lahan(id),
  mandor_id     integer references users(id),
  full_name     text not null,
  kode_pekerja  text,                          -- "P-001"
  role          text default 'pemanen' check (role in ('pemanen', 'supir')),
  is_active     boolean default true,
  created_at    timestamptz default now()
);
```

### Tabel: `sesi_panen`
```sql
create table public.sesi_panen (
  id                    serial primary key,
  lahan_id              integer not null references lahan(id),
  mandor_id             integer not null references users(id),
  tanggal_panen         date not null,
  berat_bruto_kg        numeric(10,2) not null,
  berat_tara_kg         numeric(10,2) not null,     -- berat truk kosong
  berat_bersih_kg       numeric(10,2) generated always as (berat_bruto_kg - berat_tara_kg) stored,
  harga_per_kg          numeric(10,0) not null,     -- snapshot harga_tbs saat panen
  nilai_jual            numeric(15,0) generated always as (
                          (berat_bruto_kg - berat_tara_kg) * harga_per_kg
                        ) stored,
  total_luas_ha         numeric(8,2) not null default 0,  -- Σ ancak_pekerja.porsi_ha di sesi ini
  tarif_mandor_per_ha   numeric(10,0) not null,     -- snapshot tarif_borongan saat panen
  upah_mandor           numeric(12,0) generated always as (total_luas_ha * tarif_mandor_per_ha) stored,
  biaya_transport       numeric(12,0) default 0,
  catatan               text,
  status                text default 'terkirim' check (status in ('draft', 'terkirim', 'dikonfirmasi')),
  is_locked             boolean default false,      -- true setelah 15 menit dari created_at
  locked_at             timestamptz,
  synced                boolean default true,       -- false = belum sync dari antrian offline
  created_at            timestamptz default now()
);
```

### Tabel: `ancak_pekerja`
```sql
-- Satu baris = porsi ancak (ha) yang dikerjakan satu pekerja dalam satu sesi panen
create table public.ancak_pekerja (
  id                    serial primary key,
  sesi_panen_id         integer not null references sesi_panen(id),
  pekerja_id            integer not null references pekerja(id),
  porsi_ha              numeric(6,2) not null check (porsi_ha > 0),
  tarif_pekerja_per_ha  numeric(10,0) not null,      -- snapshot tarif_borongan saat itu
  upah_pekerja          numeric(12,0) generated always as (porsi_ha * tarif_pekerja_per_ha) stored,
  created_at            timestamptz default now()
);
```

---

## Backend API — Daftar Endpoint

> Semua route (kecuali `POST /api/auth/register` dan `POST /api/auth/login`) wajib header
> `Authorization: Bearer <jwt>`. Kolom "Role" adalah nilai yang dicek `roleMiddleware`.

| Method & Path | Role | Kegunaan |
|---|---|---|
| `POST /api/auth/register` | — | Daftar Pemilik baru (`full_name`, `username`, `password`, `email`). Hanya buat akun — lahan TIDAK otomatis dibuat, didaftarkan terpisah lewat `POST /api/lahan` |
| `POST /api/auth/register-mandor` | — | Mandor daftar akun sendiri (`full_name`, `username`, `password`). Belum terhubung ke lahan manapun sampai di-assign Pemilik |
| `POST /api/auth/login` | — | Login username+password → JWT |
| `GET /api/auth/mandor-info` | owner | Daftar mandor yang di-assign (`status='approved'`) ke lahan milik owner ini |
| `GET /api/lahan` | owner, mandor, admin | Owner: lahan miliknya. Mandor: lahan yang di-assign & `status='approved'`. Admin: SEMUA lahan (untuk input data historis) |
| `POST /api/lahan` | owner | Tambah lahan baru |
| `PATCH /api/lahan/:id` | owner | Lengkapi/ubah data lahan (luas, sertifikat, tahun tanam, dll) |
| `POST /api/lahan/:id/assign-mandor` | owner | Assign mandor (by `mandor_username`) ke lahan |
| `GET /api/lahan/:id/mandors` | owner, admin | Daftar mandor yang di-assign & disetujui ke satu lahan |
| `POST /api/lahan/:id/dokumen` | owner | Upload dokumen sertifikat (multipart, field `file` + `jenis_dokumen`) ke Supabase Storage |
| `GET /api/lahan/:id/dokumen` | owner, admin | Daftar dokumen + signed URL preview (1 jam) |
| `DELETE /api/lahan/:id/dokumen/:dokId` | owner | Hapus dokumen (hanya sebelum `status_verifikasi = verified`) |
| `POST /api/lahan/:id/riwayat` | owner | Catat riwayat pengalihan kepemilikan (warisan/jual-beli/hibah) — mengunci lahan sampai divalidasi admin |
| `GET /api/lahan/:id/riwayat` | owner, admin | Daftar riwayat kepemilikan |
| `GET /api/admin/lahan-sertifikat` | admin | Daftar lahan + status sertifikat + skor kelayakan (filter `status`, `belum_stdb`, `hgu_akan_expired`, `nama_tidak_cocok`) |
| `GET /api/admin/lahan-sertifikat/:id` | admin | Detail lahan + dokumen + riwayat + alert aktif |
| `POST /api/admin/lahan-sertifikat/:id/verifikasi` | admin | Set `status_verifikasi` (`verified`/`ditolak`/`perlu_perbaikan`) + catatan |
| `POST /api/admin/riwayat/:id/validasi` | admin | Validasi riwayat kepemilikan, buka kunci lahan kalau tidak ada riwayat pending lain |
| `GET /api/admin/lahan-alert` | admin | Semua alert sertifikat aktif, urut tingkat urgensi |
| `PATCH /api/admin/lahan-alert/:id/selesai` | admin | Tandai alert sudah ditangani |
| `GET /api/admin/ekspor/kredit-bank` | admin | CSV lahan layak agunan kredit bank |
| `GET /api/admin/ekspor/psr` | admin | CSV lahan layak program PSR BPDPKS |
| `GET /api/pekerja?lahan_id=` | owner, mandor, admin | Daftar pekerja aktif di satu lahan |
| `POST /api/pekerja` | mandor | Tambah pekerja baru ke lahan yang ditugaskan |
| `POST /api/tarif` | admin | Set tarif borongan/ha (pekerja & mandor), global atau per lahan |
| `GET /api/tarif/aktif?lahan_id=` | semua | Tarif borongan aktif (cek lahan-spesifik dulu, fallback global) |
| `POST /api/harvest` | mandor | Kirim satu sesi panen (`lahan_id`, `bruto_kg`, `tara_kg`, `ancak: [{pekerja_id, porsi_ha}]`) |
| `POST /api/harvest/sync` | mandor | Kirim banyak sesi sekaligus (batch dari antrian offline) |
| `POST /api/harvest/admin-input` | admin | Input/backfill data historis dengan `mandor_id` & `session_date` bebas (untuk testing/seed data) |
| `GET /api/harvest/dashboard` | owner | Semua sesi panen dari lahan-lahan miliknya, join nama lahan |
| `GET /api/harvest/:id/ancak` | owner, mandor | Rincian upah per pekerja dalam satu sesi |
| `POST /api/price` | admin | Set harga TBS/kg (`harga_tbs`) baru |
| `GET /api/price/today` | semua | Harga TBS/kg aktif hari ini |
| `GET /api/price/history` | owner, admin | 30 harga TBS/kg terakhir |
| `POST /api/chatbot/message` | owner, admin | Tanya AI chatbot (Gemini `gemini-2.5-flash`). Owner: context panen & harga TBS + posisi koperasi. Admin: context status sertifikat koperasi |
| `GET /api/admin/koperasi-stats` | admin | Agregasi produksi seluruh anggota: 4 kartu stat, top 5 kontributor, tren N bulan, anggota turun >30%. Cache 5 menit untuk rentang default. Query: `?periode=hari_ini\|minggu_ini\|bulan_ini`, `?start=&end=`, `?bulan_tren=3..12` |
| `PUT /api/admin/koperasi-config` | admin | Set `monthly_shu_pool` untuk simulasi SHU bulan tertentu (`berlaku_bulan`) |
| `GET /api/admin/anggota-detail/:pemilik_id` | admin | Detail read-only per lahan satu anggota + tren kontribusi 3 bulan |
| `GET /api/admin/koperasi-ekspor` | admin | CSV laporan bulanan koperasi: produksi per anggota, kontribusi %, estimasi SHU |
| `GET /api/pemilik/koperasi-summary` | owner | Posisi kontribusi Pemilik di koperasi (rank, vs rata-rata, estimasi SHU). Tidak pernah mengembalikan data anggota lain |

---

## Otorisasi Akses (bukan RLS Postgres)

> Backend mengakses Supabase lewat service-role key, yang **melewati** RLS. Kontrol akses
> aktual ditegakkan di Express middleware. Kebijakan di bawah adalah target hardening
> defense-in-depth jika suatu saat Flutter mengakses Supabase langsung — belum aktif.

```sql
-- Pemilik hanya lihat lahan miliknya
create policy "pemilik_lahan" on public.lahan
  for select using (pemilik_id = auth.uid());

-- Pemilik hanya lihat sesi panen dari lahannya
create policy "pemilik_sesi_panen" on public.sesi_panen
  for select using (
    lahan_id in (select id from public.lahan where pemilik_id = auth.uid())
  );

-- Mandor hanya bisa insert/update sesi panen (bukan delete)
create policy "mandor_insert_panen" on public.sesi_panen
  for insert with check (mandor_id = auth.uid());

create policy "mandor_update_panen" on public.sesi_panen
  for update using (mandor_id = auth.uid() and status = 'draft');

-- Harga & tarif bisa dibaca semua role yang login
create policy "read_harga" on public.harga_tbs
  for select using (auth.role() = 'authenticated');

create policy "read_tarif_borongan" on public.tarif_borongan
  for select using (auth.role() = 'authenticated');
```

**Yang berlaku sekarang** (di `backend/js/*Controller.js`):
- `authMiddleware.js` — verifikasi JWT dari header `Authorization: Bearer <token>`, isi `req.user = { userId, role }`
- `roleMiddleware.js` — cek `req.user.role` termasuk role yang diizinkan per route
- Query Supabase difilter manual per `owner_id`/`mandor_id` di masing-masing controller (lihat `harvestController.js`)

---

## Update Dashboard Pemilik

Saat ini Pemilik memuat ulang data lewat `GET /api/harvest/dashboard` (polling/refresh manual),
bukan Supabase Realtime subscription. Realtime push adalah target fase berikutnya:

```dart
// Target masa depan — belum diimplementasikan
void subscribeRealtime(String pemilikId) {
  _supabase
    .from('sesi_panen')
    .stream(primaryKey: ['id'])
    .listen((data) {
      // update state & notifyListeners()
    });
}
```

---

## Prediksi & AI Chatbot

### Prediksi Replanting (kalkulasi lokal)
```dart
// Di lahan_model.dart
int get estimasiReplantingTahun {
  const int usiaOptimumTahun = 25;
  return tahunTanam + usiaOptimumTahun;
}

bool get perluPerhatianReplanting {
  return DateTime.now().year >= estimasiReplantingTahun - 3;
}
```

### AI Chatbot (Gemini API via backend)
```dart
// Di ai_service.dart (Flutter) — HANYA panggil backend, tidak pernah panggil Gemini langsung
// POST ke backend Node.js /api/chatbot/message
// Backend (chatbotController.js) yang panggil Gemini 2.5 Flash dengan context data panen user
// Response diteruskan balik ke AiChatProvider → AiChatScreen
```

> **Status implementasi (6 Jul 2026)**: `backend/js/chatbotController.js` sudah memanggil
> Gemini (`@google/generative-ai`, model `gemini-2.5-flash`) dengan context dari skema baru
> (`lahan`/`sesi_panen`/`harga_tbs`). `GEMINI_API_KEY` ada di `backend/.env` (bukan
> `docs/`). Endpoint mobile (`ApiService.sendChatMessage`) sudah diarahkan ke
> `/api/chatbot/message`.

Sistem prompt chatbot menyertakan ringkasan data panen pemilik (total bulanan, tren 3 bulan, info lahan) agar AI bisa menjawab pertanyaan spesifik seperti "Kapan panen Lahan B?" atau "Bulan apa panen saya paling tinggi tahun ini?". Sejak PRD v2.2 (17 Jul 2026), prompt Pemilik juga menyertakan posisi koperasi (kontribusi %, rank, estimasi SHU) — lihat `getKoperasiContextForOwner()` di `chatbotController.js`.

---

## Dashboard Koperasi & Card Status Koperasi (PRD v2.2, 17 Jul 2026)

Fitur ini menggeser peran Admin dari sekadar "PT yang set harga" menjadi "pengurus koperasi
yang punya visibilitas kolektif" — dan memberi Pemilik rasa memiliki lewat perbandingan
kontribusi antar anggota. Logika agregasi terpusat di `backend/js/koperasiHelper.js`:

- `getBulanIniRange()` / `getShuPoolUntukBulan()` — rentang bulan berjalan & SHU pool aktif
- `getProduksiPerAnggota(start, end)` — total kg & nilai jual per anggota dalam rentang tanggal
- `getTrenProduksiKoperasi(n)` / `getTrenKontribusiAnggota(pemilikId, n)` — tren N bulan
- `getAnggotaTurun(threshold)` — anggota yang produksinya turun >threshold% dari rata-rata
  3 bulan sebelumnya (dipakai untuk badge alert FR-K05)

Endpoint `/api/admin/koperasi-stats` di-cache in-memory 5 menit (module-level `let statsCache`
di `adminKoperasiController.js`) HANYA untuk rentang default (bulan berjalan tanpa filter
`periode`/`start`/`end`) — sesuai DC-09/NFR-08. Cache di-invalidate otomatis saat
`PUT /koperasi-config` mengubah SHU pool.

`GET /api/pemilik/koperasi-summary` sengaja tidak pernah mengirim daftar/detail anggota lain
ke client — hanya angka turunan (rank, rata-rata agregat) — untuk menegakkan DC-07/FR-KP06.