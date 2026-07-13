# ui-system.md — Design System & UI Requirements PALM

> Dokumen ini adalah **kontrak visual** proyek. Setiap warna, ukuran font,
> spacing, dan radius yang dipakai di seluruh app WAJIB berasal dari token
> di sini. Tidak ada nilai hardcode di widget manapun.
>
> Baca dokumen ini sebelum membuat atau memodifikasi widget apapun.
> Semua token hidup di `lib/core/constants/app_colors.dart`,
> `lib/core/constants/app_text_styles.dart`, dan
> `lib/core/constants/app_spacing.dart`.

---

## 1. Filosofi Visual

PALM adalah app koperasi sawit — bukan fintech, bukan e-commerce.
Visual harus terasa **lapangan + terpercaya**: hangat, mudah dibaca di
bawah sinar matahari, tidak ramai, tidak mencolok.

Tiga prinsip:
- **Hierarchy dulu** — mata harus tahu dalam 1 detik apa yang paling penting di setiap screen
- **Kontras cukup** — semua teks wajib contrast ratio ≥ 4.5:1 (WCAG AA), karena mandor pakai app di outdoor
- **Satu aksen** — hanya hijau sawit yang boleh jadi warna aksi utama. Warna lain hanya untuk status

---

## 2. Color System

### 2.1 Palette Token

Semua warna didefinisikan di `lib/core/constants/app_colors.dart`.
**Dilarang keras** memakai hex langsung di widget — selalu pakai nama token.

```dart
// lib/core/constants/app_colors.dart

class AppColors {

  // ── PRIMARY — Hijau Sawit ──────────────────────────────────────────
  // Dipakai untuk: tombol utama, ikon aktif, header, aksen brand
  static const Color primary          = Color(0xFF2D5016); // Hijau tua — CTA utama
  static const Color primaryMid       = Color(0xFF4A7C2A); // Hijau sedang — hover/pressed state
  static const Color primaryLight     = Color(0xFF7AB648); // Hijau muda — icon on dark bg
  static const Color primarySurface   = Color(0xFFEAF3DE); // Hijau pucat — background badge, chip aktif
  static const Color primaryBorder    = Color(0xFFB8D98A); // Hijau border — chip, card highlight

  // ── NEUTRAL — Abu & Tanah ─────────────────────────────────────────
  // Dipakai untuk: background, teks, border, divider
  static const Color background       = Color(0xFFF7F6F2); // Background app utama (off-white tanah)
  static const Color surface          = Color(0xFFFFFFFF); // Background card, modal, input
  static const Color surfaceVariant   = Color(0xFFF0EFE9); // Background section alternating, row tabel
  static const Color border           = Color(0xFFE2E0D8); // Border card, input, divider
  static const Color borderStrong     = Color(0xFFC8C6BC); // Border focused input, separator kuat

  // ── TEXT ─────────────────────────────────────────────────────────
  // Hierarki teks: primary > secondary > tertiary > disabled
  static const Color textPrimary      = Color(0xFF1A1A18); // Judul, label utama, angka penting
  static const Color textSecondary    = Color(0xFF52514E); // Label form, deskripsi, metadata
  static const Color textTertiary     = Color(0xFF8A8880); // Placeholder, timestamp, catatan kecil
  static const Color textDisabled     = Color(0xFFBBB9B3); // Input disabled, teks tidak aktif
  static const Color textOnPrimary    = Color(0xFFFFFFFF); // Teks di atas background hijau primary
  static const Color textOnDark       = Color(0xFFFFFFFF); // Teks di atas background gelap manapun

  // ── SEMANTIC — Status ─────────────────────────────────────────────
  // Dipakai HANYA untuk status/feedback — jangan dipakai sebagai dekorasi

  // Sukses / Approved / Panen naik
  static const Color success          = Color(0xFF1B8A5A); // Teks & ikon sukses
  static const Color successSurface   = Color(0xFFE6F6EE); // Background badge sukses
  static const Color successBorder    = Color(0xFF8DD4B0); // Border badge sukses

  // Warning / Perlu Perhatian / Pending
  static const Color warning          = Color(0xFFB45309); // Teks & ikon warning
  static const Color warningSurface   = Color(0xFFFEF3C7); // Background badge warning
  static const Color warningBorder    = Color(0xFFFBBF24); // Border badge warning

  // Danger / Revoked / Error / Panen turun
  static const Color danger           = Color(0xFFC0392B); // Teks & ikon error
  static const Color dangerSurface    = Color(0xFFFDEAEA); // Background badge error
  static const Color dangerBorder     = Color(0xFFF4A8A8); // Border badge error

  // Info / Pending request / Notifikasi
  static const Color info             = Color(0xFF1A6BB5); // Teks & ikon info
  static const Color infoSurface      = Color(0xFFEAF2FB); // Background badge info
  static const Color infoBorder       = Color(0xFF93C5FD); // Border badge info

  // ── CHART ────────────────────────────────────────────────────────
  // Warna khusus untuk grafik fl_chart — urutan ini yang dipakai
  static const Color chartBlue        = Color(0xFF2A78D6); // Lahan A / garis harga
  static const Color chartGreen       = Color(0xFF1BAF7A); // Lahan B / tren naik
  static const Color chartAmber       = Color(0xFFEDA100); // Lahan C / tren turun
  static const Color chartPurple      = Color(0xFF7C3AED); // Lahan D (jika ada)
  static const Color chartRed         = Color(0xFFE34948); // Negatif / penurunan tajam

  // ── ROLE IDENTITY ─────────────────────────────────────────────────
  // Aksen kecil untuk membedakan tampilan role — dipakai di header & badge role
  static const Color roleOwner        = Color(0xFF2D5016); // Pemilik Kebun — hijau primary
  static const Color roleMandor       = Color(0xFF633806); // Mandor — coklat tanah
  static const Color roleMandorLight  = Color(0xFFFAEEDA); // Surface untuk badge Mandor
}
```

