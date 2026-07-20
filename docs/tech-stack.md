# tech-stack.md — Aturan Main Teknologi PALM

> Dokumen ini adalah kontrak teknologi proyek. Jangan tambah dependency baru
> tanpa diskusi tim dan update dokumen ini.

---

## Engine / Framework Utama

| Layer | Teknologi | Versi |
|---|---|---|
| Mobile App | Flutter | 3.x (stable channel) |
| Backend API | Node.js + Express | LTS |
| Database | Supabase (PostgreSQL, diakses via service-role key dari backend) | Cloud (latest) |
| Auth | JWT custom (`jsonwebtoken` + `bcryptjs`) — bukan Supabase Auth | — |
| Bahasa Mobile | Dart | 3.x |

---

## Bahasa Pemrograman

**Dart 3.x** — wajib pakai fitur modern:
- `sealed class` untuk model state
- Null safety (wajib, tidak ada `!` sembarangan)
- Pattern matching (`switch` expression)
- Named constructor untuk semua model

---

## Dependencies Resmi (pubspec.yaml)

### Core
```yaml
dependencies:
  flutter:
    sdk: flutter

  # Backend
  supabase_flutter: ^2.x          # Supabase client + Auth + Realtime
  
  # State Management
  provider: ^6.x                   # State management — simpel, cukup untuk skala app ini
  
  # UI & Navigation
  go_router: ^13.x                 # Declarative routing dengan role-based guard
  google_fonts: ^6.x                # Font Inter untuk AppTextStyles (docs/ui-system.md)
  
  # Charts (grafik harga & panen)
  fl_chart: ^0.68.x               # Chart library ringan, tidak butuh WebView
  
  # HTTP & API (semua panggilan ke backend Node.js, termasuk AI chatbot via Gemini)
  http: ^1.x
  
  # Utilities
  intl: ^0.19.x                    # Format angka rupiah & tanggal Indonesia
  shared_preferences: ^2.x         # Token JWT lokal + antrian offline (JSON queue mandor)
  connectivity_plus: ^6.x          # Deteksi online/offline untuk mode mandor
  uuid: ^4.x                       # Generate ID unik lokal saat offline

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.x
  flutter_launcher_icons: ^0.14.x    # Generate ic_launcher Android dari assets/icon/PALM.png
```

> **Catatan**: Offline queue mandor pakai `shared_preferences` (JSON), bukan Hive —
> jadi tidak perlu `hive`/`hive_flutter`/`hive_generator`/`build_runner`.
>
> **Catatan (10 Jul 2026)**: `flutter_launcher_icons` ditambahkan sebagai dev dependency
> untuk generate icon launcher Android dari logo. Satu-satunya file sumber logo adalah
> `mobile/assets/icon/PALM.png` (500×500) — dipakai baik sebagai asset in-app (logo di
> `RoleSelectScreen`/`LoginScreen`) maupun sebagai source untuk generator launcher icon
> (`pubspec.yaml` key `flutter_launcher_icons.image_path`). **Ganti logo cukup replace
> file ini saja**, lalu jalankan `dart run flutter_launcher_icons` di folder `mobile/` dan
> full rebuild (`flutter clean && flutter run`, bukan hot reload — launcher icon Android
> di-cache di level OS/launcher). Folder `Icon/` di project root hanya arsip, tidak dibaca
> build Flutter. iOS belum di-generate (folder `ios/` belum ada di project ini).
>
> **Catatan (11 Jul 2026)**: Fitur Sertifikat Tanah (lihat `docs/PRD.md` bagian 6.8) menambah 3 dependency baru untuk upload
> dokumen & koordinat GPS lahan: `image_picker` (^1.x, foto sertifikat/STDB/KTP dari
> kamera/galeri), `file_picker` (^8.x, pilih PDF untuk dokumen yang sudah di-scan),
> `geolocator` (^13.x, auto-detect GPS lahan — FR-S05). Permission `CAMERA`,
> `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` ditambahkan ke
> `android/app/src/main/AndroidManifest.xml`. Backend juga menambah `multer` (^2.x, terima
> multipart upload) dan `node-cron` (^4.x, jadwal alert sertifikat harian).
>
> **Catatan (11 Jul 2026)**: `lib/core/constants/` (app_colors, app_text_styles, app_spacing,
> app_radius, app_strings, app_constants) di-bootstrap untuk fitur Sertifikat Tanah baru — sebelumnya
> folder ini belum ada sama sekali dan semua screen existing (login, dashboard, kelola_lahan,
> dll) masih hardcode warna/spacing langsung. `provider` (sudah lama didokumentasikan di sini
> tapi belum ter-install) dan `google_fonts` (baru, dipakai `AppTextStyles` sesuai
> `docs/ui-system.md`) sekarang benar-benar ada di `pubspec.yaml`. Screen lama TIDAK
> di-retrofit ke token ini — di luar scope, tetap hardcode seperti sebelumnya. Semua file baru
> di `lib/features/pemilik/` wajib pakai token dari `core/constants/`.

### Backend (package.json)
```json
{
  "dependencies": {
    "@google/generative-ai": "^0.24.1",
    "@supabase/supabase-js": "^2.43.0",
    "bcryptjs": "^2.4.3",
    "cors": "^2.8.5",
    "dotenv": "^16.4.5",
    "express": "^4.19.2",
    "jsonwebtoken": "^9.0.2",
    "multer": "^2.0.2",
    "node-cron": "^4.2.1",
    "nodemailer": "^9.0.3",
    "pdfkit": "^0.15.0"
  },
  "devDependencies": {
    "nodemon": "^3.1.0"
  }
}
```

