# Product Requirements Document — PALM
### Aplikasi Manajemen Panen Sawit Berbasis Model Koperasi

| Field | Detail |
|---|---|
| **Versi** | v2.2 |
| **Tanggal** | 16 Juli 2026 |
| **Diturunkan dari** | PALM PRD v2.1 |
| **Status** | Draft — untuk review tim |
| **Stack** | Flutter 3.x · Dart 3.x · Node.js/Express (JWT custom) · Supabase (PostgreSQL) · Gemini 2.5 Flash |

---

## Perubahan Utama dari v2.1

**v2.2 memperkuat sisi koperasi** dengan menambahkan tiga fitur baru yang membuat aplikasi terasa sebagai "sistem koperasi" bukan sekadar aplikasi pencatatan timbangan:

1. **Dashboard Koperasi (Admin)** — agregasi produksi seluruh anggota, statistik kolektif, top kontributor
2. **Card Status Koperasi (Pemilik)** — posisi kontribusi individu vs rata-rata anggota lain
3. **Simulasi SHU (Sisa Hasil Usaha)** — estimasi bagi hasil berdasarkan kontribusi bulanan

Selain itu, koreksi sisa "kg" ke "ha/ancak" di beberapa bagian yang belum diselaraskan dengan model borongan.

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
13. [Roadmap Fase Berikutnya](#13-roadmap-fase-berikutnya)
14. [Revision History](#14-revision-history)

---

## 1. Problem Statement

### 1.1 Background & Context

Perkebunan sawit swadaya di Indonesia — khususnya yang dikelola secara koperasi — menghadapi dua masalah besar yang saling berkaitan: **pencatatan yang tidak terdigitalisasi** dan **ketidaktransparanan data antar pihak**.

Di lapangan, Mandor masih mencatat berat timbangan di kertas, menghitung upah pakai kalkulator, dan membawa buku catatan pulang sebelum Pemilik Kebun tahu hasilnya. Di sisi Pemilik, tidak ada visibilitas real-time: berapa ton yang dipanen hari ini, berapa upah yang harus disiapkan, apakah tren panen lahan A sedang naik atau turun.

Yang tidak kalah penting: **Koperasi sendiri tidak punya visibilitas atas kontribusi kolektif anggotanya.** Admin koperasi tidak tahu berapa total produksi hari ini dari seluruh anggota, siapa kontributor terbesar, dan berapa estimasi Sisa Hasil Usaha (SHU) yang perlu disiapkan untuk pembagian akhir tahun. Ini melemahkan koperasi saat harus menjalankan fungsi strategisnya: negosiasi harga dengan PT, pelaporan ke pengurus, dan pembagian SHU yang transparan.

### 1.2 Problem Statement

> Anggota koperasi sawit (Pemilik Kebun, Mandor) dan pengurus koperasi (Admin) tidak dapat memantau performa kebun dan produksi kolektif secara real-time karena seluruh proses pencatatan dan agregasi — dari timbangan di TPS hingga rekapitulasi kontribusi anggota — masih dilakukan manual. Akibatnya: selisih data, keterlambatan pembayaran upah, ketidakmampuan membuat keputusan bisnis yang tepat (replanting, negosiasi harga), dan koperasi kesulitan menunjukkan nilai kolektif kepada anggotanya.

### 1.3 Siapa yang Terdampak

| Pihak | Masalah Nyata |
|---|---|
| **Mandor / Petugas TPS** | Harus menghitung luas ancak manual, menulis di kertas yang bisa basah/hilang, tidak bisa bekerja saat sinyal hilang |
| **Pekerja / Pemanen** | Upah sering terlambat atau salah hitung karena rekap manual rawan kesalahan |
| **Pemilik Kebun** | Tidak punya visibilitas real-time; harus tunggu mandor pulang; tidak tahu tren panen lahan per lahan; **tidak tahu bagaimana kontribusinya vs anggota koperasi lain** |
| **PT / Koperasi Admin** | **Tidak ada dashboard agregat produksi seluruh anggota**; **tidak bisa hitung SHU per anggota secara transparan**; tidak ada audit trail digital yang bisa diverifikasi |

---

## 2. Objectives

### 2.1 Business Objectives

| # | Objective | Mengapa Penting | Indikator Sukses |
|---|---|---|---|
| 1 | Memangkas waktu rekap harian dari rata-rata 2 jam menjadi di bawah 5 menit | Pemilik tidak perlu menunggu mandor pulang untuk tahu total panen dan upah | Waktu dari penimbangan terakhir hingga laporan tersedia di dashboard |
| 2 | Menurunkan tingkat kehilangan/selisih data menjadi 0% dalam bulan pertama | Setiap kilogram sawit yang keluar harus tercatat — ini langsung berdampak ke pendapatan koperasi | Nol laporan selisih antara data di app vs data di pabrik |
| 3 | Memberikan Pemilik Kebun kemampuan prediksi — bukan hanya rekap | Keputusan bisnis (replanting, penambahan pekerja, negosiasi harga) butuh data historis dan proyeksi | Pemilik bisa melihat estimasi pendapatan bulan depan dan rekomendasi replanting per lahan |
| 4 | Akurasi kalkulasi upah 100% otomatis | Mencegah konflik dengan pekerja dan mempersingkat waktu pembayaran | Nol komplain salah hitung dari pekerja selama 1 bulan pertama go-live |
| **5** | **Memberikan Admin Koperasi visibilitas real-time atas kontribusi anggota untuk basis SHU dan negosiasi harga** | **Koperasi butuh data agregat untuk menjalankan fungsi strategis: pembagian SHU transparan, negosiasi harga ke PT berbasis volume kolektif** | **Admin bisa lihat total produksi hari ini/bulan ini dari semua anggota dalam <3 detik setelah data mandor masuk** |
| **6** | **Membuat anggota koperasi merasakan nilai keanggotaan lewat perbandingan kontribusi dan simulasi SHU** | **Anggota koperasi yang tidak melihat nilai konkret dari keanggotaan cenderung pasif atau keluar** | **Setiap Pemilik Kebun bisa lihat posisi kontribusinya vs rata-rata anggota + estimasi SHU** |

### 2.2 User Objectives

| Actor | Yang Perlu Dicapai | Yang Menghalangi Sekarang |
|---|---|---|
| **Mandor** | Catat timbangan cepat, aman, bisa offline | Kertas, kalkulator manual, sinyal tidak stabil |
| **Pemilik Kebun** | Lihat panen per lahan, harga terkini, upah yang harus disiapkan, tren jangka panjang, **posisi kontribusi di koperasi** | Harus tunggu buku catatan mandor, tidak ada ringkasan otomatis, **tidak tahu bagaimana perbandingan dengan anggota lain** |
| **PT / Admin Koperasi** | Set harga beli per kg, **pantau agregasi produksi anggota**, **hitung SHU** | Harga dikomunikasikan via WhatsApp, **agregasi kontribusi dihitung manual di akhir bulan** |

---

## 3. Model Bisnis — Cara Kerja Koperasi

Ini adalah inti cara berpikir sistem. PALM dirancang dengan logika koperasi sawit swadaya:

```
PT / Admin Koperasi
      │
      │  set harga beli TBS/kg (berlaku mulai tanggal X)
      │  set tarif borongan/ha untuk pekerja & mandor
      │  verifikasi sertifikat lahan anggota
      ▼
Sistem (Backend Node.js + Supabase PostgreSQL)
      │
      │  broadcast harga & tarif terbaru ke semua mandor (auto, tidak perlu WA)
      ▼
Mandor TPS
      │
      │  pilih lahan → input berat bruto + tara → sistem hitung berat bersih & nilai jual otomatis
      │  verifikasi ancak selesai + porsi ha per pekerja → upah borongan otomatis
      ▼
Sesi Panen tersimpan (online → Supabase lewat backend, offline → antrian lokal di HP)
      │
      │  sync ke backend saat online
      ▼
     ┌──────────────────────────┬──────────────────────────┐
     ▼                          ▼                          ▼
Dashboard Pemilik        Card Status Koperasi       Dashboard Admin Koperasi
  (data lahan sendiri)   (posisi vs anggota lain)    (agregat semua anggota)
     │                          │                          │
     ├── Total panen/lahan      ├── Kontribusi %          ├── Total produksi koperasi
     ├── Grafik harga PT         ├── vs rata-rata          ├── Top 5 kontributor
     ├── Upah pekerja           ├── Simulasi SHU          ├── Estimasi SHU pool
     ├── Prediksi AI            │                          ├── Grafik tren 12 bulan
     └── Rekomendasi replanting │                          └── Kelayakan kredit/PSR
```

### Klaster Lahan (Konsep Kunci)

Setiap Pemilik Kebun memiliki satu atau lebih **lahan** yang masing-masing adalah unit bisnis independen. Dalam koperasi, lahan = aset anggota, dan **kontribusi anggota diukur dari total TBS yang disetor ke koperasi**.

### Sistem Upah Borongan per Hektare (BUKAN per Kilogram)

Upah pekerja dan mandor dihitung dari **porsi hektare ancak yang dikerjakan**, bukan berat TBS yang dipanen. Ini praktik standar koperasi sawit karena:

- Upah pekerja tetap stabil meski pohon sedang trek (buah sedikit)
- Fokus mandor beralih ke kualitas kerja (brondolan, pelepah, buah mentah), bukan kuantitas berat
- Tidak perlu timbang per pekerja di lapangan

**Rumus:**
- `Upah Pekerja = porsi_ha_ancak × tarif_pekerja_per_ha`
- `Upah Mandor = total_ha_semua_ancak × tarif_mandor_per_ha`

### Sisa Hasil Usaha (SHU) — Basis Pemberdayaan Ekonomi

Setiap akhir tahun, koperasi menghitung **Sisa Hasil Usaha (SHU)** dari selisih pendapatan dari PT dikurangi biaya operasional koperasi. SHU dibagi ke anggota **proporsional dengan kontribusi TBS mereka** selama tahun berjalan.

PALM menyediakan **simulasi SHU bulanan** agar anggota bisa melihat estimasi bagi hasil berdasarkan kontribusi mereka — meski nilai final baru ditetapkan di RAT (Rapat Anggota Tahunan).

**Rumus simulasi sederhana:**
```
kontribusi_anggota_% = (total_kg_anggota_bulan_ini / total_kg_koperasi_bulan_ini) × 100
estimasi_shu_anggota = kontribusi_anggota_% × MONTHLY_SHU_POOL
```

Nilai `MONTHLY_SHU_POOL` diset oleh Admin Koperasi berdasarkan estimasi bulanan.

---

## 4. Scope

### 4.1 In Scope — MVP

| Fitur | Role yang Menggunakan |
|---|---|
| Login terpisah: Pemilik Kebun, Mandor & Admin/PT | Semua |
| Input timbangan digital (bruto, tara, hitung bersih otomatis) | Mandor |
| Harga/kg hari ini auto-set dari PT (tidak bisa diubah mandor) | Mandor |
| Manajemen pekerja per sesi: tambah nama, input **porsi ha ancak**, upah borongan otomatis | Mandor |
| Autosave lokal setiap 20 menit (offline-first, antrian lokal di HP) | Mandor |
| Sync otomatis ke Supabase saat online, notifikasi status sync | Mandor |
| Dashboard: total panen bulanan, total upah, ringkasan per lahan | Pemilik |
| Grafik harga sawit PT — toggle mingguan/bulanan | Pemilik |
| Detail per lahan: timeline pohon, progress vs target, riwayat panen | Pemilik |
| Filtering riwayat panen: per lahan, per bulan, per pekerja | Pemilik |
| Prediksi: estimasi tanggal panen berikutnya, rekomendasi replanting | Pemilik |
| AI Chatbot: tanya-jawab berbasis data panen pribadi (Gemini API via backend) | Pemilik |
| Estimasi tren pendapatan 1–3 bulan ke depan (LLM) | Pemilik |
| **Card Status Koperasi: kontribusi individu, perbandingan rata-rata, simulasi SHU bulanan** | **Pemilik** |
| Set harga TBS/kg & tarif borongan per ha (global/per lahan), input data historis untuk testing | Admin/PT |
| Input data sertifikat lahan (jenis, nomor, nama pemilik, masa berlaku HGU, STDB) + upload dokumen pendukung | Pemilik |
| Verifikasi sertifikat (verified/ditolak/perlu_perbaikan), skor kelayakan, alert otomatis | Admin/PT |
| Ekspor daftar lahan layak kredit bank & program PSR BPDPKS | Admin/PT |
| Riwayat kepemilikan lahan (warisan/jual-beli) dengan validasi dokumen | Pemilik & Admin |
| **Dashboard Koperasi: statistik agregat, top 5 anggota, grafik tren, estimasi SHU pool** | **Admin/PT** |
| **Set MONTHLY_SHU_POOL bulanan untuk simulasi SHU anggota** | **Admin/PT** |

### 4.2 Out of Scope — v1

| Fitur | Alasan Ditunda |
|---|---|
| Integrasi sensor timbangan IoT langsung | Butuh hardware, di luar budget MVP |
| Transfer upah langsung ke rekening pekerja (payment gateway) | Regulasi kompleks |
| GPS tracking lokasi panen | Opsional, belum diminta stakeholder |
| Foto dokumentasi TBS (tandan buah segar) | Nice to have |
| Laporan keuangan akuntansi lengkap koperasi | Fase 2 — modul terpisah |
| Multi-PT / multi-koperasi | Skala lebih besar dari MVP |
| Modul pelatihan & sertifikasi anggota | Fase 2 |
| Manajemen inventaris saprotan (pupuk kolektif) | Fase 2 |
| Payment tracking ke anggota (bagi hasil aktual) | Fase 2 |
| Invoice generator PDF ke PT | Fase 2 |

### 4.3 Asumsi & Batasan

| Tipe | Deskripsi |
|---|---|
| Asumsi | Mandor memiliki smartphone Android standar (RAM minimal 3 GB) di lapangan |
| Asumsi | Pemilik Kebun sudah tahu nomor sertifikat lahan masing-masing |
| Asumsi | PT / Admin Koperasi yang set harga — bukan mandor atau pemilik |
| Asumsi | **Simulasi SHU adalah estimasi, bukan janji final. Nilai aktual SHU ditetapkan di RAT (Rapat Anggota Tahunan) dengan mempertimbangkan biaya operasional aktual, simpanan wajib, dan alokasi cadangan** |
| Batasan | Sinyal di area perkebunan tidak stabil — aplikasi wajib offline-first |
| Batasan | Target go-live: sebelum musim panen puncak berikutnya |
| Batasan | Stack wajib Flutter + Supabase, tidak boleh ganti ke Firebase |

---

## 5. User Roles & Personas

### 5.1 Pemilik Kebun

> **Pak Budi, 52 tahun.** Pemilik 3 lahan sawit total 28 ha di Kalimantan Tengah. Anggota koperasi sejak 2010. Sekarang masih pakai buku tulis dan WhatsApp untuk koordinasi dengan mandor. Melek smartphone, tapi tidak teknis. Yang dia mau: tahu berapa yang masuk hari ini, tidak perlu menelepon mandor setiap sore, **dan sesekali lihat berapa kontribusinya ke koperasi + estimasi SHU akhir tahun agar tahu apakah keanggotaan koperasi benar-benar memberi nilai tambah**.

### 5.2 Mandor / Petugas TPS

> **Pak Suharto, 38 tahun.** Mandor di 2 lahan milik Pak Budi. Setiap hari menimbang 5–15 truk. Sering kehilangan sinyal dari jam 9 pagi sampai siang. Ingin cara input yang cepat — idealnya tidak lebih dari 1 menit per truk.

### 5.3 PT / Admin Koperasi

> **Bu Sari, staf admin koperasi.** Setiap Senin pagi update harga beli sawit berdasarkan harga CPO terbaru. Sekarang kirim harga via grup WhatsApp — sering ada mandor yang ketinggalan info. **Setiap akhir bulan harus rekap manual kontribusi tiap anggota dari catatan mandor untuk laporan pengurus koperasi — proses ini memakan 2-3 hari kerja. Bu Sari juga sering kesulitan menjawab pertanyaan anggota tentang "berapa SHU saya bulan ini?" karena tidak ada tools yang menghitung otomatis.**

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
| FR-001 | Semua | Menyediakan layar pilih peran ("Masuk sebagai: Pemilik Kebun / Mandor") sebelum form login. Sistem menolak login jika role akun tidak cocok dengan peran yang dipilih | Saat app dibuka, belum login | M |
| FR-002 | Mandor | Mengizinkan Mandor mendaftar akun sendiri (nama lengkap, username, password) lewat `POST /api/auth/register-mandor` | Mandor pertama kali buka app | M |
| FR-003 | Pemilik | Mengizinkan Pemilik mendaftar dan login dengan username + password (bcrypt), backend menerbitkan JWT | Pemilik buka app | M |
| FR-004 | Sistem | Menerapkan otorisasi berbasis role di backend Node.js. Pemilik hanya melihat data lahan/sesi miliknya; Mandor hanya bisa input ke lahan yang di-assign; Admin bisa lihat data agregat semua anggota | Setiap request ke API backend | M |
| FR-005 | Sistem | Menyimpan JWT token lokal (SharedPreferences) sehingga tidak perlu login ulang saat buka app (default 7 hari) | Setiap buka app | S |
| FR-006 | Pemilik | Memungkinkan Pemilik menugaskan Mandor yang sudah terdaftar ke lahannya via username | Pemilik buka "Kelola Lahan" → "Assign Mandor" | M |

---

### 6.2 FR — Manajemen Lahan

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-010 | Pemilik | Memungkinkan Pemilik menambah lahan baru dengan field: nama, kode, luas (ha), nomor sertifikat, tahun tanam, lokasi | Pemilik buka menu "Tambah Lahan" | M |
| FR-011 | Pemilik | Menampilkan daftar semua lahan milik Pemilik dalam format kartu dengan status (optimal/perlu perhatian/segera replanting) | Dashboard dibuka | M |
| FR-012 | Pemilik | Menampilkan detail per lahan: luas, sertifikat, tahun tanam, timeline pohon, jumlah pekerja aktif | Pemilik klik lahan | M |
| FR-013 | Pemilik | Memungkinkan Pemilik assign pekerja ke lahan tertentu | Halaman detail lahan | M |
| FR-014 | Sistem | Menghitung estimasi tahun replanting: tahun_tanam + 25 | Otomatis saat lahan dibuka | M |
| FR-015 | Sistem | Menandai lahan dengan badge "Perlu Perhatian" jika usia pohon ≥ 22 tahun, "Segera Replanting" jika ≥ 25 tahun | Otomatis | S |

---

### 6.3 FR — Manajemen Harga & Upah (Admin)

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-020 | Admin/PT | Memungkinkan Admin set harga beli TBS/kg baru dengan tanggal berlaku | Admin login dan buka menu harga | M |
| FR-021 | Sistem | Otomatis menggunakan harga TBS/kg aktif terbaru saat mandor input data | Mandor buka form timbangan | M |
| FR-022 | Admin/PT | Memungkinkan Admin set tarif borongan/ha untuk pekerja dan mandor — global atau per lahan | Admin buka menu tarif | M |
| FR-023 | Sistem | Menyimpan snapshot harga TBS/kg dan tarif borongan/ha pada setiap record sesi panen (audit trail) | Saat sesi panen disimpan | M |
| FR-024 | Admin/PT | Memungkinkan Admin input/backfill sesi panen historis untuk keperluan testing | Admin buka menu "Input Data Historis" | C |

---

### 6.4 FR — Input Timbangan & Panen (Mandor)

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-030 | Mandor | Memungkinkan Mandor memilih lahan dari dropdown (hanya lahan yang di-assign) | Mandor buka form input | M |
| FR-031 | Mandor | Memungkinkan Mandor memasukkan berat bruto dan tara dalam kg | Form timbangan | M |
| FR-032 | Sistem | Menghitung berat bersih: bruto − tara. Menolak jika bruto ≤ tara | Setelah mandor isi kedua field | M |
| FR-033 | Sistem | Menampilkan harga TBS/kg dan total nilai jual (bersih × harga) realtime | Saat mandor mengisi form | M |
| FR-034 | Mandor | Memungkinkan Mandor menambah daftar pekerja + **porsi ancak (luas dalam ha)** yang dikerjakan masing-masing | Form input pekerja | M |
| FR-035 | Sistem | Menghitung upah otomatis: `upah_pekerja = porsi_ha × tarif_pekerja_per_ha`; `upah_mandor = total_ha × tarif_mandor_per_ha` | Setelah pekerja ditambahkan | M |
| FR-036 | Mandor | Memungkinkan Mandor menambah biaya transport (opsional) | Form input | S |
| FR-037 | Mandor | Menampilkan rekap sesi sebelum dikirim: berat bersih, nilai jual, total luas ancak, daftar upah pekerja, upah mandor, biaya transport | Sebelum tekan "Kirim" | M |
| FR-038 | Mandor | Memungkinkan edit data dalam 15 menit setelah disimpan. Setelah 15 menit, data terkunci | 15 menit setelah simpan | M |

---

### 6.5 FR — Offline Mode (Mandor)

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-040 | Sistem | Mendeteksi status koneksi realtime | Terus-menerus di background | M |
| FR-041 | Sistem | Menampilkan banner "Mode Offline" saat koneksi hilang | Koneksi terputus | M |
| FR-042 | Sistem | Menyimpan data sesi panen ke antrian lokal (SharedPreferences JSON) saat offline | Data disimpan saat offline | M |
| FR-043 | Sistem | Autosave ke antrian lokal setiap 20 menit sejak modifikasi terakhir | Perubahan aktif di form | M |
| FR-044 | Sistem | Menyinkronkan data pending ke backend ≤3 menit setelah online, tanpa kehilangan data | Koneksi pulih | M |
| FR-045 | Sistem | Tidak menghapus data dari antrian sebelum konfirmasi sukses dari backend (idempoten) | Saat proses sync | M |
| FR-046 | Sistem | Menyimpan draf form aktif jika HP mati / app ditutup paksa | Setiap perubahan | M |

---

### 6.6 FR — Dashboard Pemilik Kebun

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-050 | Pemilik | Menampilkan ringkasan: total panen bulan ini (semua lahan), total upah, harga sawit/kg terkini | Pemilik login | M |
| FR-051 | Pemilik | Menampilkan panen per lahan dalam kartu dengan progress vs target bulanan | Dashboard | M |
| FR-052 | Pemilik | Menampilkan grafik harga sawit PT — toggle mingguan/bulanan | Tab Harga | M |
| FR-053 | Pemilik | Menampilkan riwayat sesi panen dengan filter: per lahan, per bulan, per rentang tanggal | Tab Riwayat | M |
| FR-054 | Pemilik | Menampilkan detail sesi panen: mandor, pekerja + upah, berat bersih, nilai panen, transport | Klik sesi panen | M |
| FR-055 | Pemilik | Update dashboard realtime (Supabase Realtime) saat mandor mengirim data baru | Background subscription | M |
| FR-056 | Pemilik | Notifikasi push saat: harga sawit diupdate, data panen baru masuk | Trigger Supabase | S |

---

### 6.7 FR — Analisis & Prediksi (AI Gemini)

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-060 | Pemilik | Menampilkan estimasi tanggal panen berikutnya per lahan berdasarkan interval historis (rata-rata selisih antar sesi) | Tab detail lahan | M |
| FR-061 | Pemilik | Menampilkan rekomendasi replanting per lahan berdasarkan usia pohon | Detail lahan | M |
| FR-062 | Pemilik | Menampilkan estimasi tren pendapatan 1–3 bulan ke depan | Tab Prediksi | S |
| FR-063 | Pemilik | Menyediakan AI Chatbot (Gemini 2.5 Flash) untuk tanya jawab berbasis data panen pribadi | Tab AI / Asisten | S |
| FR-064 | Sistem | Menyertakan context data panen pemilik + data agronomi + posisi koperasi dalam system prompt AI | Setiap chat | S |
| FR-065 | Pemilik | Menampilkan grafik prediksi tren pendapatan (historis solid, proyeksi putus-putus) | Tab Prediksi | C |

---

### 6.8 FR — Sertifikat & Kepemilikan Lahan

**Input data (Pemilik):**

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-S00 | Pemilik | Menandai lahan sebagai kosong/ditanam saat registrasi | Tambah lahan | M |
| FR-S01 | Pemilik | Input data sertifikat: jenis (SHM/HGU/HGB/SKT/Girik/AJB), nomor, nama pemilik sertifikat, tanggal terbit | Tambah/edit lahan | M |
| FR-S02 | Pemilik | Input masa berlaku HGU (35 tahun) | Form sertifikat jenis HGU | M |
| FR-S03 | Pemilik | Input status STDB: punya/tidak, nomor STDB | Form sertifikat | M |
| FR-S04 | Pemilik | Upload dokumen: sertifikat utama, STDB, KTP pemilik, peta lahan | Layar Dokumen Sertifikat | M |
| FR-S05 | Pemilik | Input koordinat GPS lahan (manual/auto-detect) | Form sertifikat | S |
| FR-S06 | Sistem | Menampilkan status verifikasi; mengubah field sertifikat setelah verified mereset status ke pending | Layar Kelola Lahan | M |
| FR-S07 | Pemilik | Menampilkan catatan admin (alert, perlu perbaikan) di card lahan | Layar Kelola Lahan | S |

**Verifikasi (Admin):**

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-S10 | Admin | Menampilkan daftar semua lahan anggota dengan status verifikasi | Menu Verifikasi Sertifikat | M |
| FR-S11 | Sistem | Menghitung skor kelayakan per lahan (jenis sertifikat + STDB + dokumen + GPS) | Otomatis | M |
| FR-S12 | Admin | Memfilter lahan: pending, belum STDB, HGU akan expired, nama tidak cocok | Menu Verifikasi | M |
| FR-S13 | Admin | Set status verified/ditolak/perlu_perbaikan dengan catatan | Detail lahan | M |
| FR-S14 | Admin | Mengirim catatan perbaikan ke Pemilik | Detail lahan | M |
| FR-S15 | Admin | Melihat riwayat kepemilikan (warisan, jual-beli) dengan validasi akta | Detail lahan | S |
| FR-S16 | Admin | Menandai kepemilikan "divalidasi koperasi" setelah dokumen lengkap | Detail lahan | S |
| FR-S17 | Admin | Ekspor daftar lahan layak kredit bank | Menu Ekspor | M |
| FR-S18 | Admin | Ekspor daftar lahan layak program PSR BPDPKS | Menu Ekspor | M |

**Alert otomatis (Sistem, cron harian):**

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| FR-S20 | Sistem | Alert `hgu_akan_expired` jika HGU expire <2 tahun | Cron harian | M |
| FR-S21 | Sistem | Alert `sertifikat_expired` jika HGU lewat masa berlaku | Cron harian | M |
| FR-S22 | Sistem | Alert `belum_ada_sertifikat` jika SKT/Girik terdaftar >6 bulan | Cron harian | S |
| FR-S23 | Sistem | Alert `belum_ada_stdb` untuk lahan swadaya tanpa STDB | Cron harian | M |
| FR-S24 | Sistem | Alert `nama_tidak_cocok` jika nama pemilik sertifikat ≠ nama user | Cron harian | M |
| FR-S25 | Sistem | Notifikasi ringkasan ke Admin setiap hari jika ada alert baru | Cron harian | S |
| FR-S26 | Sistem | Badge merah di dashboard admin untuk alert kritis | Dashboard admin | M |

---

### 6.9 FR — Dashboard Koperasi (Admin) ⭐ BARU DI v2.2

Fitur agregasi produksi seluruh anggota untuk pengurus koperasi. Menjadikan admin punya **visibilitas kolektif** yang selama ini hilang.

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| **FR-K01** | Admin | Menampilkan 4 kartu statistik utama di tab "Koperasi": (a) Total Anggota Aktif — count Pemilik dengan minimal 1 lahan terverifikasi, (b) Total Lahan Tersertifikat — sum lahan dengan status_verifikasi='verified', (c) Total Panen Bulan Ini (ton) — sum berat_bersih_kg / 1000 dari sesi_panen bulan berjalan, (d) Estimasi Nilai Penjualan Kolektif (Rp) — sum nilai_jual bulan berjalan | Admin buka tab Koperasi | M |
| **FR-K02** | Admin | Menampilkan daftar Top 5 Anggota kontributor bulan ini: nama pemilik, total kg panen, persentase kontribusi terhadap total koperasi | Tab Koperasi | M |
| **FR-K03** | Admin | Menampilkan grafik bar chart tren total produksi koperasi 3-12 bulan terakhir dengan toggle periode | Tab Koperasi | M |
| **FR-K04** | Admin | Menyediakan endpoint `GET /api/admin/koperasi-stats` yang mengagregasi data secara efisien (query joined + aggregate) dengan cache 5 menit untuk performa | Setiap Admin buka Dashboard Koperasi | M |
| **FR-K05** | Admin | Menampilkan alert visual (badge merah) untuk anggota yang produksinya turun >30% dari rata-ratanya sendiri 3 bulan terakhir | Tab Koperasi | S |
| **FR-K06** | Admin | Memungkinkan Admin klik nama anggota di Top 5 untuk lihat detail per lahan anggota tersebut (read-only, tidak bisa edit) | Klik nama anggota | S |
| **FR-K07** | Admin | Set `monthly_shu_pool` — estimasi total SHU yang tersedia dibagikan bulanan (dalam Rupiah) — sebagai basis simulasi SHU anggota | Menu Kelola Koperasi | M |
| **FR-K08** | Admin | Menampilkan estimasi SHU pool distribution: berapa Rp yang akan diterima anggota berdasarkan kontribusi mereka bulan ini | Tab Koperasi | S |
| **FR-K09** | Admin | Ekspor laporan bulanan koperasi (CSV/PDF): total produksi, top kontributor, estimasi SHU per anggota | Tombol Ekspor | S |
| **FR-K10** | Admin | Menampilkan filter periode di Dashboard Koperasi: hari ini, minggu ini, bulan ini, custom range | Tab Koperasi | S |

---

### 6.10 FR — Card Status Koperasi (Pemilik) ⭐ BARU DI v2.2

Card baru di dashboard Pemilik yang menunjukkan **posisi anggota** di dalam koperasi. Membuat pemilik merasakan nilai keanggotaan.

| FR ID | Actor | Sistem harus… | Trigger | MoSCoW |
|---|---|---|---|---|
| **FR-KP01** | Pemilik | Menampilkan card "Status Koperasi" di dashboard yang berisi: (a) kontribusi bulan ini dalam kg dan persentase dari total koperasi, (b) perbandingan dengan rata-rata anggota (+/- persen), (c) posisi rank di koperasi (misal: "#3 dari 87 anggota"), (d) estimasi SHU bulan ini dalam Rupiah | Pemilik buka dashboard | M |
| **FR-KP02** | Pemilik | Menyediakan endpoint `GET /api/pemilik/koperasi-summary` yang menghitung: (kontribusi_saya, rata_rata_member, posisi_rank, estimasi_shu = (kontribusi_saya / total_koperasi) × monthly_shu_pool) | Setiap dashboard dibuka | M |
| **FR-KP03** | Pemilik | Menampilkan tooltip/info button di card SHU dengan penjelasan: "Ini estimasi berdasarkan kontribusi Anda bulan ini. Nilai final SHU ditetapkan di Rapat Anggota Tahunan (RAT)" | Klik tanda tanya | M |
| **FR-KP04** | Pemilik | Menampilkan mini-grafik tren kontribusi 3 bulan terakhir (naik/turun/stabil) di dalam card | Dashboard | S |
| **FR-KP05** | Pemilik | Menampilkan pesan motivasi berbasis data: "Kontribusi Anda naik 15% dari bulan lalu" atau "Anda masuk Top 10 kontributor koperasi bulan ini" | Dashboard | C |
| **FR-KP06** | Sistem | Menjaga privasi: Pemilik tidak bisa lihat detail anggota lain — hanya rata-rata agregat dan posisi ranknya sendiri | Setiap request /koperasi-summary | M |

---

## 7. User Workflows

### 7.1 Workflow: Mandor — Input Panen Harian

**Goal**: Catat hasil timbangan truk + verifikasi ancak → upah borongan otomatis → data masuk ke dashboard pemilik dan agregat koperasi.

**Happy Path**:

| # | Langkah |
|---|---|
| 1 | Mandor buka app, sudah login (session tersimpan) |
| 2 | Sistem cek koneksi: online → tampil status "Online" di header |
| 3 | Mandor pilih lahan dari dropdown (hanya lahan yang di-assign) |
| 4 | Mandor input berat bruto dan berat tara |
| 5 | Sistem hitung berat bersih dan total nilai panen secara realtime |
| 6 | Mandor tambah pekerja satu per satu: nama → **porsi ha ancak** yang dikerjakan → upah borongan muncul otomatis |
| 7 | Mandor isi biaya transport (opsional) |
| 8 | Mandor tekan "Rekap" → lihat ringkasan lengkap sebelum kirim |
| 9 | Mandor tekan "Kirim" → data tersimpan di Supabase → notifikasi "Berhasil dikirim" |
| 10 | Dashboard Pemilik & Dashboard Koperasi update realtime |

**Decision Points**:

| Kondisi | Jika Ya | Jika Tidak |
|---|---|---|
| Bruto > Tara? | Lanjut proses | Sistem blokir simpan, tampil error: "Berat kotor harus lebih besar dari berat kosong" |
| Ada koneksi saat kirim? | Data langsung ke Supabase | Data masuk antrian lokal, banner "Tersimpan offline — akan dikirim saat online" |
| Mandor ingin edit setelah simpan? | Jika < 15 menit, bisa edit | Jika ≥ 15 menit, data terkunci |
| Total porsi ha pekerja > luas lahan? | Warning ditampilkan tapi tidak memblokir | — |

**Edge Cases**:

| Kondisi | Respons Sistem |
|---|---|
| HP mati saat isi form | Draf tersimpan otomatis, form tidak hilang saat HP nyala lagi |
| Koneksi putus di tengah pengiriman | Data rollback ke antrian lokal, retry otomatis saat online |
| **Total porsi ha semua pekerja melebihi luas lahan** | Warning ditampilkan, tapi tidak memblokir (bisa ada pembulatan atau kerja lintas ancak) |
| Autosave 20 menit terlewat | Sistem save draf otomatis, notifikasi "Draf tersimpan" |

---

### 7.2 Workflow: Pemilik — Pantau Panen & Lihat Status Koperasi

**Goal**: Buka app → langsung tahu berapa yang dipanen, berapa upah yang harus disiapkan, tren panen, dan **posisi kontribusi di koperasi**.

**Happy Path**:

| # | Langkah |
|---|---|
| 1 | Pemilik login dengan email + password |
| 2 | Dashboard tampil: ringkasan panen hari ini, total upah, harga sawit terkini |
| 3 | **Card "Status Koperasi" tampil: kontribusi bulan ini + estimasi SHU** |
| 4 | Pemilik klik salah satu lahan → detail: timeline pohon, progress vs target, riwayat panen |
| 5 | Pemilik buka tab "Harga" → grafik harga PT mingguan/bulanan |
| 6 | Pemilik buka tab "Prediksi" → estimasi panen berikutnya, rekomendasi replanting |
| 7 | Pemilik buka tab "Asisten AI" → tanya: "Lahan mana yang paling menguntungkan?" |
| 8 | AI jawab berdasarkan data panen aktual pemilik + posisi koperasinya |

---

### 7.3 Workflow: Admin — Pantau Koperasi Harian ⭐ BARU DI v2.2

**Goal**: Setiap pagi buka dashboard, lihat kondisi kolektif koperasi, identifikasi anggota yang butuh perhatian.

| # | Langkah |
|---|---|
| 1 | Admin login sebagai role "admin" |
| 2 | Buka tab "Koperasi" di dashboard admin |
| 3 | Lihat 4 kartu utama: Total Anggota Aktif, Total Lahan, Total Panen Bulan Ini, Nilai Kolektif |
| 4 | Cek Top 5 Anggota untuk lihat siapa kontributor terbesar bulan ini |
| 5 | Cek grafik tren 3 bulan: apakah produksi koperasi naik/turun/stabil |
| 6 | Lihat alert anggota yang produksinya turun >30% → koperasi bisa follow-up (kirim bantuan pupuk kolektif, cek kondisi lahan) |
| 7 | (Awal bulan) Set `monthly_shu_pool` untuk simulasi SHU anggota bulan ini |
| 8 | Ekspor laporan bulanan untuk rapat pengurus koperasi |

---

### 7.4 Workflow: PT/Admin — Update Harga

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
| NFR-01 | **Performa Kalkulasi** | Kalkulasi berat bersih + nilai panen + upah pekerja muncul <1 detik setelah tekan "Simpan" | Unit test dengan 100 entri di Android RAM 3 GB |
| NFR-02 | **Offline Reliability** | 200 entri offline, sync ≤3 menit setelah online, 0 data hilang | Integration test 10× dengan checksum |
| NFR-03 | **Crash Rate** | < 0.5% dari total sesi aktif per hari. Auto-save 20 menit | Flutter crash reporting beta 30 hari |
| NFR-04 | **Keamanan Data** | HTTPS/TLS 1.2+, password bcrypt cost ≥10, is_locked=TRUE tidak bisa diubah dari client | OWASP ZAP + audit database |
| NFR-05 | **Antarmuka Satu Tangan** | Tombol utama ≥56×56 dp, kontras ≥4.5:1 (WCAG AA) | Manual test lapangan + audit aksesibilitas |
| NFR-06 | **Load Dashboard Pemilik** | Dashboard tampil (skeleton + ringkasan) <3 detik pada 4G | Lighthouse profiling |
| NFR-07 | **AI Response Time** | AI Chatbot mulai stream <3 detik setelah kirim | Manual test Gemini API |
| **NFR-08** | **Load Dashboard Koperasi** | **Dashboard Koperasi Admin (agregasi semua anggota) tampil <3 detik dengan 100 anggota × 3 lahan** | **Load test simulasi 100 anggota, cache aktif** |
| **NFR-09** | **Akurasi Simulasi SHU** | **Kalkulasi kontribusi anggota dan simulasi SHU akurat sampai 2 desimal Rupiah, konsisten antara `/api/admin/koperasi-stats` dan `/api/pemilik/koperasi-summary`** | **Cross-check hasil kedua endpoint dengan dataset uji** |

---

## 9. Data Entities & Skema

> **Catatan implementasi**: Aplikasi tidak memakai Supabase Auth / RLS langsung dari
> client. Semua akses ke Supabase lewat backend Node.js/Express dengan service-role key.
> Semua id pakai integer (`SERIAL`), BUKAN uuid.

### 9.1 Entity: users

| Field | Tipe | Constraint |
|---|---|---|
| id | serial | PK |
| username | text | UNIQUE, NOT NULL |
| full_name | text | NOT NULL |
| password | text | NOT NULL — bcrypt |
| role | text | CHECK IN ('admin', 'owner', 'mandor') |
| created_at | timestamptz | DEFAULT now() |

### 9.2 Entity: lahan

(Lihat PRD v2.1 untuk detail lengkap — tidak berubah di v2.2)

Field utama: `id`, `pemilik_id`, `nama`, `kode`, `luas_ha`, `nomor_sertifikat`, `tahun_tanam`, `target_panen_ha_bulan`, `jenis_sertifikat`, `nama_pemilik_sertifikat`, `masa_berlaku_sampai`, `punya_stdb`, `status_verifikasi`, dll.

### 9.3 Entity: sesi_panen

Basis data untuk agregasi Dashboard Koperasi. Field utama:

| Field | Tipe | Keterangan |
|---|---|---|
| id | serial | PK |
| lahan_id | integer | FK → lahan |
| mandor_id | integer | FK → users |
| tanggal_panen | date | Basis grouping bulanan untuk agregasi koperasi |
| berat_bersih_kg | numeric(10,2) | GENERATED: bruto − tara |
| nilai_jual | numeric(15,0) | GENERATED: bersih × harga |
| total_luas_ha | numeric(8,2) | Σ ancak_pekerja.porsi_ha |
| upah_mandor | numeric(12,0) | GENERATED: total_luas_ha × tarif_mandor_per_ha |

### 9.4 Entity: koperasi_config ⭐ BARU DI v2.2

Konfigurasi koperasi termasuk MONTHLY_SHU_POOL yang di-set Admin.

```sql
CREATE TABLE koperasi_config (
  id                  SERIAL PRIMARY KEY,
  monthly_shu_pool    NUMERIC(15,0) NOT NULL CHECK (monthly_shu_pool >= 0),
  berlaku_bulan       DATE NOT NULL,      -- YYYY-MM-01
  catatan             TEXT,
  set_oleh            INTEGER REFERENCES users(id),
  created_at          TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (berlaku_bulan)
);
```

Contoh: `INSERT (5000000, '2026-07-01', 'Estimasi SHU Juli', admin_id)` = SHU pool Rp 5 juta untuk bulan Juli 2026.

### 9.5 View: v_koperasi_stats ⭐ BARU DI v2.2

View helper untuk agregasi Dashboard Koperasi (agar tidak perlu query kompleks tiap request).

```sql
CREATE OR REPLACE VIEW v_koperasi_stats_bulan_ini AS
SELECT
  DATE_TRUNC('month', CURRENT_DATE) AS periode,
  
  -- Anggota aktif = pemilik yang punya minimal 1 lahan verified
  (SELECT COUNT(DISTINCT l.pemilik_id) 
   FROM lahan l 
   WHERE l.status_verifikasi = 'verified' 
     AND l.is_active = TRUE) AS total_anggota_aktif,
  
  -- Total lahan tersertifikat
  (SELECT COUNT(*) FROM lahan 
   WHERE status_verifikasi = 'verified' 
     AND is_active = TRUE) AS total_lahan_tersertifikat,
  
  -- Total luas ha koperasi
  (SELECT COALESCE(SUM(luas_ha), 0) FROM lahan 
   WHERE status_verifikasi = 'verified' 
     AND is_active = TRUE) AS total_luas_ha,
  
  -- Total panen bulan ini (ton)
  (SELECT COALESCE(SUM(berat_bersih_kg), 0) / 1000 
   FROM sesi_panen 
   WHERE tanggal_panen >= DATE_TRUNC('month', CURRENT_DATE)) AS total_panen_ton,
  
  -- Total nilai penjualan bulan ini
  (SELECT COALESCE(SUM(nilai_jual), 0) 
   FROM sesi_panen 
   WHERE tanggal_panen >= DATE_TRUNC('month', CURRENT_DATE)) AS total_nilai_jual,
  
  -- SHU pool bulan ini
  (SELECT monthly_shu_pool FROM koperasi_config 
   WHERE berlaku_bulan = DATE_TRUNC('month', CURRENT_DATE)::DATE) AS shu_pool_bulan_ini;
```

### 9.6 Endpoint API Baru untuk Koperasi

**Backend endpoints yang harus dibuat:**

```javascript
// GET /api/admin/koperasi-stats
// Auth: role='admin'
// Response:
// {
//   total_anggota_aktif: 87,
//   total_lahan_tersertifikat: 143,
//   total_luas_ha: 3400,
//   total_panen_ton: 450.5,
//   total_nilai_jual: 967500000,
//   shu_pool_bulan_ini: 5000000,
//   top_5_kontributor: [
//     { nama: "Pak Budi", total_kg: 28000, kontribusi_persen: 6.2 },
//     ...
//   ],
//   tren_produksi: [
//     { bulan: "2026-05", total_ton: 385 },
//     { bulan: "2026-06", total_ton: 420 },
//     { bulan: "2026-07", total_ton: 450 }
//   ]
// }

// GET /api/pemilik/koperasi-summary
// Auth: role='owner'
// Response:
// {
//   kontribusi_saya_kg: 28000,
//   total_koperasi_kg: 450500,
//   kontribusi_persen: 6.2,
//   rata_rata_anggota_kg: 5178,
//   selisih_dari_rata_rata_persen: 440,
//   posisi_rank: 3,
//   total_anggota: 87,
//   estimasi_shu_rp: 310000,        // (6.2% × 5.000.000)
//   shu_pool_bulan_ini: 5000000,
//   tren_kontribusi_3bulan: [22000, 24500, 28000]
// }

// PUT /api/admin/koperasi-config
// Body: { monthly_shu_pool: 5000000, berlaku_bulan: '2026-07-01' }
// Auth: role='admin'

// GET /api/admin/anggota-detail/:pemilik_id
// Auth: role='admin'
// Read-only detail per lahan anggota tertentu
```

---

## 10. Design Considerations

| ID | Constraint | Threshold & Detail |
|---|---|---|
| DC-01 | **Offline-First** | Semua fitur inti mandor jalan tanpa koneksi. Sync ≤3 menit setelah online |
| DC-02 | **Antarmuka Satu Tangan** | Area sentuh ≥56×56 dp, kontras ≥4.5:1 (WCAG AA) |
| DC-03 | **Kalkulasi Instan** | Berat bersih dan nilai panen realtime saat ketik |
| DC-04 | **Snapshot Harga** | Harga/kg dan tarif upah/ha snapshot per record — tidak berubah retroaktif |
| DC-05 | **Lock 15 Menit** | Data terkunci 15 menit setelah simpan (audit trail) |
| DC-06 | **AI Context Lokal** | Chatbot hanya akses data pemilik yang login, tidak silang antar anggota |
| **DC-07** | **Privasi Koperasi** | **Pemilik hanya lihat kontribusi rata-rata koperasi, TIDAK bisa lihat detail kontribusi anggota lain. Admin bisa lihat semua tapi tanpa modifikasi data lahan anggota** |
| **DC-08** | **Simulasi SHU Transparan** | **Card SHU wajib menampilkan disclaimer bahwa nilai ini estimasi. Nilai final ditetapkan di RAT** |
| **DC-09** | **Performa Agregasi** | **View `v_koperasi_stats_bulan_ini` di-cache 5 menit. Endpoint `/api/admin/koperasi-stats` return cached value, bukan re-query setiap request** |

---

## 11. Success Metrics

| Metric | Baseline (sekarang) | Target (3 bulan) | Cara Ukur |
|---|---|---|---|
| Waktu rekap harian | ~2 jam | < 5 menit | Timestamp penimbangan terakhir vs laporan tersedia |
| Selisih/kehilangan data | ~10% pengiriman | 0% | Perbandingan log Supabase vs data pabrik |
| Akurasi upah | Sering keluhan | 0 komplain per minggu | Laporan keluhan pekerja |
| Waktu mandor per entri | ~10 menit manual | < 2 menit | Timestamp buka form → tekan Kirim |
| Pemilik tahu hasil panen | T+beberapa jam | T+< 1 menit | Realtime Supabase subscription |
| **Waktu Admin rekap bulanan koperasi** | **~2-3 hari kerja** | **< 30 menit (auto-generate)** | **Timestamp buka Dashboard Koperasi → laporan siap ekspor** |
| **Anggota lihat status koperasi minimal 1×/minggu** | **0% (belum ada fitur)** | **>50% anggota** | **Analytics view Card Status Koperasi** |
| **Akurasi kontribusi anggota vs data pabrik** | **Manual, sering selisih** | **100% match** | **Cross-check Dashboard Koperasi vs data timbang pabrik** |

---

## 12. Release Schedule

| Milestone | Owner | Timeline | Acceptance Criterion |
|---|---|---|---|
| **M1: Auth & Manajemen Lahan** | Backend + Mobile | Week 1–2 | Login pemilik & mandor berjalan. Pemilik bisa tambah lahan dengan sertifikat. RBAC aktif |
| **M2: Input Timbangan + Kalkulasi Offline** | Mobile | Week 3–4 | Mandor input bruto/tara → berat bersih + nilai jual <1 detik. Antrian lokal saat offline. Auto-save 20 menit |
| **M3: Manajemen Pekerja + Upah Borongan Otomatis** | Mobile | Week 4–5 | Mandor tambah pekerja + porsi ha ancak → upah borongan otomatis. Snapshot harga & tarif tersimpan di record sesi |
| **M4: Sync + Dashboard Pemilik** | Full Stack | Week 5–6 | Data offline sync ≤3 menit. Dashboard pemilik realtime. Grafik panen dan harga PT berfungsi |
| **M5: Prediksi & AI Chatbot Gemini** | Full Stack | Week 7–8 | Estimasi replanting dan tanggal panen tampil di detail lahan. AI Chatbot jawab berbasis data panen aktual |
| **M6: Sertifikat Digital & Verifikasi** | Full Stack | Week 8–9 | Pemilik upload dokumen sertifikat. Admin verify/reject. Alert cron harian aktif. Ekspor kredit bank/PSR |
| **M7: Dashboard Koperasi + Card Status ⭐ BARU** | Full Stack | Week 9–10 | Admin buka Dashboard Koperasi <3 detik, 4 kartu stats + Top 5 + grafik tren tampil. Pemilik lihat Card Status Koperasi di dashboard. Simulasi SHU akurat |

---

## 13. Roadmap Fase Berikutnya

Fitur berikut **di luar scope MVP** tapi menjadi prioritas Fase 2 untuk memperkuat koperasi secara utuh:

> **Spesifikasi detail Fase 2.1–2.4** (FR lengkap, entity/skema, user workflow) ada di
> [`docs/PRD-fase2.md`](./PRD-fase2.md) — draft v3.0, ditulis 17 Jul 2026, siap dipakai
> sprint planning setelah pertanyaan terbuka di §5 dokumen tersebut dijawab stakeholder
> koperasi. Fase 2.5 (Integrasi Aktor Lanjutan) belum dicakup, masih ringkasan di bawah.

### Fase 2.1 — Manajemen Kemitraan Formal
- Daftar anggota resmi (aktif/pending/keluar)
- Kontrak keanggotaan digital
- Halaman profil keanggotaan bagi pemilik (nomor anggota, tanggal bergabung, simpanan)
- Manajemen kelas anggota (biasa vs pengurus)

### Fase 2.2 — Distribusi & Penjualan
- Generator invoice PDF otomatis ke PT
- Payment tracking dari PT ke koperasi
- Laporan penjualan bulanan detail
- Rekonsiliasi dengan data pabrik

### Fase 2.3 — Pemberdayaan Ekonomi (SHU Full)
- Modul simpanan anggota (pokok, wajib, sukarela)
- Engine kalkulasi SHU final (berbasis kontribusi + partisipasi + simpanan)
- Payment tracking pembagian SHU ke anggota
- Dashboard keuangan koperasi lengkap
- Laporan SHU per anggota untuk RAT

### Fase 2.4 — Peningkatan Kapasitas
- Modul pelatihan (jadwal, pendaftaran, sertifikat)
- Inventaris saprotan koperasi (pupuk kolektif, obat hama)
- Pencatatan pinjaman modal ke anggota
- Manajemen program subsidi (PSR, KUR, dll)

### Fase 2.5 — Integrasi Aktor Lanjutan
- Laporan kontribusi mandor (bukan hanya pemilik)
- Notifikasi silang antar role (admin ↔ pemilik ↔ mandor)
- Multi-koperasi & multi-PT
- API integrasi ke sistem koperasi nasional

---

## 14. Revision History

| Versi | Tanggal | Author | Perubahan |
|---|---|---|---|
| v0.1 | 4 Mei 2026 | Tim Daun | Initial draft |
| v1.0 | 28 Mei 2026 | Tim Daun | Final: Design Considerations, Data Entities, NFR, Release Plan |
| v2.0 | 29 Jun 2026 | — | Major update: model koperasi, klaster lahan, AI chatbot, prediksi, harga PT, offline-first, Flutter + Supabase |
| v2.1 | 5 Jul 2026 | — | Selaraskan implementasi: upah borongan per ha, JWT custom, SharedPreferences offline, Gemini API, Sertifikat lahan |
| **v2.2** | **16 Jul 2026** | **—** | **Penguatan sisi koperasi: (1) Dashboard Koperasi Admin (FR-K01–K10) — agregasi produksi, top 5 kontributor, grafik tren, MONTHLY_SHU_POOL, (2) Card Status Koperasi Pemilik (FR-KP01–KP06) — posisi kontribusi + simulasi SHU, (3) Tabel `koperasi_config`, view `v_koperasi_stats_bulan_ini`, endpoint `/api/admin/koperasi-stats` dan `/api/pemilik/koperasi-summary`, (4) Koreksi sisa "kg per orang" → "porsi ha ancak" di workflow 7.1 dan edge case, (5) Roadmap Fase 2 detail (manajemen kemitraan, distribusi, SHU full, saprotan)** |