### 2.2 Aturan Penggunaan Warna

| Token | Dipakai untuk | TIDAK boleh dipakai untuk |
|---|---|---|
| `primary` | Tombol utama, FAB, bottom nav aktif, link | Background section, dekorasi |
| `primarySurface` | Background chip aktif, badge role pemilik | Background card utama |
| `background` | Scaffold background seluruh app | Background card (pakai `surface`) |
| `surface` | Card, bottom sheet, input field, modal | Scaffold background |
| `surfaceVariant` | Row tabel alternating, section terpisah | Card utama |
| `success/warning/danger/info` | Teks & ikon status saja | Tombol, background besar |
| `successSurface` dst | Background badge status saja | Background card atau section |
| `chartBlue` dst | Hanya di fl_chart | UI biasa |
| `textPrimary` | Judul, angka penting, label utama | Placeholder, catatan kecil |
| `textSecondary` | Label form, deskripsi, metadata | Judul utama |
| `textTertiary` | Placeholder, timestamp | Label yang harus terbaca jelas |

### 2.3 Hierarki Warna — Visual Map

```
LAYER 0 — App background
  AppColors.background (#F7F6F2) ← seluruh Scaffold

  LAYER 1 — Card / Surface
    AppColors.surface (#FFFFFF) ← semua Card, Container utama
    Border: AppColors.border (#E2E0D8)

    LAYER 2 — Elemen dalam card
      AppColors.surfaceVariant (#F0EFE9) ← row alternating, sub-section

      LAYER 3 — Interaktif / Status
        AppColors.primary (#2D5016) ← tombol, aksen aktif
        AppColors.success/warning/danger ← badge, indikator
```

---

## 3. Typography System

### 3.1 Font

```dart
// Semua teks pakai Inter — sudah tersedia di Google Fonts
// Tambah ke pubspec.yaml:
// google_fonts: ^6.2.1

// lib/core/constants/app_text_styles.dart
import 'package:google_fonts/google_fonts.dart';
```

Alasan Inter: dirancang untuk readability di layar kecil, bobot numerik yang
bersih (penting untuk angka kg dan Rupiah), dan bebas lisensi.

### 3.2 Type Scale