> **Catatan**: Migrasi dari `@anthropic-ai/sdk` ke `@google/generative-ai` (Gemini) sudah
> dieksekusi (6 Jul 2026) — lihat `docs/ai-integration.md` untuk detail integrasi.
>
> **Catatan (10 Jul 2026)**: `nodemailer` ditambahkan untuk fitur verifikasi email saat
> registrasi + ganti/lupa password via PIN 6 digit (`backend/js/emailService.js` +
> `backend/js/otpService.js`). Kirim email lewat Gmail SMTP — butuh `GMAIL_USER` (alamat
> Gmail pengirim) dan `GMAIL_APP_PASSWORD` (App Password, bukan password akun biasa) di
> `backend/.env`. PIN disimpan ter-hash (bcrypt) di tabel `email_otps`, berlaku 10 menit,
> maksimal 5 percobaan salah, cooldown kirim ulang 60 detik.
>
> **Catatan (17 Jul 2026)**: `pdfkit` ditambahkan untuk generate PDF invoice ke PT (Fase 2.2,
> `docs/PRD-fase2.md` §2.3 FR-D05, menjawab pertanyaan terbuka §5.7). Dipilih dibanding
> `puppeteer` karena pure JS (tidak butuh headless Chromium — jauh lebih ringan untuk hosting
> backend yang constrained) dan dibanding `pdf-lib` karena API-nya lebih langsung untuk
> generate dokumen baru dari nol (bukan edit PDF existing). PDF di-generate sebagai buffer,
> diupload ke Supabase Storage bucket `invoice-pt` (pola sama dengan `dokumen-sertifikat` di
> `storageService.js`), path disimpan di `invoice_pt.file_pdf_url`.

### Dilarang Ditambahkan Tanpa Persetujuan Tim
- `get` / GetX — sudah pakai Provider, jangan mix
- `dio` — `http` package sudah cukup untuk skala ini
- `firebase_*` — proyek ini pakai Supabase, bukan Firebase
- Library chart lain selain `fl_chart`
- `get_it` atau service locator lain — gunakan Provider saja
- `hive` / `hive_flutter` — sudah diputuskan pakai `shared_preferences` untuk offline queue

---

## Supabase — Services yang Dipakai

| Service | Kegunaan |
|---|---|
| **PostgreSQL** | Database utama: lahan, panen, pekerja, harga, tarif borongan, dll — diakses backend Node.js lewat service-role key |
| **Realtime** | (Target fase berikutnya) Push update ke dashboard pemilik saat mandor kirim data — saat ini dashboard masih polling/refresh manual |
| **Edge Functions** | (Opsional fase 2) Kalkulasi prediksi panen server-side |

> **Auth & RLS TIDAK dipakai** — login pakai JWT custom (backend Node.js, tabel `users`
> sendiri dengan password bcrypt), dan otorisasi role ditegakkan di Express middleware
> (`authMiddleware.js` + `roleMiddleware.js`), bukan Supabase Auth atau Row Level Security.

---

## Tools Eksternal Pendukung

| Tool | Fungsi | Catatan |
|---|---|---|
| **Supabase Studio** | GUI untuk lihat & edit database langsung | Akses via dashboard.supabase.com |
| **Postman / Hoppscotch** | Test Supabase REST API & Edge Functions | Gunakan environment variable, jangan hardcode URL |
| **Figma** | Desain UI sebelum dikode | File Figma disimpan di shared drive tim |
| **FlutterFlow** (opsional) | Rapid prototype screen baru | Hasil export harus di-review sebelum masuk codebase |
| **AI Chatbot** | Analitik panen pemilik kebun | Google Gemini API (`gemini-2.5-flash`), dipanggil HANYA dari backend Node.js (`chatbotController.js`), tidak pernah langsung dari Flutter |

---

## Environment Variables

### Backend (`backend/.env` — tidak boleh di-commit ke Git)

```env
PORT=3000
JWT_SECRET=...
SUPABASE_URL=https://xxxx.supabase.co
SUPABASE_SERVICE_KEY=sb_secret_...
GEMINI_API_KEY=AIzaSy...
```

> Semua key rahasia (JWT secret, Supabase service key, Gemini API key) HANYA ada di
> `backend/.env`. Tidak ada satu pun yang boleh masuk ke kode, dokumen di `docs/`, atau
> build Flutter. `.env` wajib masuk `.gitignore` — kalau ada key asli tercecer di file lain
> (termasuk file dokumentasi), anggap bocor dan rotate segera.

### Mobile (`mobile/lib/config.dart` + `--dart-define`)

Flutter hanya perlu tahu alamat backend — tidak perlu Supabase key maupun AI key:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJ...
```

`kBaseUrl` (alamat backend Node.js) di-set langsung di `config.dart`, bukan lewat
`--dart-define`. `SUPABASE_URL`/`SUPABASE_ANON_KEY` di Flutter saat ini hanya dipakai untuk
`Supabase.initialize()` — tidak ada query Supabase langsung dari Flutter.

---

## Target Platform

| Platform | Status MVP |
|---|---|
| Android | ✅ Primary target |
| iOS | ✅ Secondary target |
| Web | ❌ Out of scope MVP |
| Desktop | ❌ Out of scope MVP |

---

## Versi Minimum OS

- Android: API 21 (Android 5.0 Lollipop) — untuk jangkauan perangkat mandor di lapangan
- iOS: 13.0