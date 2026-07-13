# PALM — Project Memory for Claude Code

## Apa yang sedang kita bangun

Aplikasi mobile Flutter untuk manajemen panen sawit berbasis model koperasi.
Tiga pihak: **PT/Admin** (set harga & tarif), **Pemilik Kebun** (dashboard & analisis), **Mandor** (input timbangan di lapangan).
Semua data real-time via Supabase. Mandor wajib bisa kerja offline.

**Baca semua dokumen ini sebelum menulis satu baris kode:**

| File | Baca untuk |
|---|---|
| `docs/project-brief.md` | Visi, target user, fitur MVP, out-of-scope |
| `docs/PRD.md` | Functional requirements lengkap, workflows, decision points |
| `docs/tech-stack.md` | Dependencies yang diizinkan, rules package |
| `docs/architecture.md` | Struktur folder, skema Supabase, ERD, RLS policies |
| `docs/ai-guidelines.md` | Coding style, aturan wajib, checklist sebelum selesai |
| `docs/ui-system.md` | Color tokens, typography, spacing, component specs |
| `docs/ai-integration.md` | Integrasi Gemini API, kode chatbot, estimasi biaya |

---

## Stack

| Layer | Teknologi |
|---|---|
| Mobile | Flutter 3.x stable / Dart 3.x |
| Backend | Node.js/Express + JWT custom (bcrypt), bukan Supabase Auth |
| Database | Supabase PostgreSQL — diakses backend lewat service-role key, bukan RLS |
| State | Provider 6.x |
| Offline | SharedPreferences (JSON queue), bukan Hive |
| Routing | GoRouter 13.x |
| Charts | fl_chart |
| AI Chatbot | Google Gemini API (`gemini-2.5-flash`) via backend Node.js |
| Format angka | intl (Rupiah & tanggal Indonesia) |
| Koneksi | connectivity_plus |

**Jangan tambah package baru tanpa bilang dulu dan update `docs/tech-stack.md`.**