```dart
class AppTextStyles {

  // ── DISPLAY ── Angka besar, judul hero ────────────────────────────
  // Dipakai: total panen di dashboard, nilai Rupiah utama
  static TextStyle displayLarge = GoogleFonts.inter(
    fontSize: 32, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary, height: 1.2,
    letterSpacing: -0.5,
  );

  static TextStyle displaySmall = GoogleFonts.inter(
    fontSize: 24, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.3,
    letterSpacing: -0.3,
  );

  // ── HEADING ── Judul section, judul card ──────────────────────────
  // Dipakai: nama lahan, nama section di dashboard
  static TextStyle headingLarge = GoogleFonts.inter(
    fontSize: 20, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.4,
  );

  static TextStyle headingMedium = GoogleFonts.inter(
    fontSize: 17, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.4,
  );

  static TextStyle headingSmall = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.5,
  );

  // ── BODY ── Konten utama, deskripsi, label ────────────────────────
  // Dipakai: isi form, deskripsi lahan, pesan chat AI
  static TextStyle bodyLarge = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w400,
    color: AppColors.textPrimary, height: 1.6,
  );

  static TextStyle bodyMedium = GoogleFonts.inter(
    fontSize: 13, fontWeight: FontWeight.w400,
    color: AppColors.textSecondary, height: 1.6,
  );

  static TextStyle bodySmall = GoogleFonts.inter(
    fontSize: 12, fontWeight: FontWeight.w400,
    color: AppColors.textTertiary, height: 1.5,
  );

  // ── LABEL ── Label form, chip, badge, tab ─────────────────────────
  // Dipakai: label input field, status badge, tab bar
  static TextStyle labelLarge = GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.w500,
    color: AppColors.textPrimary, height: 1.4,
    letterSpacing: 0.1,
  );

  static TextStyle labelMedium = GoogleFonts.inter(
    fontSize: 12, fontWeight: FontWeight.w500,
    color: AppColors.textSecondary, height: 1.4,
    letterSpacing: 0.1,
  );

  static TextStyle labelSmall = GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w500,
    color: AppColors.textTertiary, height: 1.4,
    letterSpacing: 0.5,   // Sedikit wider untuk readability di ukuran kecil
  );

  // ── CAPTION ── Timestamp, metadata, keterangan kecil ─────────────
  // Dipakai: "Diinput 10 menit lalu", "Sertif: HGU-xxx"
  static TextStyle caption = GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w400,
    color: AppColors.textTertiary, height: 1.4,
  );

  // ── NUMBER ── Angka penting: berat, harga, upah ───────────────────
  // Dipakai: berat bersih kg, harga Rp, total upah
  // Tabular figures agar angka tidak bergeser saat update realtime
  static TextStyle numberLarge = GoogleFonts.inter(
    fontSize: 28, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary, height: 1.1,
    letterSpacing: -0.5,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static TextStyle numberMedium = GoogleFonts.inter(
    fontSize: 20, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static TextStyle numberSmall = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  // ── BUTTON ── Teks di dalam tombol ───────────────────────────────
  static TextStyle buttonLarge = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w600,
    color: AppColors.textOnPrimary, height: 1.0,
    letterSpacing: 0.2,
  );

  static TextStyle buttonMedium = GoogleFonts.inter(
    fontSize: 13, fontWeight: FontWeight.w600,
    color: AppColors.textOnPrimary, height: 1.0,
    letterSpacing: 0.2,
  );

  // ── OVERLINE ── Label kategori di atas heading ────────────────────
  // Dipakai: "LAHAN A", "MINGGU INI", label section kecil
  static TextStyle overline = GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w600,
    color: AppColors.textTertiary, height: 1.4,
    letterSpacing: 1.0,   // Spaced out — ini yang bikin terasa "label"
  );
}
```

### 3.3 Hierarki Typography — Kapan Pakai Apa

```
Screen: Dashboard Pemilik
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
overline       → "TOTAL PANEN BULAN INI"
numberLarge    → "24.6 ton"
bodySmall      → "+12% vs bulan lalu"
────────────────────────────────────────
headingMedium  → "Lahan A — Blok Timur"
labelMedium    → "12 ha · Pohon 18 thn"
numberSmall    → "9.2 ton"
bodySmall      → "dari target 10 ton"
────────────────────────────────────────
labelSmall     → "PREDIKSI & REKOMENDASI"
bodyMedium     → "Estimasi panen Lahan A: 14 Juli 2025"
```

### 3.4 Aturan Typography

