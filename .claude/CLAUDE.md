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
>
> **(17 Jul 2026) Dashboard Koperasi (Admin) + Card Status Koperasi (Pemilik) — PRD v2.2**:
> Admin sekarang punya visibilitas kolektif atas seluruh anggota koperasi (bukan lagi cuma
> set harga/tarif seperti PT konvensional) — ini pergeseran dari sistem yang individual
> ("Admin mengurus lahan per lahan") ke yang berorientasi kelompok ("Admin melihat & mengelola
> koperasi sebagai satu kesatuan"). Tabel baru `koperasi_config` (MONTHLY_SHU_POOL per bulan) +
> view `v_koperasi_stats_bulan_ini` di `backend/db/schema.sql` (v7) — jalankan
> `backend/db/migration_007_koperasi.sql` di Supabase SQL Editor dulu. Logika agregasi
> (produksi per anggota, tren bulanan, deteksi anggota turun produksi) ada di
> `backend/js/koperasiHelper.js`, dipakai bareng oleh 3 tempat: `adminKoperasiController.js`
> (`GET /api/admin/koperasi-stats` — cache in-memory 5 menit untuk rentang default bulan
> berjalan, `PUT /api/admin/koperasi-config`, `GET /api/admin/anggota-detail/:pemilik_id`
> read-only, `GET /api/admin/koperasi-ekspor` CSV), `pemilikKoperasiController.js`
> (`GET /api/pemilik/koperasi-summary` — sengaja HANYA mengembalikan rank & rata-rata agregat,
> tidak pernah data anggota lain, untuk jaga privasi), dan `chatbotController.js` (system
> prompt Pemilik sekarang menyertakan posisi koperasi). Flutter:
> `AdminKoperasiScreen` (`screens/admin_koperasi_screen.dart`, ditautkan dari section baru
> "Koperasi" di `AdminDashboardScreen`) menampilkan 4 kartu statistik, top 5 kontributor,
> grafik tren (fl_chart), alert anggota turun produksi, set SHU pool, filter periode, ekspor
> CSV; `AdminAnggotaDetailScreen` untuk detail read-only per anggota; `StatusKoperasiCard`
> (`widgets/status_koperasi_card.dart`) dipasang di `DashboardScreen` (dashboard Pemilik)
> menampilkan kontribusi %, peringkat, estimasi SHU + disclaimer RAT, mini-tren 3 bulan, dan
> pesan motivasi. Screen-screen baru ini memakai token `AppColors`/`AppTextStyles`/
> `AppSpacing`/`AppRadius`/`AppStrings` (mengikuti pola `admin_ekspor_screen.dart`, BUKAN
> pola lama `admin_dashboard_screen.dart`/`dashboard_screen.dart` yang masih hardcode warna
> — keduanya dibiarkan apa adanya, di luar scope perubahan ini selain penambahan section/card
> baru).
>
> **(17 Jul 2026) Fase 2.1 — Modul Manajemen Kemitraan Formal dieksekusi ke kode**, mengikuti
> spesifikasi di `docs/PRD-fase2.md` §1 (v3.1). Skema baru: tabel `keanggotaan` (siklus hidup
> pending→aktif→nonaktif/keluar, nomor anggota, kelas anggota) + `kontrak_keanggotaan`
> (snapshot teks kontrak per persetujuan, e-signature sederhana checkbox+timestamp+device,
> BUKAN PKI resmi) di `backend/db/schema.sql` (v8, idempoten — **belum dijalankan ke Supabase
> sungguhan**, jalankan manual di SQL Editor). View `v_koperasi_stats_bulan_ini.total_anggota_aktif`
> diubah basisnya dari `lahan.status_verifikasi='verified'` jadi `keanggotaan.status='aktif'`
> (breaking change disengaja, `adminKoperasiController.js` cabang custom-range ikut disesuaikan).
> Backend: `backend/js/kemitraanHelper.js` (generate nomor anggota `KOP-2026-0001`, template
> kontrak — masih dihardcode satu versi karena manajemen versi template FR-M11 di luar scope
> MVP), `adminKemitraanController.js` (list/detail/setujui/ubah status, mount `/api/admin`),
> `pemilikKemitraanController.js` (profil keanggotaan, setujui/tolak kontrak, mount
> `/api/pemilik`). `authController.js` `/register` sekarang otomatis bikin baris keanggotaan
> `pending` (FR-M01, best-effort — gagal insert tidak menggagalkan registrasi, sama pola
> dengan pengiriman OTP). Mobile: `AdminKemitraanScreen` + `AdminKemitraanDetailScreen`
> (ditautkan dari section "Koperasi" di `AdminDashboardScreen`), `ProfilKeanggotaanScreen`
> (ikon AppBar baru di `DashboardScreen` Pemilik) — ketiganya token-based mengikuti pola
> `admin_koperasi_screen.dart`. **DC-12 dijaga**: status `pending` tidak menghalangi fitur
> operasional apa pun, murni prasyarat modul keuangan koperasi di fase berikutnya.
>
> Sekalian dieksekusi FR-D12 (§2 `docs/PRD-fase2.md`, keputusan bisnis 17 Jul 2026): label
> harga di UI Mandor/Pemilik/Admin direname dari "Harga TBS/kg" jadi **"Harga Dasar Koperasi"**
> + tooltip edukasi (`upah_calc_card.dart`, `timbang_screen.dart`, `admin_dashboard_screen.dart`)
> — kolom database `harga_tbs` sendiri TIDAK direname.
>
> **(17 Jul 2026) Fase 2.2, 2.3, 2.4 — seluruh sisa `docs/PRD-fase2.md` dieksekusi ke kode**
> di sesi yang sama, menyambung langsung dari Fase 2.1 di atas. `backend/db/schema.sql` naik
> sampai **v11** (v9 Distribusi PT, v10 SHU Final, v11 Saprotan) — **belum ada satupun dari
> v8-v11 yang dijalankan ke Supabase live**, harus dijalankan manual & berurutan di SQL Editor
> sebelum backend baru berfungsi (v11 py dependent ke v10 lewat FK `cicilan_pinjaman.shu_final_id_sumber → shu_final(id)`).
>
> **Fase 2.2 (Distribusi & Penjualan ke PT)**: tabel `invoice_pt`/`invoice_pt_detail`
> (+ kolom tambahan `nilai_jual_dasar` snapshot, di luar skema asli PRD — untuk hitung
> `margin_kolektif` tanpa re-join `sesi_panen`)/`pembayaran_pt`. Backend: `distribusiHelper.js`
> (nomor invoice, upload PDF ke bucket **`invoice-pt`** — bucket ini harus dibuat manual di
> Supabase Storage dashboard, belum ada script pembuatannya), `invoicePdfGenerator.js` (pakai
> `pdfkit`, dependency baru — lihat `docs/tech-stack.md`), `adminDistribusiController.js` (buat
> invoice dari sesi belum ditagih, generate PDF, kirim, catat pembayaran, batalkan,
> rekonsiliasi, ekspor). `csvHelper.js` diekstrak dari duplikasi `adminKoperasiController.js`
> supaya dipakai bareng 4 controller ekspor CSV.
>
> **Fase 2.3 (SHU Final & Simpanan)**: tabel `simpanan_anggota`/`shu_final` + kolom
> `rasio_shu_dari_panen_persen`/`rasio_shu_dari_simpanan_persen` (default 60/40) di
> `koperasi_config`. Backend: `shuHelper.js` (saldo simpanan, rasio, kontribusi panen/simpanan
> per tahun buku), `adminShuController.js` (`POST /shu/hitung` = mesin utama tutup buku
> tahunan: `total_shu_pool_tahunan` = `margin_kolektif` invoice **LUNAS** tahun itu dikurangi
> biaya operasional input manual Admin — BUKAN `total_tagihan` mentah). `PUT
> /api/admin/koperasi-config` (sudah ada sejak v2.2) diperluas terima rasio SHU opsional.
>
> **Fase 2.4 (Saprotan & Pinjaman)**: tabel `inventaris_saprotan`/`mutasi_saprotan`/
> `pengajuan_pinjaman`/`cicilan_pinjaman`/`pembayaran_mandiri_pinjaman`. Backend:
> `saprotanHelper.js` — 3 fungsi kunci: `buatJadwalCicilan` (bagi rata nilai pinjaman per tahun
> buku), `potongCicilanDariShu` (FR-SAP12+FR-SAP19, dipanggil dari dalam
> `adminShuController.js` `POST /shu/hitung` SETELAH baris `shu_final` tersimpan — inilah
> titik sambung dua modul, kalau ubah salah satu cek yang lain), `alokasikanPembayaranMandiri`
> (FR-SAP16/17, waterfall ke cicilan status≠lunas paling awal). Alur approve pinjaman
> **saprotan** vs **modal_tunai** beda: saprotan disetujui+disalurkan+jadwal-cicilan dibuat
> sekaligus dalam 1 endpoint (`POST /pinjaman/:id/setujui`), modal_tunai baru disetujui dulu
> (tanpa jadwal cicilan), penyaluran+jadwal-cicilan menyusul lewat endpoint terpisah
> (`POST /pinjaman/:id/salurkan`) — jangan disamakan alurnya kalau nambah fitur di sini.
>
> Mobile Fase 2.2-2.4: 11 screen baru (`admin_distribusi_screen`, `admin_buat_invoice_screen`,
> `admin_invoice_detail_screen`, `admin_simpanan_screen`, `admin_shu_screen`,
> `simpanan_saya_screen`, `shu_saya_screen`, `admin_saprotan_screen`, `admin_pinjaman_screen`,
> `admin_pinjaman_detail_screen`, `ajukan_pinjaman_screen`, `pinjaman_saya_screen`,
> `pinjaman_detail_screen` — 13 sebenarnya), semua token-based. Dashboard Pemilik AppBar sudah
> penuh (5 ikon) jadi 3 layar baru (Simpanan/SHU/Pinjaman Saya) digabung ke satu
> `PopupMenuButton` "Keuangan Koperasi" alih-alih nambah ikon satu-satu — perhatikan ini kalau
> mau nambah entry point Pemilik lagi, section admin_dashboard_screen "Koperasi" juga sudah
> lumayan panjang (6 tombol).
>
> **Verifikasi**: `node -c` bersih untuk seluruh `backend/js/*.js`, `dart analyze lib` bersih
> (cuma 1 warning deprecation lama tak terkait). **Belum ada testing end-to-end** terhadap
> Supabase live sama sekali untuk keempat modul Fase 2 — migrasi belum dijalankan, jadi belum
> ada satupun endpoint modul 2.1-2.4 yang benar-benar dicoba jalan.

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