> **Status implementasi (6 Jul 2026)**: Backend Node.js/Express + JWT custom (bukan
> Supabase Auth/RLS), offline queue SharedPreferences (bukan Hive), DAN model upah
> borongan per ha (`lahan`/`harga_tbs`/`tarif_borongan`/`sesi_panen`/`ancak_pekerja`/
> `lahan_mandor`) SUDAH diimplementasikan di kode (`backend/js/*Controller.js`,
> `mobile/lib/screens/timbang_screen.dart`, dll). Migrasi SQL ada di
> `backend/db/schema.sql` + `backend/db/migration_002_borongan_per_ha.sql` — jalankan di
> Supabase SQL Editor sebelum menjalankan backend, karena tabel lama (`prices`,
> `harvest_sessions`, `owner_mandor_pairs`) sudah di-drop dari skema.
> Struktur folder `core/`+`features/`+Provider+GoRouter di bawah masih target arsitektur
> — kode `mobile/lib/` saat ini masih flat, belum di-refactor ke situ.
> Chatbot AI sekarang pakai Gemini (`@google/generative-ai`, model `gemini-2.5-flash`) via
> `POST /api/chatbot/message` — migrasi dari Anthropic Claude sudah dieksekusi.
> `GEMINI_API_KEY` ada di `backend/.env` (gitignored). **Jangan pernah** tulis key/secret
> asli di file manapun di `docs/` — dulu sempat kejadian, sudah diredaksi.
> Login sekarang 2 langkah: `RoleSelectScreen` (pilih Pemilik Kebun/Mandor) →
> `LoginScreen` yang menolak jika role akun tidak cocok dengan pintu yang dipilih.
> Mandor sekarang **daftar akun sendiri** lewat `POST /api/auth/register-mandor`
> (bukan dibuatkan otomatis oleh Pemilik) — Pemilik meng-assign mandor ke lahan lewat
> layar "Kelola Lahan" (`POST /api/lahan/:id/assign-mandor`). Tabel `users` sekarang
> punya kolom `full_name` yang benar-benar disimpan (dulu field nama dibuang saat
> registrasi — sudah diperbaiki).
> Role Admin/PT sekarang punya login + layar sendiri (`AdminDashboardScreen`) di app
> mobile yang sama — bukan panel web terpisah. Fungsinya: set `harga_tbs`, set
> `tarif_borongan`, dan input/backfill `sesi_panen` historis dengan tanggal & mandor bebas
> (`POST /api/harvest/admin-input`, `GET /api/lahan` & `GET /api/pekerja` sekarang juga
> mengizinkan role admin). **Akun admin tidak bisa self-register** — provisioning manual
> ke tabel `users` (lihat contoh di `docs/PRD.md` FR-024).
> `api_service.dart` di mobile sekarang benar-benar cek `res.statusCode` (lewat
> `ApiService._handle` + `ApiException`) — sebelumnya bug lama membuat error dari backend
> selalu ditampilkan sebagai "berhasil" ke user, jadi HATI-HATI kalau menyentuh method
> `_get`/`_post`/`_patch` di situ.
> **(10 Jul 2026) Verifikasi email + ganti/lupa password via PIN 6 digit** sudah
> diimplementasikan. `users` sekarang punya kolom `email` (unique) + `email_verified_at`,
> plus tabel baru `email_otps` (PIN di-hash bcrypt, expire 10 menit, max 5 percobaan,
> cooldown resend 60 detik) — lihat `backend/db/schema.sql` v3. Endpoint baru di
> `authController.js`: `GET /me`, `POST /set-email`, `/verify-email`,
> `/verify-email/resend`, `/change-password/request-pin`, `/change-password/confirm`,
> `/forgot-password/request`, `/forgot-password/reset`. `/register` dan
> `/register-mandor` sekarang mewajibkan `email`. Pengiriman email pakai `nodemailer`
> lewat Gmail SMTP (`backend/js/emailService.js`) — perlu `GMAIL_USER` +
> `GMAIL_APP_PASSWORD` di `backend/.env` (App Password Gmail, isi sendiri, masih kosong).
> Kebijakan gating di mobile: akun **baru** boleh langsung login sebelum verifikasi email
> (ada banner reminder di dashboard/timbang/admin, non-blocking); akun **lama** yang belum
> punya email sama sekali dipaksa ke `CompleteEmailScreen` sebelum masuk dashboard —
> KECUALI saat offline (fail-open, supaya tidak melanggar aturan offline-first Mandor).
> Ganti password dari profil (sudah login) tetap wajib konfirmasi password lama + PIN
> email; lupa password (belum login) via email + PIN dari layar `ForgotPasswordScreen`.
>
> **(11 Jul 2026) Modul Agronomi dihapus** — produk fokus ke manajemen jualan sawit (harga,
> timbangan, upah borongan), fitur pencatatan pupuk/kondisi pohon/hama/cuaca dianggap di luar
> scope. Semua kode terkait (`agronomyController.js`, `agronomySummaryHelper.js`,
> `AgronomyScreen`/`AgronomyProvider`/4 tab widget/`agronomi_model.dart` di mobile, integrasi ke
> chatbot AI, dan `CREATE TABLE` modul ini di `schema.sql`) sudah dihapus. Tabel yang mungkin
> sudah terlanjur ada di Supabase live TIDAK ikut di-drop (perlu migrasi terpisah kalau memang
> mau dibersihkan). Registrasi Pemilik (`POST /api/auth/register`) juga tidak lagi otomatis
> membuat 1 lahan placeholder — field `kebun_name` dihapus dari form registrasi, lahan sekarang
> **hanya** dibuat lewat layar "Kelola Lahan" → "+ Tambah Lahan" (`POST /api/lahan`). Fix
> tambahan: `mobile/android/gradle.properties` (`org.gradle.jvmargs`) diturunkan dari `-Xmx8G`
> ke `-Xmx4G` karena Gradle daemon OOM crash di mesin dev dengan RAM 15GB.
>
> **(13 Jul 2026) Modul Agronomi dihidupkan lagi — versi baru, scope lebih kecil**: fokus
> hanya 3 hal — prediksi cuaca, laporan hama, dan tracking frekuensi pemupukan (TIDAK ada
> tabel "kondisi pohon" seperti versi lama yang dihapus 11 Jul). Backend baru:
> `backend/js/agronomyController.js` (endpoint `/api/lahan/:id/cuaca`,
> `/api/lahan/:id/cuaca/prediksi`, `/api/lahan/:id/hama`, `/api/lahan/:id/pemupukan`,
> `/api/lahan/:id/pemupukan/status`), `backend/js/adminAgronomyController.js`
> (`/api/admin/agronomi-ringkasan`), dan `backend/js/agronomyHelper.js` (logika prediksi
> cuaca & status pemupukan, dipakai bareng oleh controller dan seed script). Skema baru:
> tabel `cuaca_harian`/`laporan_hama`/`pemupukan` + view `lahan_status_pemupukan` di
> `backend/db/schema.sql` (v6) — **jalankan `backend/db/migration_006_agronomi.sql` di
> Supabase SQL Editor dulu**, belum otomatis ter-apply. Prediksi cuaca murni
> rata-rata+tren dari 7 hari data aktual terakhir (bukan integrasi API cuaca eksternal —
> di luar scope, tidak ada dependency baru yang ditambahkan). Data dummy: jalankan
> `node backend/db/seed_agronomi_dummy.js` dari folder `backend/` — generate CSV ke
> `backend/db/dummy/*.csv` DAN seed langsung ke Supabase (idempoten, aman diulang).
> Belum ada UI Flutter untuk modul ini — baru backend + skema + data dummy.