| Aturan | Detail |
|---|---|
| Angka kg dan Rupiah | Selalu `numberLarge/Medium/Small` — pakai tabular figures |
| Judul section | `headingMedium` dengan `AppColors.textPrimary` |
| Label di atas field form | `labelMedium` dengan `AppColors.textSecondary` |
| Placeholder di input | `bodyMedium` dengan `AppColors.textTertiary` |
| Timestamp & metadata | `caption` atau `bodySmall` dengan `AppColors.textTertiary` |
| Teks tombol | Selalu `buttonLarge` atau `buttonMedium` — jangan pakai `bodyLarge` |
| Label kategori / section kecil | `overline` — huruf kapital semua, letter-spacing lebar |
| **DILARANG** | Mix dua style di satu TextRun tanpa alasan jelas |

---

## 4. Spacing System

```dart
// lib/core/constants/app_spacing.dart

class AppSpacing {
  // Base unit: 4px
  // Semua spacing adalah kelipatan 4

  static const double xs   = 4.0;   // Gap antar ikon kecil dan teks
  static const double sm   = 8.0;   // Padding dalam badge, chip
  static const double md   = 12.0;  // Gap antar elemen dalam card
  static const double lg   = 16.0;  // Padding dalam card, padding horizontal screen
  static const double xl   = 20.0;  // Gap antar card
  static const double xl2  = 24.0;  // Padding section
  static const double xl3  = 32.0;  // Gap antar section besar
  static const double xl4  = 40.0;  // Padding top hero / header
  static const double xl5  = 48.0;  // Bottom padding untuk nav bar clearance

  // Horizontal screen padding — konsisten di semua screen
  static const double screenH = 16.0;  // Selalu pakai ini untuk padding kiri-kanan

  // Gap khusus komponen
  static const double cardPadding     = 16.0;  // Padding dalam Card
  static const double cardGap         = 12.0;  // Gap antar Card dalam list
  static const double formFieldGap    = 16.0;  // Gap antar field dalam form
  static const double labelFieldGap   = 6.0;   // Gap antara label dan input field
  static const double iconTextGap     = 8.0;   // Gap antara ikon dan teks
  static const double sectionGap      = 24.0;  // Gap antar section dalam screen
  static const double listItemPadding = 14.0;  // Padding vertikal item list
}
```

---

## 5. Border Radius System

```dart
// lib/core/constants/app_radius.dart

class AppRadius {
  static const double xs   = 4.0;   // Badge teks kecil
  static const double sm   = 8.0;   // Chip, tag, input field
  static const double md   = 12.0;  // Card kecil, bottom sheet item
  static const double lg   = 16.0;  // Card utama, modal
  static const double xl   = 20.0;  // Bottom sheet, large card
  static const double full = 100.0; // Button pill, avatar

  // Konvensi per komponen — WAJIB konsisten
  static const double card        = 12.0;
  static const double cardSmall   = 8.0;
  static const double button      = 10.0;
  static const double buttonPill  = 100.0;
  static const double input       = 8.0;
  static const double badge       = 4.0;
  static const double chip        = 100.0;
  static const double bottomSheet = 20.0;
  static const double modal       = 16.0;
}
```

---

## 6. Component Specs

### 6.1 Tombol

```
HIERARCHY TOMBOL — gunakan sesuai urutan kepentingan:

PRIMARY (satu per screen, aksi utama)
  Background : AppColors.primary
  Teks       : AppTextStyles.buttonLarge + AppColors.textOnPrimary
  Height     : 52dp (minimum touch target)
  Radius     : AppRadius.button (10dp)
  Padding    : 16dp horizontal
  Contoh     : "Kirim Data", "Simpan", "Approve"

SECONDARY (aksi pendukung)
  Background : AppColors.surface
  Border     : 1px AppColors.borderStrong
  Teks       : AppTextStyles.buttonMedium + AppColors.textPrimary
  Height     : 44dp
  Radius     : AppRadius.button (10dp)
  Contoh     : "Batal", "Lihat Detail", "Reset"

GHOST / TEXT BUTTON (aksi tersier, tidak destructive)
  Background : transparent
  Teks       : AppTextStyles.labelLarge + AppColors.primary
  Contoh     : "Lihat semua", "Kembali"

DANGER (aksi destructive — revoke, hapus)
  Background : AppColors.dangerSurface
  Border     : 1px AppColors.dangerBorder
  Teks       : AppTextStyles.buttonMedium + AppColors.danger
  Contoh     : "Cabut Akses", "Hapus"

ATURAN:
- Maksimal 1 PRIMARY per screen
- Tombol PRIMARY selalu di bagian bawah screen (thumb zone)
- Jangan pakai DANGER untuk aksi yang tidak irreversible
- Minimum touch area 44x44dp untuk semua tombol
```

