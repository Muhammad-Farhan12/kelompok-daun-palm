# ai-guidelines.md — Aturan Kerja AI untuk PALM

> Baca dokumen ini sebelum menulis satu baris kode pun.
> Jika instruksi di sini bertentangan dengan permintaan user, tanyakan dulu sebelum melanggar aturan.

---

## Konteks Proyek

Kamu sedang membantu membangun **PALM** — aplikasi Flutter untuk manajemen panen sawit berbasis model koperasi. Stack: Flutter 3.x + Dart 3.x, backend Node.js/Express (JWT custom) + Supabase PostgreSQL. Flutter tidak mengakses Supabase langsung — semua data lewat REST API backend. Baca `project-brief.md`, `tech-stack.md`, dan `architecture.md` lebih dulu untuk memahami struktur dan batasan proyek.

---

## Coding Style

### Penamaan

| Konteks | Konvensi | Contoh |
|---|---|---|
| Variabel & parameter | `camelCase` | `beratBersih`, `hargaPerKg` |
| Fungsi / method | `camelCase` | `hitungNilaiPanen()`, `syncOfflineData()` |
| Class & Widget | `PascalCase` | `LahanCard`, `MandorProvider` |
| Konstanta | `kCamelCase` (prefix `k`) | `kUpahDefaultPerKg`, `kAutosaveIntervalMenit` |
| File | `snake_case` | `lahan_card.dart`, `mandor_provider.dart` |
| Folder | `snake_case` | `features/mandor/`, `core/utils/` |
| Tabel Supabase | `snake_case` | `sesi_panen`, `tarif_borongan` |

### Struktur File Dart

Urutan standar dalam setiap file `.dart`:

```dart
// 1. Imports: dart: → package: → relative (dipisah baris kosong)
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../models/lahan_model.dart';

// 2. Constants file-level (jika ada)
// 3. Class utama
// 4. Helper class / extension (jika ada, di bawah class utama)
```

### Widget

- Selalu `const` constructor jika widget tidak butuh rebuild.
- Pisah widget yang panjang jadi method `_buildXxx()` atau widget tersendiri jika lebih dari ~50 baris.
- Tidak ada logika bisnis di dalam `build()`. Kalau butuh kalkulasi, taruh di provider atau utils.

```dart
// ✅ Benar
Text(formatRupiah(provider.totalNilai))

// ❌ Salah — kalkulasi di widget
Text('Rp ${(provider.beratBersih * provider.hargaPerKg).toStringAsFixed(0)}')
```

---

## Aturan Dilarang Keras

### Dilarang: Magic Numbers

```dart
// ❌ Dilarang
if (usiaPohon >= 25) { ... }
Timer(const Duration(minutes: 20), syncData);

// ✅ Wajib pakai konstanta dari app_constants.dart
if (usiaPohon >= kUsiaReplantingTahun) { ... }
Timer(const Duration(minutes: kAutosaveIntervalMenit), syncData);
```

### Dilarang: String Literal di Widget

```dart
// ❌ Dilarang
Text('Total Panen Bulan Ini')
SnackBar(content: Text('Data berhasil disimpan'))

// ✅ Wajib dari app_strings.dart
Text(AppStrings.labelTotalPanen)
SnackBar(content: Text(AppStrings.successDataTersimpan))
```

### Dilarang: Hardcode Warna di Widget

```dart
// ❌ Dilarang
Container(color: Color(0xFF2D5016))

// ✅ Wajib dari app_colors.dart
Container(color: AppColors.hijauSawit)
```

### Dilarang: Logic di Screen

```dart
// ❌ Dilarang — kalkulasi di screen
final bersih = bruto - trukKosong;
final nilai = bersih * harga;

// ✅ Taruh di Provider atau utils
final bersih = WeightCalculator.hitungBersih(bruto, trukKosong);
```

### Dilarang: Hapus Komentar Existing

Jangan hapus komentar `// TODO:`, `// FIXME:`, atau komentar penjelasan yang sudah ada **tanpa izin eksplisit dari developer yang request**. Komentar = dokumentasi hidup.

### Dilarang: Null Bang Operator Sembarangan

```dart
// ❌ Bisa crash di production
final nama = user!.name!;

// ✅ Handle null dengan benar
final nama = user?.name ?? 'Pengguna';
```

### Dilarang: Tambah Dependency Baru Tanpa Update tech-stack.md

Kalau butuh package baru, **sebutkan dulu** kepada developer dan jelaskan alasannya sebelum menambahkan ke `pubspec.yaml`.

---

## Format Respons AI

