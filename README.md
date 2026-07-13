# PALM

Aplikasi mobile Flutter untuk manajemen panen kelapa sawit berbasis model
koperasi. Menghubungkan tiga pihak: **PT/Admin** (set harga TBS & tarif
borongan), **Pemilik Kebun** (dashboard & analisis panen), dan **Mandor**
(input timbangan di lapangan, wajib bisa kerja offline). Semua data mengalir
lewat backend Node.js ke Supabase PostgreSQL.

> Proyek tugas kuliah — PSI Semester 4, Kelompok Daun Palm.

---

## Stack

| Layer | Teknologi |
|---|---|
| Mobile | Flutter 3.x / Dart 3.x |
| Backend | Node.js + Express, JWT custom (bcrypt) — bukan Supabase Auth |
| Database | Supabase PostgreSQL, diakses backend lewat service-role key (bukan RLS) |
| State management | Provider 6.x |
| Offline queue (Mandor) | SharedPreferences (JSON) |
| AI Chatbot | Google Gemini API (`gemini-2.5-flash`), dipanggil dari backend saja |

Detail lengkap & alasan tiap pilihan ada di [`docs/tech-stack.md`](docs/tech-stack.md).

---

## Struktur Repo

```
Sawit/
  backend/        Node.js/Express API + koneksi Supabase
    js/            controllers, services (email, storage, chatbot)
    middleware/     auth & role guard
    db/             schema.sql + migrasi SQL (jalankan di Supabase SQL Editor)
  mobile/          App Flutter
    lib/
      screens/      layar per role (owner, mandor, admin)
      services/      api_service.dart (HTTP client ke backend)
      models/ widgets/ utils/ core/ features/
  docs/            Dokumentasi produk & teknis (baca sebelum kontribusi kode)
  .claude/CLAUDE.md  Aturan wajib coding untuk proyek ini
```

## Dokumentasi

| File | Isi |
|---|---|
| [`docs/project-brief.md`](docs/project-brief.md) | Visi, target user, fitur MVP |
| [`docs/PRD.md`](docs/PRD.md) | Functional requirements & business rules lengkap |
| [`docs/tech-stack.md`](docs/tech-stack.md) | Dependency yang diizinkan, env vars |
| [`docs/architecture.md`](docs/architecture.md) | Struktur folder, skema Supabase |
| [`docs/ui-system.md`](docs/ui-system.md) | Color tokens, typography, spacing |
| [`docs/ai-integration.md`](docs/ai-integration.md) | Integrasi chatbot Gemini |
| [`docs/deploy.md`](docs/deploy.md) | **Build APK, deploy backend ke Render, install ke HP** |
| [`docs/deploy-cloudflare-tunnel.md`](docs/deploy-cloudflare-tunnel.md) | Alternatif: self-host backend sendiri lewat Cloudflare Tunnel |

---

## Quickstart

### 1. Database

Jalankan `backend/db/schema.sql` di Supabase SQL Editor (project Supabase
baru). Kalau migrasi dari skema lama, pakai file `migration_*.sql` yang
sesuai — lihat catatan versi di `docs/architecture.md`.

### 2. Backend

```bash
cd backend
npm install
cp .env.example .env   # isi JWT_SECRET, SUPABASE_URL, SUPABASE_SERVICE_KEY,
                        # GEMINI_API_KEY, GMAIL_USER, GMAIL_APP_PASSWORD
npm run dev             # http://localhost:3000
```

Mau backend bisa diakses HP dari mana saja tanpa satu WiFi? Deploy ke Render
— langkahnya ada di [`docs/deploy.md`](docs/deploy.md#1b-deploy-ke-render-productiondemo).

### 3. Mobile

```bash
cd mobile
flutter pub get
```

Atur `kBaseUrl` di `lib/config.dart` sesuai target (emulator/HP fisik/Render)
— lihat tabel lengkap di [`docs/deploy.md`](docs/deploy.md#2-konfigurasi-alamat-backend-di-flutter).

```bash
flutter run                    # jalankan langsung ke emulator/device
flutter build apk --release    # build APK untuk install manual ke HP
```

---

## Sebelum Menulis Kode

Baca **`.claude/CLAUDE.md`** — berisi 10 aturan wajib (no hardcode, no string
literal di widget, wajib try-catch async, offline-first Mandor, dll) dan
checklist sebelum bilang "selesai". Semua kontribusi kode di proyek ini
mengikuti aturan tersebut.