### 6.2 Card

```
CARD UTAMA
  Background  : AppColors.surface
  Border      : 1px AppColors.border
  Border radius: AppRadius.card (12dp)
  Padding     : AppSpacing.cardPadding (16dp) semua sisi
  Shadow      : TIDAK ADA — gunakan border saja
  Gap antar card: AppSpacing.cardGap (12dp)

CARD STATUS LAHAN
  Background  : AppColors.surface
  Border kiri : 3dp solid (warna sesuai status)
    - Optimal        → AppColors.success
    - Perlu perhatian → AppColors.warning
    - Segera replanting → AppColors.danger
  Radius kanan: AppRadius.card
  Radius kiri : 0 (border kiri harus flush)

SUB-CARD / INFO BOX (di dalam card utama)
  Background  : AppColors.surfaceVariant
  Border      : 1px AppColors.border
  Radius      : AppRadius.cardSmall (8dp)
  Padding     : AppSpacing.md (12dp)
```

### 6.3 Badge & Chip

```
BADGE STATUS (label kecil — approved, pending, dll)
  Padding    : 2dp vertical, 8dp horizontal
  Radius     : AppRadius.badge (4dp)
  Font       : AppTextStyles.labelSmall

  Warna per status:
  ┌─────────────────┬────────────────────┬────────────────────┐
  │ Status          │ Background         │ Teks               │
  ├─────────────────┼────────────────────┼────────────────────┤
  │ Approved / Aktif│ successSurface     │ success            │
  │ Pending         │ warningSurface     │ warning            │
  │ Rejected/Revoked│ dangerSurface      │ danger             │
  │ Info / Draft    │ infoSurface        │ info               │
  │ Netral          │ surfaceVariant     │ textSecondary      │
  └─────────────────┴────────────────────┴────────────────────┘

CHIP FILTER (toggle mingguan/bulanan, pilih lahan)
  Padding      : 6dp vertical, 14dp horizontal
  Radius       : AppRadius.chip (100dp — pill)
  Font         : AppTextStyles.labelMedium
  State aktif  : bg=primarySurface, border=primaryBorder, teks=primary
  State non-aktif: bg=surface, border=border, teks=textSecondary
```

### 6.4 Input Field

```
INPUT FIELD
  Background  : AppColors.surface
  Border      : 1px AppColors.border
  Border focused: 1.5px AppColors.primary
  Border error: 1.5px AppColors.danger
  Radius      : AppRadius.input (8dp)
  Padding     : 14dp vertical, 16dp horizontal
  Font value  : AppTextStyles.bodyLarge + AppColors.textPrimary
  Font placeholder: AppTextStyles.bodyLarge + AppColors.textTertiary

LABEL DI ATAS FIELD
  Font     : AppTextStyles.labelMedium
  Color    : AppColors.textSecondary
  Gap ke field: AppSpacing.labelFieldGap (6dp)

PESAN ERROR DI BAWAH FIELD
  Font  : AppTextStyles.bodySmall
  Color : AppColors.danger
  Gap ke field: AppSpacing.xs (4dp)

HELPER TEXT DI BAWAH FIELD
  Font  : AppTextStyles.caption
  Color : AppColors.textTertiary
```

### 6.5 Bottom Navigation Bar

```
BOTTOM NAV — Mandor
  Background   : AppColors.surface
  Border top   : 1px AppColors.border
  Item aktif   : ikon + teks → AppColors.primary
  Item non-aktif: ikon + teks → AppColors.textTertiary
  Font tab label: AppTextStyles.labelSmall
  Icon size    : 22dp
  Height total : 60dp + safe area bottom

BOTTOM NAV — Pemilik
  Sama dengan Mandor, warna aktif tetap AppColors.primary
  (Jangan ganti warna nav per role — cukup header saja yang berbeda)
```

### 6.6 Offline Banner