---

## Koreksi Fundamental — Baca Ini Dulu

> ⚠️ PRD v2.0 lama pakai upah per-kg. Ini **salah**. Sistem koperasi yang benar:
>
> - Upah pekerja = `porsi_ha × tarif_borongan_per_ha`
> - Upah mandor = `total_ha_semua_ancak × tarif_mandor_per_ha`
> - **Bukan** `berat_kg × Rp/kg`
>
> Semua kalkulasi upah harus pakai model borongan per ha. Lihat `docs/PRD.md` Bagian 3 (Model Bisnis) dan Bagian 9 (Data Entities).

---

## Struktur Folder Wajib

```
lib/
  core/
    constants/     ← app_colors.dart, app_strings.dart, app_constants.dart,
    │                 app_text_styles.dart, app_spacing.dart, app_radius.dart
    router/        ← app_router.dart, route_guard.dart
    services/      ← supabase_service.dart, auth_service.dart,
    │                 sync_service.dart, ai_service.dart
    utils/         ← currency_formatter.dart, date_formatter.dart,
    │                 weight_calculator.dart
    widgets/       ← loading_overlay.dart, error_banner.dart,
                      offline_banner.dart
  features/
    auth/          ← screens/, providers/
    pemilik/       ← screens/, widgets/, providers/
    mandor/        ← screens/, widgets/, providers/
    harga/         ← providers/, models/
  models/          ← semua data model bersama
```

File baru **selalu** masuk folder yang sesuai. Kalau ragu, tanya dulu.

---

## 10 Aturan Wajib — Tidak Ada Pengecualian

### 1. Dilarang Hardcode

```dart
// ❌ Semua ini dilarang
Container(color: Color(0xFF2D5016))
Text('Total', style: TextStyle(color: Colors.grey, fontSize: 14))
Padding(padding: EdgeInsets.all(16))
BorderRadius.circular(12)
Timer(Duration(minutes: 20), ...)

// ✅ Wajib pakai token
Container(color: AppColors.primary)
Text('Total', style: AppTextStyles.labelMedium)
Padding(padding: EdgeInsets.all(AppSpacing.lg))
BorderRadius.circular(AppRadius.card)
Timer(Duration(minutes: kAutosaveIntervalMenit), ...)
```

### 2. Dilarang String Literal di Widget

```dart
// ❌
Text('Total Panen Bulan Ini')
SnackBar(content: Text('Data berhasil disimpan'))

// ✅
Text(AppStrings.labelTotalPanen)
SnackBar(content: Text(AppStrings.successDataTersimpan))
```

### 3. Dilarang Logika Bisnis di Screen

```dart
// ❌ di dalam build() atau widget
final bersih = bruto - tara;
final upah = porsiHa * tarifPerHa;

// ✅ taruh di provider atau utils
final bersih = WeightCalculator.hitungBersih(bruto, tara);
final upah = BoronganCalculator.hitungUpah(porsiHa, tarifPerHa);
```