### Sebelum Menulis Kode Kompleks — Tulis Pseudo-code Dulu

Untuk fungsi yang melibatkan lebih dari 2 langkah logika atau menyentuh lebih dari 1 layer (misal: provider + service + Supabase), **tulis pseudo-code singkat dalam komentar** sebelum implementasi:

```dart
// PSEUDO-CODE:
// 1. Ambil harga TBS/kg aktif hari ini dari harga_tbs
// 2. Ambil tarif borongan/ha aktif dari tarif_borongan
// 3. Hitung berat bersih = bruto - truk kosong
// 4. Hitung nilai jual = berat bersih × harga
// 5. Hitung upah per pekerja = porsi_ha × tarif_pekerja_per_ha
// 6. Simpan ke sesi_panen + ancak_pekerja dalam satu transaksi
Future<void> kirimDataPanen(...) async {
  // implementasi...
}
```

### Struktur Respons untuk Fitur Baru

Saat diminta membuat fitur baru, selalu jawab dalam urutan ini:

1. **Analisis singkat** — fitur ini menyentuh layer apa saja? (model, provider, service, screen)
2. **File yang perlu dibuat / dimodifikasi** — sebutkan path lengkapnya
3. **Kode** — berurutan dari model → provider/service → screen
4. **Catatan penting** — edge case, hal yang perlu ditest, atau keputusan yang perlu dikonfirmasi

### Ukuran Respons

- Untuk perubahan kecil (fix bug, update style): langsung ke kode.
- Untuk fitur baru: ikuti struktur di atas.
- Jangan tulis ulang seluruh file jika hanya mengubah sebagian — gunakan komentar `// ... kode lain tetap sama ...` untuk bagian yang tidak berubah.

---

## Error Handling & Logging

### Standar Try-Catch di Provider

```dart
Future<void> loadData() async {
  _isLoading = true;
  _errorMessage = null;
  notifyListeners();

  try {
    final result = await _service.fetchData();
    _data = result;
  } on PostgrestException catch (e) {
    // Error dari Supabase
    _errorMessage = 'Gagal memuat data: ${e.message}';
    debugPrint('[MandorProvider] PostgrestException: ${e.message}');
  } on SocketException {
    // Tidak ada koneksi
    _errorMessage = AppStrings.errorTidakAdaKoneksi;
    debugPrint('[MandorProvider] SocketException: tidak ada koneksi');
  } catch (e, stackTrace) {
    // Error tidak terduga
    _errorMessage = AppStrings.errorUmum;
    debugPrint('[MandorProvider] Unexpected error: $e\n$stackTrace');
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}
```

### Aturan Logging

- Gunakan `debugPrint()` — bukan `print()`. `debugPrint` otomatis no-op di release build.
- Format prefix: `[NamaClass] pesan error`.
- Jangan log data sensitif (token, data pribadi pengguna).
- Semua error yang muncul ke user harus via `_errorMessage` di provider → ditampilkan oleh `ErrorBanner` widget, bukan `print` atau `AlertDialog` ad-hoc.

### State Error di UI

```dart
// Di screen — konsisten menggunakan ErrorBanner dari core/widgets/
if (provider.errorMessage != null)
  ErrorBanner(message: provider.errorMessage!)
```

---

## Aturan Khusus Offline Mode

- Data offline **selalu** disimpan ke antrian lokal (SharedPreferences, key `'offline_queue'`) sebelum coba upload ke backend.
- Jangan pernah hapus dari antrian lokal sebelum mendapat konfirmasi sukses dari backend.
- `SyncService.sync()` harus idempoten — aman dipanggil berkali-kali tanpa duplikasi data.
- Tampilkan `OfflineBanner` dari `core/widgets/` setiap kali `ConnectivityPlus` mendeteksi offline.

---

## Checklist Sebelum PR / Commit

AI harus memastikan semua poin ini terpenuhi sebelum menyatakan kode siap:

- [ ] Tidak ada magic number — semua pakai konstanta dari `app_constants.dart`
- [ ] Tidak ada string literal di widget — semua dari `app_strings.dart`
- [ ] Tidak ada warna hardcode — semua dari `app_colors.dart`
- [ ] Null safety ditangani dengan benar, tidak ada `!` kecuali benar-benar dijamin tidak null
- [ ] Error handling ada di semua fungsi async yang menyentuh Supabase atau HTTP
- [ ] File diletakkan di folder yang sesuai dengan `architecture.md`
- [ ] Tidak ada dependency baru yang belum ada di `tech-stack.md`
- [ ] Komentar existing tidak dihapus