```
OFFLINE BANNER
  Background : AppColors.warningSurface
  Border     : 1px AppColors.warningBorder
  Border radius: AppRadius.sm (8dp)
  Padding    : 10dp vertical, 16dp horizontal
  Font       : AppTextStyles.bodySmall + AppColors.warning
  Icon       : Icons.wifi_off, size 16dp, color AppColors.warning
  Posisi     : Di bawah AppBar, SEBELUM konten — bukan floating
```

---

## 7. Screen Layout Template

Semua screen wajib ikuti struktur ini:

```dart
Scaffold(
  backgroundColor: AppColors.background,   // SELALU background, bukan white
  appBar: ...,
  body: SafeArea(
    child: Column(
      children: [
        // Banner offline (tampil hanya jika offline)
        if (isOffline) const OfflineBanner(),

        // Konten utama
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenH,  // 16dp — KONSISTEN semua screen
              vertical: AppSpacing.lg,          // 16dp top
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ... konten
                const SizedBox(height: AppSpacing.xl5), // clearance nav bar
              ],
            ),
          ),
        ),
      ],
    ),
  ),
  bottomNavigationBar: ...,
);
```

---

## 8. Aturan Wajib untuk Claude Code

### Dilarang keras:

```dart
// ❌ Warna hardcode
Container(color: Color(0xFF2D5016))
Text('Total', style: TextStyle(color: Colors.grey))

// ✅ Wajib pakai token
Container(color: AppColors.primary)
Text('Total', style: AppTextStyles.labelMedium)

// ❌ Spacing hardcode
Padding(padding: EdgeInsets.all(16))
SizedBox(height: 12)

// ✅ Wajib pakai token
Padding(padding: EdgeInsets.all(AppSpacing.lg))
SizedBox(height: AppSpacing.md)

// ❌ Radius hardcode
BorderRadius.circular(12)

// ✅ Wajib pakai token
BorderRadius.circular(AppRadius.card)

// ❌ Style teks inline
Text('Rp 24.600.000', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold))

// ✅ Wajib pakai token
Text(formatRupiah(24600000), style: AppTextStyles.numberLarge)

// ❌ Lebih dari 1 tombol PRIMARY per screen
ElevatedButton(...) // tombol 1
ElevatedButton(...) // tombol 2 — INI SALAH

// ✅ Satu primary, satu secondary
ElevatedButton(...)    // primary
OutlinedButton(...)    // secondary
```

### Checklist UI sebelum selesai:

- [ ] Semua warna dari `AppColors` — tidak ada hex literal
- [ ] Semua font dari `AppTextStyles` — tidak ada `TextStyle(...)` inline
- [ ] Semua spacing dari `AppSpacing` — tidak ada angka hardcode di padding/margin/gap
- [ ] Semua radius dari `AppRadius` — tidak ada `BorderRadius.circular(angka)` langsung
- [ ] Maksimal 1 tombol PRIMARY per screen
- [ ] Background Scaffold pakai `AppColors.background` (off-white), bukan `Colors.white`
- [ ] Card pakai `AppColors.surface` (putih), bukan `AppColors.background`
- [ ] Angka kg dan Rupiah pakai `AppTextStyles.numberLarge/Medium/Small`
- [ ] Label section kecil pakai `AppTextStyles.overline` (huruf kapital)
- [ ] Offline banner pakai `OfflineBanner` widget dari `core/widgets/` — tidak buat sendiri
- [ ] Touch target tombol minimal 44×44dp
- [ ] Kontras teks ≥ 4.5:1 untuk semua teks di atas background

---

## 9. Contoh Implementasi Lengkap

### Card Ringkasan Panen

```dart
// ✅ Contoh card yang benar — semua token, tidak ada hardcode

Container(
  padding: const EdgeInsets.all(AppSpacing.cardPadding),
  decoration: BoxDecoration(
    color: AppColors.surface,
    border: Border.all(color: AppColors.border),
    borderRadius: BorderRadius.circular(AppRadius.card),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'TOTAL PANEN BULAN INI',
        style: AppTextStyles.overline,
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        '24.6 ton',
        style: AppTextStyles.numberLarge,
      ),
      const SizedBox(height: AppSpacing.xs),
      Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.successSurface,
              borderRadius: BorderRadius.circular(AppRadius.badge),
            ),
            child: Text(
              '+12%',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.success,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            'vs bulan lalu',
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    ],
  ),
)
```