### 4. Wajib Try-Catch di Semua Fungsi Async

```dart
Future<void> loadData() async {
  _isLoading = true;
  _errorMessage = null;
  notifyListeners();
  try {
    final result = await _service.fetchData();
    _data = result;
  } on PostgrestException catch (e) {
    _errorMessage = AppStrings.errorDatabase;
    debugPrint('[NamaClass] PostgrestException: ${e.message}');
  } on SocketException {
    _errorMessage = AppStrings.errorTidakAdaKoneksi;
    debugPrint('[NamaClass] SocketException: no internet');
  } catch (e, st) {
    _errorMessage = AppStrings.errorUmum;
    debugPrint('[NamaClass] Error: $e\n$st');
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}
```

### 5. Null Safety — Dilarang Bang Operator Sembarangan

```dart
// ❌ bisa crash di production
final nama = user!.name!;

// ✅
final nama = user?.name ?? 'Pengguna';
```

### 6. Dilarang Hapus Komentar Existing

Jangan hapus `// TODO:`, `// FIXME:`, atau komentar penjelasan tanpa izin eksplisit.

### 7. Maksimal 1 Tombol PRIMARY per Screen

```dart
// ❌ dua PRIMARY = salah
ElevatedButton(onPressed: simpan, child: Text('Simpan'))
ElevatedButton(onPressed: kirim, child: Text('Kirim'))

// ✅ satu PRIMARY, satu SECONDARY
ElevatedButton(onPressed: kirim, child: Text('Kirim'))   // primary
OutlinedButton(onPressed: simpan, child: Text('Simpan')) // secondary
```

### 8. Background Scaffold Pakai AppColors.background

```dart
// ❌
Scaffold(backgroundColor: Colors.white)

// ✅
Scaffold(backgroundColor: AppColors.background)  // off-white tanah
// Card dalam screen pakai AppColors.surface (putih)
```

### 9. Angka Rupiah & KG Pakai NumberStyle

```dart
// ❌
Text('Rp ${nilai.toStringAsFixed(0)}')
Text('${berat} kg')

// ✅
Text(formatRupiah(nilai), style: AppTextStyles.numberLarge)
Text('${berat.toStringAsFixed(1)} kg', style: AppTextStyles.numberMedium)
```

### 10. Offline-First untuk Mandor

```dart
// SELALU simpan ke antrian lokal (SharedPreferences) dulu, baru upload ke backend/Supabase
// JANGAN hapus dari antrian lokal sebelum konfirmasi sukses dari backend
// Sync harus idempoten — aman dipanggil berkali-kali
```

---

## Cara Kerja Bisnis — Wajib Diingat

1. **Harga TBS/kg dari PT** — load dari tabel `harga_tbs`, mandor tidak bisa ubah
2. **Tarif borongan/ha dari Admin** — load dari `tarif_borongan`, mandor tidak bisa ubah
3. **Snapshot wajib** — harga & tarif di-snapshot ke setiap record sesi panen saat disimpan. Tidak pernah berubah retroaktif
4. **Berat bersih** = `bruto - tara`. Tolak jika bruto ≤ tara
5. **Upah pekerja** = `porsi_ha × tarif_pekerja_per_ha` (borongan per ancak)
6. **Upah mandor** = `total_ha_semua_ancak × tarif_mandor_per_ha`
7. **Lock 15 menit** — `is_locked = TRUE` setelah 15 menit. Tidak bisa diedit dari client
8. **Offline-first** — data Mandor selalu ke antrian lokal (SharedPreferences) dulu, baru sync ke backend/Supabase
9. **Autosave 20 menit** — timer reset setiap ada perubahan di form aktif Mandor
10. **Otorisasi role ketat** — ditegakkan di middleware backend (`authMiddleware` + `roleMiddleware`), bukan RLS Postgres. Pemilik hanya lihat lahannya. Mandor hanya akses lahan yang `status = 'approved'` di `lahan_mandor`
11. **AI chatbot via backend** — Flutter tidak boleh panggil Gemini API langsung. Selalu lewat `POST /api/chatbot/message` di backend Node.js

