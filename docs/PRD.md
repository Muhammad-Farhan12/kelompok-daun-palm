# Product Requirements Document — PALM
### Aplikasi Manajemen Panen Sawit Berbasis Model Koperasi

| Field | Detail |
|---|---|
| **Versi** | v2.1 |
| **Tanggal** | 5 Juli 2026 |
| **Diturunkan dari** | PALM PRD v1.0 — Tim Daun (Kel. Daun, ISD 2025/2026) |
| **Status** | Draft — untuk review tim |
| **Stack** | Flutter 3.x · Dart 3.x · Node.js/Express (JWT custom) · Supabase (PostgreSQL) |

---

## Daftar Isi

1. [Problem Statement](#1-problem-statement)
2. [Objectives](#2-objectives)
3. [Model Bisnis — Cara Kerja Koperasi](#3-model-bisnis--cara-kerja-koperasi)
4. [Scope](#4-scope)
5. [User Roles & Personas](#5-user-roles--personas)
6. [Functional Requirements](#6-functional-requirements)
7. [User Workflows](#7-user-workflows)
8. [Non-Functional Requirements](#8-non-functional-requirements)
9. [Data Entities & Skema](#9-data-entities--skema)
10. [Design Considerations](#10-design-considerations)
11. [Success Metrics](#11-success-metrics)
12. [Release Schedule](#12-release-schedule)
13. [Revision History](#13-revision-history)

---

## 1. Problem Statement

### 1.1 Background & Context

Perkebunan sawit swadaya di Indonesia — khususnya yang dikelola secara koperasi — menghadapi dua masalah besar yang saling berkaitan: **pencatatan yang tidak terdigitalisasi** dan **ketidaktransparanan data antar pihak**.

Di lapangan, Mandor masih mencatat berat timbangan di kertas, menghitung upah pakai kalkulator, dan membawa buku catatan pulang sebelum Pemilik Kebun tahu hasilnya. Di sisi Pemilik, tidak ada visibilitas real-time: berapa ton yang dipanen hari ini, berapa upah yang harus disiapkan, apakah tren panen lahan A sedang naik atau turun.

Dalam model koperasi, masalah ini lebih kompleks lagi karena satu Pemilik bisa memiliki lebih dari satu lahan (klaster), dan harga beli sawit ditetapkan oleh PT — bukan oleh Pemilik. Pemilik perlu tahu **apakah harga minggu ini menguntungkan dibanding rata-rata 3 bulan**, dan **kapan pohon di lahan tertentu perlu di-replanting** sebelum hasil panen terus menurun.

### 1.2 Problem Statement

> Pemilik Kebun sawit swadaya tidak dapat memantau performa kebun mereka secara real-time dan berbasis data karena seluruh proses pencatatan — dari timbangan di TPS hingga rekapitulasi upah pekerja — masih dilakukan secara manual, mengakibatkan selisih data, keterlambatan pembayaran, dan ketidakmampuan membuat keputusan bisnis yang tepat (seperti kapan replanting atau berapa target panen optimal).

### 1.3 Siapa yang Terdampak

| Pihak | Masalah Nyata |
|---|---|
| **Mandor / Petugas TPS** | Harus menghitung berat bersih manual, menulis di kertas yang bisa basah/hilang, tidak bisa bekerja saat sinyal hilang |
| **Pekerja / Pemanen** | Upah sering terlambat atau salah hitung karena rekap manual rawan kesalahan |
| **Pemilik Kebun** | Tidak punya visibilitas real-time; harus tunggu mandor pulang; tidak tahu tren panen lahan per lahan |
| **PT / Koperasi** | Tidak ada audit trail digital yang bisa diverifikasi; rentan selisih data antara TPS dan pabrik |

---

## 2. Objectives

### 2.1 Business Objectives

| # | Objective | Mengapa Penting | Indikator Sukses |
|---|---|---|---|
| 1 | Memangkas waktu rekap harian dari rata-rata 2 jam menjadi di bawah 5 menit | Pemilik tidak perlu menunggu mandor pulang untuk tahu total panen dan upah | Waktu dari penimbangan terakhir hingga laporan tersedia di dashboard |
| 2 | Menurunkan tingkat kehilangan/selisih data menjadi 0% dalam bulan pertama | Setiap kilogram sawit yang keluar harus tercatat — ini langsung berdampak ke pendapatan koperasi | Nol laporan selisih antara data di app vs data di pabrik |
| 3 | Memberikan Pemilik Kebun kemampuan prediksi — bukan hanya rekap | Keputusan bisnis (replanting, penambahan pekerja, negosiasi harga) butuh data historis dan proyeksi | Pemilik bisa melihat estimasi pendapatan bulan depan dan rekomendasi replanting per lahan |
| 4 | Akurasi kalkulasi upah 100% otomatis | Mencegah konflik dengan pekerja dan mempersingkat waktu pembayaran | Nol komplain salah hitung dari pekerja selama 1 bulan pertama go-live |

### 2.2 User Objectives

| Actor | Yang Perlu Dicapai | Yang Menghalangi Sekarang |
|---|---|---|
| **Mandor** | Catat timbangan cepat, aman, bisa offline | Kertas, kalkulator manual, sinyal tidak stabil |
| **Pemilik Kebun** | Lihat panen per lahan, harga terkini, upah yang harus disiapkan, dan tren jangka panjang | Harus tunggu buku catatan mandor, tidak ada ringkasan otomatis |
| **PT / Admin Koperasi** | Set harga beli per kg yang langsung ter-update ke semua mandor | Harga dikomunikasikan via WhatsApp, mandor bisa salah input |

---

## 3. Model Bisnis — Cara Kerja Koperasi

Ini adalah inti cara berpikir sistem. Berbeda dari aplikasi timbangan biasa, PALM dirancang dengan logika koperasi:

```
PT / Admin Koperasi
      │
      │  set harga beli TBS/kg (berlaku mulai tanggal X)
      │  set tarif borongan/ha untuk pekerja & mandor
      ▼
Sistem (Backend Node.js + Supabase PostgreSQL)
      │
      │  broadcast harga & tarif terbaru ke semua mandor (auto, tidak perlu WA)
      ▼
Mandor TPS
      │
      │  pilih lahan → input berat bruto + tara → sistem hitung berat bersih & nilai jual otomatis
      │  catat pekerja + porsi ancak (ha) masing-masing → upah borongan terhitung otomatis
      ▼
Sesi Panen tersimpan (online → Supabase lewat backend, offline → antrian lokal di HP)
      │
      │  sync ke backend saat online
      ▼
Dashboard Pemilik Kebun
      │
      ├── Total panen bulan ini per lahan (klaster)
      ├── Total upah yang harus dibayar
      ├── Grafik harga PT mingguan/bulanan
      ├── Tren panen per lahan (naik/turun/stabil)
      └── Prediksi AI: tanggal panen berikutnya, estimasi pendapatan,
          rekomendasi replanting
```

### Klaster Lahan (Konsep Kunci)

Setiap Pemilik Kebun memiliki satu atau lebih **lahan** yang masing-masing adalah unit bisnis independen:

- Lahan A — 12 ha, sertifikat HGU, tahun tanam 2007
- Lahan B — 9 ha, sertifikat SHM, tahun tanam 2011
- Lahan C — 7 ha, sertifikat SHM, tahun tanam 2003

Setiap lahan punya:
- Pekerja yang di-assign khusus ke lahan tersebut
- Target panen per bulan
- Timeline pohon (tahun tanam → pertama berbuah → puncak → estimasi replanting)
- Riwayat panen terpisah

Dalam koperasi, lahan = aset anggota. **Harga panen dihitung berdasarkan harga lahan** yang sudah diverifikasi kepemilikannya lewat nomor sertifikat.

---

## 4. Scope

### 4.1 In Scope — MVP

| Fitur | Role yang Menggunakan |
|---|---|
| Login terpisah: Pemilik Kebun, Mandor & Admin/PT | Semua |
| Input timbangan digital (bruto, tara, hitung bersih otomatis) | Mandor |
| Harga/kg hari ini auto-set dari PT (tidak bisa diubah mandor) | Mandor |
| Manajemen pekerja per lahan: tambah nama, input kg per orang, upah otomatis | Mandor |
| Autosave lokal setiap 20 menit (offline-first, antrian lokal di HP) | Mandor |
| Sync otomatis ke Supabase saat online, notifikasi status sync | Mandor |
| Dashboard: total panen bulanan, total upah, ringkasan per lahan | Pemilik |
| Grafik harga sawit PT — toggle mingguan/bulanan | Pemilik |
| Detail per lahan: timeline pohon, progress vs target, riwayat panen | Pemilik |
| Filtering riwayat panen: per lahan, per bulan, per pekerja | Pemilik |
| Prediksi: estimasi tanggal panen berikutnya, rekomendasi replanting | Pemilik |
| AI Chatbot: tanya-jawab berbasis data panen pribadi (Gemini API via backend) | Pemilik |
| Estimasi tren pendapatan 1–3 bulan ke depan (LLM) | Pemilik |
| Set harga TBS/kg & tarif borongan per ha (global/per lahan), input data historis untuk testing | Admin/PT |
| Input data sertifikat lahan (jenis, nomor, nama pemilik, masa berlaku HGU, STDB) + upload dokumen pendukung | Pemilik |
| Verifikasi sertifikat (verified/ditolak/perlu_perbaikan), skor kelayakan, alert otomatis (HGU expired, belum ada STDB, nama tidak cocok) | Admin/PT |
| Ekspor daftar lahan layak kredit bank & program PSR BPDPKS | Admin/PT |
| Riwayat kepemilikan lahan (warisan/jual-beli) dengan validasi dokumen | Pemilik & Admin |

### 4.2 Out of Scope — v1

| Fitur | Alasan Ditunda |
|---|---|
| Integrasi sensor timbangan IoT langsung | Butuh hardware, di luar budget MVP |
| Transfer upah langsung ke rekening pekerja (payment gateway) | Regulasi kompleks |
| GPS tracking lokasi panen | Opsional, belum diminta stakeholder |
| Foto dokumentasi TBS (tandan buah segar) | Nice to have |
| Laporan keuangan akuntansi lengkap | Scope terpisah |
| Multi-PT / multi-koperasi | Skala lebih besar dari MVP |

### 4.3 Asumsi & Batasan

| Tipe | Deskripsi |
|---|---|
| Asumsi | Mandor memiliki smartphone Android standar (RAM minimal 3 GB) di lapangan |
| Asumsi | Pemilik Kebun sudah tahu nomor sertifikat lahan masing-masing |
| Asumsi | PT / Admin Koperasi yang set harga — bukan mandor atau pemilik |
| Batasan | Sinyal di area perkebunan tidak stabil — aplikasi wajib offline-first |
| Batasan | Target go-live: sebelum musim panen puncak berikutnya |
| Batasan | Stack wajib Flutter + Supabase, tidak boleh ganti ke Firebase |

---

## 5. User Roles & Personas

### 5.1 Pemilik Kebun

> **Pak Budi, 52 tahun.** Pemilik 3 lahan sawit total 28 ha di Kalimantan Tengah. Anggota koperasi sejak 2010. Sekarang masih pakai buku tulis dan WhatsApp untuk koordinasi dengan mandor. Melek smartphone, tapi tidak teknis. Yang dia mau: tahu berapa yang masuk hari ini, dan tidak perlu menelepon mandor setiap sore.

### 5.2 Mandor / Petugas TPS

> **Pak Suharto, 38 tahun.** Mandor di 2 lahan milik Pak Budi. Setiap hari menimbang 5–15 truk. Sering kehilangan sinyal dari jam 9 pagi sampai siang. Ingin cara input yang cepat — idealnya tidak lebih dari 1 menit per truk.

### 5.3 PT / Admin Koperasi

> **Bu Sari, staf admin koperasi.** Setiap Senin pagi update harga beli sawit berdasarkan harga CPO terbaru. Sekarang kirim harga via grup WhatsApp — sering ada mandor yang ketinggalan info atau salah baca.

---

## 6. Functional Requirements

### Kaidah Penulisan FR

Setiap FR harus:
- **Tidak ambigu**: dua engineer membacanya → membangun hal yang sama
- **Bisa ditest**: ada kriteria lulus/gagal yang jelas
- **Ada prioritas MoSCoW**: M (Must) · S (Should) · C (Could) · W (Won't)

---

### 6.1 FR — Autentikasi & Akses

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-001 | Semua | Menyediakan layar pilih peran ("Masuk sebagai: Pemilik Kebun / Mandor") sebelum form login, lalu halaman login yang disesuaikan per peran. Sistem menolak login jika role akun yang sebenarnya tidak cocok dengan peran yang dipilih di layar tersebut (mis. akun `owner` mencoba masuk lewat pintu Mandor) | Saat app dibuka, belum login | M |
| FR-002 | Mandor | Mengizinkan Mandor mendaftar akun sendiri (nama lengkap, username, password) lewat `POST /api/auth/register-mandor` — TIDAK dibuatkan otomatis oleh Pemilik. Akun baru belum terhubung ke lahan manapun sampai di-assign | Mandor pertama kali buka app, pilih "Daftar sebagai Mandor" | M |
| FR-003 | Pemilik | Mengizinkan Pemilik mendaftar (nama lengkap, username, password, email) dan login dengan username + password (bcrypt), backend menerbitkan JWT (role: `owner`, `mandor`, atau `admin`). Registrasi hanya membuat akun — lahan didaftarkan terpisah lewat layar "Kelola Lahan" (`POST /api/lahan`) | Pemilik buka app | M |
| FR-004 | Sistem | Menerapkan otorisasi berbasis role di backend Node.js (middleware `auth` + `role`): Pemilik hanya melihat data lahan/sesi miliknya; Mandor hanya bisa input ke lahan yang di-assign kepadanya (`lahan_mandor.status='approved'`). Supabase diakses backend lewat service-role key, bukan RLS langsung dari client | Setiap request ke API backend | M |
| FR-005 | Sistem | Menyimpan JWT token lokal di HP sehingga mandor/pemilik tidak perlu login ulang saat buka app (selama token belum expired, default 7 hari) | Setiap buka app | S |
| FR-006 | Pemilik | Memungkinkan Pemilik menugaskan (assign) akun Mandor yang sudah terdaftar ke salah satu lahannya, dengan memasukkan username Mandor tersebut | Pemilik buka "Kelola Lahan" → pilih lahan → "Assign Mandor" | M |

---

### 6.2 FR — Manajemen Lahan (Klaster)

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-010 | Pemilik | Memungkinkan Pemilik menambah lahan baru dengan field: nama lahan, kode lahan, luas (ha), nomor sertifikat, tahun tanam, dan lokasi | Pemilik buka menu "Tambah Lahan" | M |
| FR-011 | Pemilik | Menampilkan daftar semua lahan milik Pemilik dalam format kartu dengan status (optimal/perlu perhatian/segera replanting) | Dashboard dibuka | M |
| FR-012 | Pemilik | Menampilkan detail per lahan: luas, sertifikat, tahun tanam, timeline pohon (pertama berbuah, puncak produksi, estimasi replanting), jumlah pekerja aktif | Pemilik klik lahan | M |
| FR-013 | Pemilik | Memungkinkan Pemilik assign pekerja ke lahan tertentu | Halaman detail lahan | M |
| FR-014 | Sistem | Menghitung dan menampilkan estimasi tahun replanting berdasarkan rumus: tahun_tanam + 25 (usia optimum pohon sawit) | Otomatis saat lahan dibuat/dibuka | M |
| FR-015 | Sistem | Menandai lahan dengan badge "Perlu Perhatian" jika usia pohon ≥ 22 tahun, dan "Segera Replanting" jika ≥ 25 tahun | Otomatis | S |

---

### 6.3 FR — Manajemen Harga & Upah (PT / Admin)

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-020 | Admin/PT | Memungkinkan Admin set harga beli TBS/kg baru (tabel `harga_tbs`) dengan tanggal berlaku | Admin login dan buka menu harga | M |
| FR-021 | Sistem | Otomatis menggunakan harga TBS/kg aktif terbaru saat mandor input data (mandor tidak bisa ubah harga) | Mandor buka form timbangan | M |
| FR-022 | Admin/PT | Memungkinkan Admin set tarif borongan/ha baru untuk pekerja (`tarif_pekerja_per_ha`) dan mandor (`tarif_mandor_per_ha`) — global atau khusus per lahan (tabel `tarif_borongan`) | Admin buka menu tarif | M |
| FR-023 | Sistem | Menyimpan snapshot harga TBS/kg dan tarif borongan/ha (pekerja & mandor) pada setiap record sesi panen (audit trail — tidak berubah retroaktif) | Saat sesi panen disimpan | M |
| FR-024 | Admin/PT | Memungkinkan Admin input/backfill sesi panen historis dengan `tanggal_panen` dan `mandor_id` bebas dipilih (`POST /api/harvest/admin-input`) — untuk keperluan testing/migrasi data lama | Admin buka menu "Input Data Historis" | C |

> **Catatan**: Tidak ada halaman registrasi Admin — akun `role='admin'` diprovisikan manual
> (insert langsung ke tabel `users` dengan password ter-hash bcrypt), bukan self-service
> seperti Pemilik/Mandor. Ini asumsi sengaja: PT/koperasi adalah satu entitas terpusat,
> bukan banyak orang yang mendaftar sendiri.

---

### 6.4 FR — Input Timbangan & Panen (Mandor)

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-030 | Mandor | Memungkinkan Mandor memilih lahan dari dropdown (hanya lahan yang di-assign ke mandor tersebut) | Mandor buka form input | M |
| FR-031 | Mandor | Memungkinkan Mandor memasukkan berat bruto (truk + muatan) dan berat tara (truk kosong) dalam satuan kg | Mandor di form timbangan | M |
| FR-032 | Sistem | Menghitung berat bersih otomatis: berat_bersih = bruto − tara. Menolak menyimpan jika bruto ≤ tara dengan pesan error yang jelas | Setelah mandor isi kedua field | M |
| FR-033 | Sistem | Menampilkan harga TBS/kg hari ini (dari PT) dan total nilai jual (berat_bersih × harga_per_kg) secara realtime saat angka diketik | Saat mandor mengisi form | M |
| FR-034 | Mandor | Memungkinkan Mandor menambah daftar pekerja yang terlibat di sesi ini beserta porsi ancak (luas, dalam ha) yang dikerjakan masing-masing | Form input pekerja | M |
| FR-035 | Sistem | Menghitung upah per pekerja otomatis (model borongan): upah_pekerja = porsi_ha × tarif_pekerja_per_ha. Menghitung upah mandor otomatis: upah_mandor = total_ha_semua_ancak × tarif_mandor_per_ha | Setelah pekerja ditambahkan | M |
| FR-036 | Mandor | Memungkinkan Mandor menambah biaya transport (opsional, dalam Rupiah) | Form input | S |
| FR-037 | Mandor | Memungkinkan Mandor melihat rekap sesi sebelum dikirim: berat bersih, nilai jual, total luas ancak, daftar upah pekerja, upah mandor, biaya transport | Sebelum tekan "Kirim" | M |
| FR-038 | Mandor | Memungkinkan Mandor mengedit data dalam 15 menit setelah disimpan. Setelah 15 menit, data terkunci (is_locked = TRUE) | 15 menit setelah simpan | M |

---

### 6.5 FR — Offline Mode (Mandor)

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-040 | Sistem | Mendeteksi status koneksi internet secara realtime menggunakan ConnectivityPlus | Terus-menerus di background | M |
| FR-041 | Sistem | Menampilkan banner "Mode Offline" dengan jelas di semua screen Mandor saat koneksi hilang | Koneksi terputus | M |
| FR-042 | Sistem | Menyimpan data sesi panen ke antrian lokal di HP (JSON, via SharedPreferences) saat offline, dengan status "pending_sync" | Data disimpan saat offline | M |
| FR-043 | Sistem | Melakukan autosave ke antrian lokal setiap 20 menit sejak data terakhir dimodifikasi, meskipun mandor belum tekan "Simpan" | Setiap 20 menit ada perubahan data | M |
| FR-044 | Sistem | Menyinkronkan seluruh data pending ke backend (lalu Supabase) secara otomatis dalam waktu maksimal 3 menit setelah koneksi pulih, tanpa kehilangan data | Koneksi pulih terdeteksi | M |
| FR-045 | Sistem | Tidak menghapus data dari antrian lokal sebelum mendapat konfirmasi sukses dari backend (idempoten — aman dipanggil ulang) | Saat proses sync | M |
| FR-046 | Sistem | Menyimpan draf form yang sedang diisi jika HP mati atau app ditutup paksa | Setiap ada perubahan pada form aktif | M |

---

### 6.6 FR — Dashboard Pemilik Kebun

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-050 | Pemilik | Menampilkan ringkasan utama: total panen bulan ini (semua lahan), total upah yang harus dibayar, harga sawit/kg terkini dari PT | Pemilik login | M |
| FR-051 | Pemilik | Menampilkan panen per lahan dalam format kartu dengan progress vs target bulanan (bar progress) | Dashboard | M |
| FR-052 | Pemilik | Menampilkan grafik harga sawit PT per kg — toggle antara mingguan dan bulanan — dengan nilai setiap titik data | Tab Harga | M |
| FR-053 | Pemilik | Menampilkan riwayat sesi panen dengan filter: per lahan, per bulan, per rentang tanggal | Tab Riwayat | M |
| FR-054 | Pemilik | Memungkinkan Pemilik melihat detail sesi panen tertentu: mandor yang input, pekerja dan upah masing-masing, berat bersih, nilai panen, biaya transport | Klik sesi panen | M |
| FR-055 | Pemilik | Menampilkan update dashboard secara realtime (Supabase Realtime) saat mandor mengirim data baru | Background subscription | M |
| FR-056 | Pemilik | Menampilkan notifikasi push saat: (a) harga sawit diupdate PT, (b) data panen baru masuk dari mandor | Trigger dari Supabase | S |

---

### 6.7 FR — Analisis & Prediksi (AI)

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-060 | Pemilik | Menampilkan estimasi tanggal panen berikutnya per lahan berdasarkan interval panen historis (rata-rata selisih antar sesi panen) | Tab detail lahan | M |
| FR-061 | Pemilik | Menampilkan rekomendasi replanting per lahan berdasarkan usia pohon, dengan penjelasan singkat ("Pohon berumur 22 tahun, produksi akan terus menurun. Pertimbangkan replanting 2026.") | Detail lahan | M |
| FR-062 | Pemilik | Menampilkan estimasi tren pendapatan 1–3 bulan ke depan berdasarkan rata-rata panen historis × harga terkini | Tab Prediksi | S |
| FR-063 | Pemilik | Menyediakan AI Chatbot yang bisa menjawab pertanyaan berbasis data panen pribadi. Contoh: "Bulan apa panen saya paling tinggi?", "Lahan mana yang paling menguntungkan tahun ini?", "Kapan saya perlu replanting Lahan C?" | Tab AI / Asisten | S |
| FR-064 | Sistem | Menyertakan context data panen pemilik (ringkasan 3 bulan, info lahan, harga terkini) dalam system prompt setiap panggilan AI Chatbot | Setiap chat | S |
| FR-065 | Pemilik | Menampilkan grafik prediksi tren pendapatan dengan garis historis (solid) dan proyeksi (putus-putus) | Tab Prediksi | C |

---

### 6.8 FR — Sertifikat & Kepemilikan Lahan

> Sertifikat tanah adalah **basis legal koperasi**: syarat pengajuan kredit replanting ke
> bank, syarat akses program subsidi PSR BPDPKS (Rp 60 juta/ha), dan syarat traceability
> ke PT bersertifikat RSPO/ISPO. Ini fitur inti, bukan pelengkap opsional — sebelumnya
> sempat didokumentasikan terpisah sebagai "Add-on Sertifikat Tanah"
> (`docs/add-on-sertifikat.md`, sudah digabung ke sini dan dihapus).

**Input data (Pemilik)**

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-S00 | Pemilik | Menandai lahan sebagai kosong (belum ditanam) saat registrasi — tahun tanam wajib hanya jika status sudah ditanam | Tambah lahan | M |
| FR-S01 | Pemilik | Input data sertifikat: jenis (SHM/HGU/HGB/SKT/Girik/AJB/Belum ada), nomor, nama pemilik di sertifikat (bisa beda dengan user), tanggal terbit | Tambah/edit lahan | M |
| FR-S02 | Pemilik | Input masa berlaku khusus untuk HGU (35 tahun, bisa diperpanjang) | Form sertifikat, jenis HGU | M |
| FR-S03 | Pemilik | Input status STDB (Surat Tanda Daftar Budidaya): punya/tidak, nomor STDB | Form sertifikat | M |
| FR-S04 | Pemilik | Upload scan/foto dokumen: sertifikat utama, STDB, KTP pemilik, peta lahan | Layar Dokumen Sertifikat | M |
| FR-S05 | Pemilik | Input koordinat GPS lahan (manual atau auto-detect) | Form sertifikat | S |
| FR-S06 | Sistem | Menampilkan status verifikasi (pending/verified/ditolak/perlu_perbaikan); mengubah field sertifikat setelah verified akan membatalkan (reset) status verifikasi yang sudah ada | Layar Kelola Lahan | M |
| FR-S07 | Pemilik | Menampilkan catatan admin (alert, perlu perbaikan) langsung di card lahan | Layar Kelola Lahan | S |

**Verifikasi (Admin/PT)**

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-S10 | Admin | Menampilkan daftar semua lahan anggota dengan status verifikasi sertifikat | Menu Verifikasi Sertifikat | M |
| FR-S11 | Sistem | Menghitung skor kelayakan per lahan (kombinasi jenis sertifikat + STDB + kelengkapan dokumen + koordinat GPS) | Otomatis | M |
| FR-S12 | Admin | Memfilter lahan: pending verifikasi, belum ada STDB, HGU akan expired, nama tidak cocok | Menu Verifikasi Sertifikat | M |
| FR-S13 | Admin | Membuka detail lahan → lihat dokumen yang di-upload → set status verified/ditolak/perlu_perbaikan dengan catatan | Detail lahan | M |
| FR-S14 | Admin | Mengirim catatan perbaikan ke Pemilik | Detail lahan | M |
| FR-S15 | Admin | Melihat riwayat kepemilikan lahan (warisan, jual-beli) dengan validasi akta | Detail lahan | S |
| FR-S16 | Admin | Menandai kepemilikan sebagai "divalidasi koperasi" setelah dokumen lengkap | Detail lahan | S |
| FR-S17 | Admin | Mengekspor daftar lahan layak kredit bank (SHM/HGU + STDB + verified + tanpa alert aktif) | Menu Ekspor Program | M |
| FR-S18 | Admin | Mengekspor daftar lahan layak program PSR BPDPKS (kriteria kredit bank + usia pohon >20 tahun + bukan hutan lindung) | Menu Ekspor Program | M |

**Alert otomatis (Sistem, cron harian 00:00 WIB)**

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-S20 | Sistem | Membuat alert `hgu_akan_expired` jika HGU expire dalam <2 tahun | Cron harian | M |
| FR-S21 | Sistem | Membuat alert `sertifikat_expired` jika HGU sudah lewat masa berlaku | Cron harian | M |
| FR-S22 | Sistem | Membuat alert `belum_ada_sertifikat` jika lahan masih SKT/Girik terdaftar >6 bulan | Cron harian | S |
| FR-S23 | Sistem | Membuat alert `belum_ada_stdb` untuk lahan swadaya tanpa STDB | Cron harian | M |
| FR-S24 | Sistem | Membuat alert `nama_tidak_cocok` jika nama pemilik di sertifikat ≠ nama user (indikasi warisan belum diurus) | Cron harian | M |
| FR-S25 | Sistem | Mengirim notifikasi ringkasan ke Admin setiap hari jika ada alert baru | Cron harian | S |
| FR-S26 | Sistem | Menampilkan badge merah di dashboard admin untuk lahan dengan alert kritis | Dashboard admin | M |

**Riwayat kepemilikan**

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-S30 | Pemilik | Input riwayat pengalihan lahan: warisan, jual-beli, hibah, atau balik nama awal | Layar riwayat lahan | S |
| FR-S31 | Pemilik | Upload akta pendukung (akta waris, AJB, notaris) | Layar riwayat lahan | S |
| FR-S32 | Admin | Memvalidasi riwayat pengalihan berdasarkan dokumen yang di-upload | Detail lahan | S |
| FR-S33 | Sistem | Mengunci lahan (tidak bisa diproses untuk kredit/PSR) sampai riwayat kepemilikan divalidasi | Otomatis | S |

---

## 7. User Workflows

### 7.1 Workflow: Mandor — Input Panen Harian

**Goal**: Catat hasil timbangan truk + daftar pekerja → upah terhitung otomatis → data masuk ke dashboard pemilik.

**Happy Path**:

| # | Langkah |
|---|---|
| 1 | Mandor buka app, sudah login (session tersimpan) |
| 2 | Sistem cek koneksi: online → tampil status "Online" di header |
| 3 | Mandor pilih lahan dari dropdown (hanya lahan yang di-assign) |
| 4 | Mandor input berat bruto dan berat tara |
| 5 | Sistem hitung berat bersih dan total nilai panen secara realtime |
| 6 | Mandor tambah pekerja satu per satu: nama → kg panen → upah muncul otomatis |
| 7 | Mandor isi biaya transport (opsional) |
| 8 | Mandor tekan "Rekap" → lihat ringkasan lengkap sebelum kirim |
| 9 | Mandor tekan "Kirim" → data tersimpan di Supabase → notifikasi "Berhasil dikirim" |
| 10 | Dashboard Pemilik update realtime |

**Decision Points**:

| Kondisi | Jika Ya | Jika Tidak |
|---|---|---|
| Bruto > Tara? | Lanjut proses | Sistem blokir simpan, tampil error: "Berat kotor harus lebih besar dari berat kosong" |
| Ada koneksi saat kirim? | Data langsung ke Supabase | Data masuk antrian lokal, banner "Tersimpan offline — akan dikirim saat online" |
| Mandor ingin edit setelah simpan? | Jika < 15 menit, bisa edit | Jika ≥ 15 menit, data terkunci, tampil info "Data sudah dikunci" |

**Edge Cases**:

| Kondisi | Respons Sistem |
|---|---|
| HP mati saat isi form | Draf tersimpan otomatis di antrian lokal, form tidak hilang saat HP nyala lagi |
| Koneksi putus di tengah pengiriman | Data di-rollback ke antrian lokal, retry otomatis saat online |
| Mandor input kg pekerja melebihi berat bersih total | Warning ditampilkan, tapi tidak memblokir (karena bisa ada pembulatan) |
| Autosave 20 menit terlewat (mandor lupa simpan) | Sistem save draf ke antrian lokal secara otomatis, beri notifikasi kecil "Draf tersimpan" |

---

### 7.2 Workflow: Pemilik — Pantau Panen & Analisis

**Goal**: Buka app → langsung tahu berapa yang dipanen hari ini, berapa upah yang harus disiapkan, dan apakah tren panen sedang naik atau turun.

**Happy Path**:

| # | Langkah |
|---|---|
| 1 | Pemilik login dengan email + password |
| 2 | Dashboard tampil: ringkasan panen hari ini, total upah, harga sawit terkini |
| 3 | Pemilik klik salah satu lahan → lihat detail: timeline pohon, progress vs target, riwayat panen |
| 4 | Pemilik buka tab "Harga" → lihat grafik harga PT mingguan, bandingkan dengan rata-rata 3 bulan |
| 5 | Pemilik buka tab "Prediksi" → lihat estimasi panen berikutnya, rekomendasi replanting, proyeksi pendapatan |
| 6 | Pemilik buka tab "Asisten AI" → tanya: "Lahan mana yang paling menguntungkan bulan ini?" |
| 7 | AI jawab berdasarkan data panen aktual pemilik tersebut |

**Edge Cases**:

| Kondisi | Respons Sistem |
|---|---|
| Belum ada data panen hari ini | Tampil empty state: "Belum ada truk yang ditimbang hari ini." |
| AI tidak bisa jawab karena data terlalu sedikit | AI jawab: "Data belum cukup untuk analisis akurat. Minimal dibutuhkan data 3 bulan." |
| Koneksi lambat saat buka dashboard | Tampil skeleton loading, data dimuat progressif per kartu |

---

### 7.3 Workflow: PT/Admin — Update Harga

**Goal**: Admin update harga beli sawit setiap Senin pagi → semua mandor langsung pakai harga baru otomatis.

| # | Langkah |
|---|---|
| 1 | Admin login dengan akun role "admin" |
| 2 | Buka menu "Manajemen Harga" |
| 3 | Input harga baru + tanggal berlaku |
| 4 | Sistem simpan ke tabel `harga_tbs`, set `berlaku_dari` ke tanggal yang ditentukan |
| 5 | Notifikasi push dikirim ke semua Pemilik Kebun: "Harga sawit diupdate: Rp X/kg" |
| 6 | Mandor yang buka form timbangan mulai tanggal tersebut otomatis pakai harga baru |

---

## 8. Non-Functional Requirements

| ID | Kategori | Threshold Terukur | Cara Pengujian |
|---|---|---|---|
| NFR-01 | **Performa Kalkulasi** | Kalkulasi berat bersih + nilai panen + upah pekerja harus muncul dalam < 1 detik setelah mandor tekan "Simpan" | Unit test pada komponen kalkulasi dengan 100 entri di Android kelas menengah (RAM 3 GB) |
| NFR-02 | **Offline Reliability** | App harus mampu menyimpan hingga 200 entri timbangan secara lokal (antrian JSON di HP) dan sync ke backend/Supabase dalam ≤ 3 menit setelah koneksi pulih, tanpa kehilangan data | Integration test: 200 entri offline → pulihkan koneksi → verifikasi checksum di Supabase. Diulang 10× |
| NFR-03 | **Crash Rate** | Crash rate < 0.5% dari total sesi aktif per hari. Auto-save setiap 20 menit sehingga tidak ada data hilang akibat crash | Flutter crash reporting selama beta (30 hari, 50 user). Force-kill test setelah 5 entri |
| NFR-04 | **Keamanan Data** | HTTPS/TLS 1.2+, PIN mandor disimpan bcrypt (cost factor ≥ 10), data terkunci (is_locked=TRUE) tidak bisa diubah dari sisi client | Penetration test dengan OWASP ZAP pada endpoint API; audit kolom PIN di database |
| NFR-05 | **Antarmuka Satu Tangan** | Tombol aksi utama (Simpan, Kirim) memiliki area sentuh minimal 56×56 dp, di zona ibu jari bawah, kontras warna ≥ 4.5:1 (WCAG AA) | Manual test di lapangan dengan smartphone 5–6 inci; audit kontras warna dengan tools aksesibilitas |
| NFR-06 | **Waktu Load Dashboard** | Dashboard Pemilik harus tampil (minimal skeleton + data ringkasan) dalam < 3 detik pada koneksi 4G standar | Lighthouse / profiling Flutter dengan simulasi throttle jaringan |
| NFR-07 | **AI Response Time** | AI Chatbot harus mulai menampilkan respons (streaming) dalam < 3 detik setelah pertanyaan dikirim | Manual test dengan Gemini API, diukur dari tap "Kirim" hingga token pertama tampil |

---

## 9. Data Entities & Skema

> **Catatan implementasi**: Aplikasi tidak memakai Supabase Auth / RLS langsung dari
> client. Semua akses ke Supabase lewat backend Node.js/Express yang memegang
> service-role key; otorisasi role dilakukan di middleware Express (`authMiddleware`,
> `roleMiddleware`) berbasis JWT custom, bukan Postgres RLS.
>
> **Semua id pakai integer (`SERIAL`), BUKAN uuid** — mengikuti konvensi tabel `users`
> yang sudah ada sejak awal proyek. Tabel di bawah ini disalin persis dari implementasi
> aktual di `backend/db/schema.sql` (satu-satunya sumber kebenaran skema).

### 9.1 Entity: users

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| username | text | UNIQUE, NOT NULL |
| full_name | text | NOT NULL — diisi user sendiri saat registrasi (owner atau mandor) |
| password | text | NOT NULL — hash bcrypt |
| role | text | CHECK (role IN ('admin', 'owner', 'mandor')) |
| created_at | timestamptz | DEFAULT now() |

### 9.2 Entity: lahan

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| pemilik_id | integer | FK → users (role owner) |
| nama | text | "Lahan A — Blok Timur" |
| kode | text | "LAHAN-A", unik per pemilik |
| luas_ha | numeric(6,2) | |
| nomor_sertifikat | text | "HGU-2021-0045", UNIQUE |
| tahun_tanam | integer | |
| target_panen_kg_per_bulan | numeric(10,2) | |
| lokasi_desa | text | |
| is_active | boolean | DEFAULT true |
| status_lahan | text | CHECK (status_lahan IN ('kosong', 'ditanam')), DEFAULT 'ditanam' |
| jenis_sertifikat | text | CHECK IN ('SHM','HGU','HGB','SKT','Girik','AJB','Belum ada'), DEFAULT 'Belum ada' |
| nama_pemilik_sertifikat | text | bisa beda dari `users.full_name` (warisan belum balik nama) |
| tanggal_terbit | date | |
| masa_berlaku_sampai | date | khusus HGU (35 tahun) |
| punya_stdb | boolean | DEFAULT false |
| nomor_stdb | text | |
| koordinat_lat / koordinat_lng | numeric(10,7) | GPS untuk cross-check |
| status_verifikasi | text | CHECK IN ('pending','verified','ditolak','perlu_perbaikan'), DEFAULT 'pending' |
| verifikasi_catatan | text | |
| verified_by | integer | FK → users (role admin) |
| verified_at | timestamptz | |
| riwayat_terkunci | boolean | DEFAULT false — TRUE memblokir kredit/PSR sampai riwayat kepemilikan divalidasi (FR-S33) |
| created_at | timestamptz | |

**Business Constraint**: nomor_sertifikat wajib unik di seluruh sistem (satu lahan = satu sertifikat), boleh kosong (`NULL`) sampai Pemilik melengkapinya. `status_lahan='kosong'` mewajibkan `tahun_tanam IS NULL`; `status_lahan='ditanam'` mewajibkan `tahun_tanam` terisi. Mengubah field sertifikat mereset `status_verifikasi` ke `pending` (FR-S06). Lahan tidak otomatis dibuat saat registrasi Pemilik — Pemilik mendaftarkan lahannya sendiri lewat layar "Kelola Lahan" → "+ Tambah Lahan" (`POST /api/lahan`).

### 9.3 Entity: dokumen_sertifikat

Scan/foto sertifikat dan dokumen pendukung, disimpan di Supabase Storage (bucket privat `dokumen-sertifikat`, akses lewat signed URL dari backend — bukan RLS Storage).

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| lahan_id | integer | FK → lahan, ON DELETE CASCADE |
| jenis_dokumen | text | CHECK IN ('sertifikat_utama','stdb','sppl','ajb','akta_waris','ktp_pemilik','peta_lahan','lainnya') |
| nama_file | text | |
| storage_path | text | path di Supabase Storage |
| ukuran_kb | integer | |
| mime_type | text | |
| uploaded_by | integer | FK → users |
| uploaded_at | timestamptz | |
| catatan | text | |

### 9.4 Entity: riwayat_kepemilikan

Melacak pengalihan kepemilikan lahan (warisan, jual-beli) — kasus umum di sawit rakyat yang diwariskan tanpa balik nama sertifikat.

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| lahan_id | integer | FK → lahan |
| pemilik_sebelumnya / pemilik_sekarang | text | nama pemilik lama/baru |
| pemilik_id_baru | integer | FK → users |
| jenis_pengalihan | text | CHECK IN ('warisan','jual_beli','hibah','balik_nama_awal') |
| tanggal_pengalihan | date | |
| nomor_akta | text | nomor AJB atau akta waris |
| notaris | text | |
| catatan | text | |
| divalidasi_koperasi | boolean | DEFAULT false |
| validated_by | integer | FK → users (role admin) |
| validated_at | timestamptz | |
| created_at | timestamptz | |

### 9.5 Entity: alert_sertifikat

Alert otomatis dari cron job harian (lihat FR-S20–S26).

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| lahan_id | integer | FK → lahan |
| jenis_alert | text | CHECK IN ('hgu_akan_expired','sertifikat_expired','belum_ada_sertifikat','belum_ada_stdb','nama_tidak_cocok','sengketa','perlu_verifikasi_ulang') |
| tingkat_urgensi | text | CHECK IN ('rendah','sedang','tinggi','kritis') |
| pesan | text | |
| ditangani | boolean | DEFAULT false |
| created_at | timestamptz | |
| resolved_at | timestamptz | |
| resolved_by | integer | FK → users |

### 9.6 Entity: lahan_mandor

Penugasan Mandor ke Lahan (many-to-many, dengan status persetujuan).

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| lahan_id | integer | FK → lahan |
| mandor_id | integer | FK → users (role mandor) |
| status | text | CHECK (status IN ('pending', 'approved', 'revoked')), DEFAULT 'approved' |
| created_at | timestamptz | |

Saat registrasi, mandor awal otomatis di-assign dengan status `approved`. Mandor hanya bisa akses/input ke lahan dengan baris `status='approved'` di sini.

### 9.7 Entity: harga_tbs

Harga beli TBS (tandan buah segar) dari PT — dasar perhitungan **nilai jual**, terpisah dari upah.

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| harga_per_kg | numeric(10,0) | > 0 |
| berlaku_dari | date | |
| berlaku_sampai | date | NULL = masih berlaku |
| set_oleh | integer | FK → users (role admin) |
| created_at | timestamptz | |

**Query harga aktif**: `WHERE berlaku_dari <= CURRENT_DATE AND (berlaku_sampai IS NULL OR berlaku_sampai >= CURRENT_DATE)`

### 9.8 Entity: tarif_borongan

Tarif upah borongan per hektare — dasar perhitungan **upah**, model koperasi (bukan per kg).

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| lahan_id | integer | FK → lahan, NULL = tarif global (fallback jika lahan tidak punya tarif khusus) |
| tarif_pekerja_per_ha | numeric(10,0) | > 0, dalam Rupiah — upah pemanen per ha ancak |
| tarif_mandor_per_ha | numeric(10,0) | > 0, dalam Rupiah — upah mandor per ha seluruh ancak |
| berlaku_dari | date | |
| set_oleh | integer | FK → users (role admin) |
| created_at | timestamptz | |

**Query tarif aktif**: cek `lahan_id` spesifik dulu (`ORDER BY berlaku_dari DESC LIMIT 1`), fallback ke baris dengan `lahan_id IS NULL` jika tidak ada.

### 9.9 Entity: pekerja

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| lahan_id | integer | FK → lahan (satu pekerja per lahan aktif) |
| mandor_id | integer | FK → users |
| full_name | text | |
| kode_pekerja | text | "P-001" |
| role | text | CHECK (role IN ('pemanen', 'supir')), DEFAULT 'pemanen' |
| is_active | boolean | DEFAULT true |
| created_at | timestamptz | |

### 9.10 Entity: sesi_panen

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| lahan_id | integer | FK → lahan |
| mandor_id | integer | FK → users |
| tanggal_panen | date | |
| berat_bruto_kg | numeric(10,2) | |
| berat_tara_kg | numeric(10,2) | |
| berat_bersih_kg | numeric(10,2) | GENERATED: bruto − tara |
| harga_per_kg | numeric(10,0) | snapshot `harga_tbs` saat panen |
| nilai_jual | numeric(15,0) | GENERATED: bersih × harga_per_kg |
| total_luas_ha | numeric(8,2) | jumlah luas ancak semua pekerja di sesi ini (Σ `ancak_pekerja.porsi_ha`) |
| tarif_mandor_per_ha | numeric(10,0) | snapshot `tarif_borongan.tarif_mandor_per_ha` saat panen |
| upah_mandor | numeric(12,0) | GENERATED: total_luas_ha × tarif_mandor_per_ha |
| biaya_transport | numeric(12,0) | DEFAULT 0 |
| catatan | text | |
| status | text | CHECK IN ('draft', 'terkirim', 'dikonfirmasi'), DEFAULT 'terkirim' |
| is_locked | boolean | DEFAULT false (TRUE setelah 15 menit) |
| locked_at | timestamptz | |
| synced | boolean | DEFAULT true — false berarti baris ini masuk lewat `/api/harvest/sync` dari antrian offline |
| created_at | timestamptz | |

### 9.11 Entity: ancak_pekerja (dulu disebut `upah_panen`)

Satu baris = porsi ancak (dalam ha) yang dikerjakan satu pekerja dalam satu sesi panen.

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| sesi_panen_id | integer | FK → sesi_panen |
| pekerja_id | integer | FK → pekerja |
| porsi_ha | numeric(6,2) | luas ancak yang dikerjakan pekerja ini, > 0 |
| tarif_pekerja_per_ha | numeric(10,0) | snapshot `tarif_borongan.tarif_pekerja_per_ha` saat itu |
| upah_pekerja | numeric(12,0) | GENERATED: porsi_ha × tarif_pekerja_per_ha |
| created_at | timestamptz | |

### 9.12 Diagram Relasi (ERD Ringkas)

```
users ──< lahan ──< lahan_mandor >── users (mandor)
  │           │
  │           ├──< sesi_panen ──< ancak_pekerja >── pekerja
  │           │                                        │
  │           ├──< dokumen_sertifikat                   │
  │           ├──< riwayat_kepemilikan                   │
  │           └──< alert_sertifikat                      │
  └───────────────────────────────────────────────────────┘
                    (pekerja.lahan_id, pekerja.mandor_id)

harga_tbs      ──→ sesi_panen.harga_per_kg (snapshot)
tarif_borongan ──→ sesi_panen.tarif_mandor_per_ha (snapshot)
tarif_borongan ──→ ancak_pekerja.tarif_pekerja_per_ha (snapshot)
```

### 9.13 Daftar Endpoint API

Lihat `docs/architecture.md` bagian "Backend API — Daftar Endpoint" untuk daftar lengkap route, role yang diizinkan, dan payload masing-masing endpoint backend Node.js.

---

## 10. Design Considerations

| ID | Constraint | Threshold & Detail |
|---|---|---|
| DC-01 | **Offline-First** | Seluruh fitur inti mandor (timbang, input pekerja, rekap) harus berfungsi tanpa koneksi. Sync ke Supabase ≤ 3 menit setelah online |
| DC-02 | **Antarmuka Satu Tangan** | Area sentuh minimal 56×56 dp untuk tombol utama. Tombol Simpan/Kirim di zona ibu jari bawah. Kontras ≥ 4.5:1 (WCAG AA) untuk keterbacaan di sinar matahari |
| DC-03 | **Kalkulasi Instan** | Berat bersih dan nilai panen muncul realtime saat mandor mengetik angka, bukan hanya setelah tekan Simpan |
| DC-04 | **Snapshot Harga** | Harga/kg dan tarif upah/kg disimpan sebagai snapshot di setiap record sesi panen — tidak pernah berubah retroaktif meski admin update harga |
| DC-05 | **Lock 15 Menit** | Data timbangan terkunci 15 menit setelah timestamp_catat. Ini audit trail yang tidak bisa dimanipulasi |
| DC-06 | **AI dengan Context Lokal** | Chatbot AI hanya punya akses ke data panen pemilik yang sedang login — tidak ada data silang antar pemilik |

---

## 11. Success Metrics

| Metric | Baseline (sekarang) | Target (3 bulan) | Cara Ukur |
|---|---|---|---|
| Waktu rekap harian | ~2 jam | < 5 menit | Timestamp penimbangan terakhir vs laporan tersedia di dashboard |
| Tingkat selisih/kehilangan data | ~10% pengiriman | 0% | Perbandingan log Supabase vs konfirmasi fisik dari pabrik |
| Akurasi upah | Sering keluhan | 0 komplain per minggu | Laporan keluhan pekerja per akhir minggu |
| Waktu mandor per entri timbangan | ~10 menit (manual) | < 2 menit | Timestamp buka form → tekan Kirim |
| Pemilik kebun tahu hasil panen hari ini | T+beberapa jam (tunggu mandor) | T+< 1 menit | Realtime Supabase subscription |

---

## 12. Release Schedule

| Milestone | Owner | Timeline | Acceptance Criterion |
|---|---|---|---|
| **M1: Auth & Manajemen Lahan** | Backend + Mobile | Week 1–2 | Login pemilik & mandor berjalan (JWT custom). Pemilik bisa tambah lahan dengan sertifikat. Otorisasi role-based aktif (pemilik tidak bisa lihat data pemilik lain) |
| **M2: Input Timbangan + Kalkulasi Offline** | Mobile | Week 3–4 | Mandor bisa input bruto/tara → berat bersih + nilai jual muncul < 1 detik. Data tersimpan di antrian lokal saat offline. Auto-save 20 menit berjalan |
| **M3: Manajemen Pekerja + Upah Otomatis** | Mobile | Week 4–5 | Mandor bisa tambah pekerja, input kg → upah terhitung otomatis. Snapshot harga & upah tersimpan di record sesi |
| **M4: Sync + Dashboard Pemilik** | Full Stack | Week 5–6 | Data offline sync ke Supabase ≤ 3 menit. Dashboard pemilik update realtime. Grafik panen per lahan dan grafik harga PT berfungsi |
| **M5: Prediksi & AI Chatbot** | Full Stack | Week 7–8 | Estimasi replanting dan tanggal panen berikutnya tampil di detail lahan. AI Chatbot bisa jawab pertanyaan berbasis data panen aktual pemilik |

---

## 13. Revision History

| Versi | Tanggal | Author | Perubahan |
|---|---|---|---|
| v0.1 | 4 Mei 2026 | Tim Daun | Initial draft (PALM) |
| v1.0 | 28 Mei 2026 | Tim Daun | Final: Design Considerations, Data Entities, NFR, Release Plan |
| v2.0 | 29 Jun 2026 | — | Major update: model koperasi, klaster lahan, AI chatbot, prediksi replanting, harga PT, offline-first, Flutter + Supabase stack, FR lengkap per role |
| v2.1 | 5 Jul 2026 | — | Selaraskan dengan implementasi aktual & keputusan stack terbaru: upah borongan per ha (bukan per kg) untuk pekerja & mandor, skema `harga_tbs`/`tarif_borongan`/`ancak_pekerja`, auth JWT custom via backend Node.js (bukan Supabase Auth/RLS langsung), offline queue lokal (SharedPreferences, bukan Hive), AI chatbot pindah ke Gemini API |
| v2.2 | 13 Jul 2026 | — | Gabungkan `docs/add-on-sertifikat.md` ke PRD sebagai fitur utama (bukan add-on): scope MVP (4.1), FR-S00–S33 (6.8), entity `lahan` diperluas + entity baru `dokumen_sertifikat`/`riwayat_kepemilikan`/`alert_sertifikat` (9.2–9.5), ERD (9.12). Dokumen add-on terpisah dihapus |