---

## Format Respons yang Diharapkan

### Sebelum Kode Kompleks — Tulis Pseudo-code Dulu

```dart
// PSEUDO-CODE:
// 1. Load harga aktif dari Supabase
// 2. Load tarif borongan aktif
// 3. Hitung berat bersih = bruto - tara
// 4. Hitung nilai jual = bersih × harga
// 5. Hitung upah per pekerja = porsi_ha × tarif
// 6. Simpan ke sesi_panen + ancak_pekerja dalam satu transaksi
// 7. Jika offline → simpan ke antrian lokal (SharedPreferences) dengan status pending_sync
Future<void> kirimDataPanen(...) async {
  // implementasi...
}
```

### Untuk Fitur Baru — Jawab Dalam Urutan Ini

1. **Layer yang terdampak** — model / provider / service / screen mana saja
2. **File yang dibuat/dimodifikasi** — path lengkap
3. **Kode** — model → provider/service → screen
4. **Catatan** — edge case, hal yang perlu dikonfirmasi

### Perubahan Sebagian File

Jangan tulis ulang seluruh file. Gunakan:
```dart
// ... kode lain tetap sama ...
```

---

## Snippet Siap Pakai

### Query Harga TBS Aktif

```dart
final harga = await supabase
  .from('harga_tbs')
  .select()
  .lte('berlaku_dari', DateTime.now().toIso8601String().split('T')[0])
  .or('berlaku_sampai.is.null,berlaku_sampai.gte.${DateTime.now().toIso8601String().split('T')[0]}')
  .order('berlaku_dari', ascending: false)
  .limit(1)
  .single();
```

### Query Tarif Borongan Aktif (per lahan atau global)

```dart
// Cek tarif spesifik lahan dulu, fallback ke global
var tarif = await supabase
  .from('tarif_borongan')
  .select()
  .eq('lahan_id', lahanId)
  .order('berlaku_dari', ascending: false)
  .limit(1)
  .maybeSingle();

tarif ??= await supabase
  .from('tarif_borongan')
  .select()
  .is_('lahan_id', null)
  .order('berlaku_dari', ascending: false)
  .limit(1)
  .single();
```

### Format Rupiah

```dart
// Dari core/utils/currency_formatter.dart
formatRupiah(2150)        // → "Rp 2.150"
formatRupiah(22575000)    // → "Rp 22.575.000"
```

### Cek & Tampilkan Offline Banner

```dart
// Selalu pakai OfflineBanner dari core/widgets/
if (provider.isOffline) const OfflineBanner(),
```

### Kalkulasi Upah Borongan

```dart
// Dari core/utils/borongan_calculator.dart (buat jika belum ada)
double hitungUpahPekerja(double porsiHa, double tarifPerHa) =>
  porsiHa * tarifPerHa;

double hitungUpahMandor(double totalHa, double tarifMandorPerHa) =>
  totalHa * tarifMandorPerHa;

double hitungNilaiJual(double beratBersihKg, double hargaPerKg) =>
  beratBersihKg * hargaPerKg;
```

---

## Checklist Sebelum Bilang Selesai

- [ ] Tidak ada magic number — semua dari `app_constants.dart`
- [ ] Tidak ada string literal di widget — semua dari `app_strings.dart`
- [ ] Tidak ada warna hardcode — semua dari `app_colors.dart`
- [ ] Tidak ada font/size inline — semua dari `app_text_styles.dart`
- [ ] Tidak ada spacing hardcode — semua dari `app_spacing.dart`
- [ ] Null safety ditangani benar, tidak ada `!` sembarangan
- [ ] Semua fungsi async punya try-catch
- [ ] File ada di folder yang benar sesuai architecture.md
- [ ] Tidak ada package baru tanpa update tech-stack.md
- [ ] Komentar existing tidak dihapus
- [ ] Maksimal 1 tombol PRIMARY per screen
- [ ] Scaffold background pakai `AppColors.background`
- [ ] Kalkulasi upah pakai model borongan (per ha), bukan per kg
- [ ] AI chatbot selalu lewat backend Node.js, tidak langsung dari Flutter. API key Gemini ada di .env backend