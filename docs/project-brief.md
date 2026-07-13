# project-brief.md — Koperasi Sawit Digital

## Nama & Deskripsi Proyek

**PALM** adalah aplikasi mobile berbasis Flutter yang memdigitalisasi pengelolaan kebun sawit dengan model koperasi. Aplikasi ini menghubungkan tiga pihak utama: PT (penentu harga beli), Pemilik Kebun (anggota koperasi), dan Mandor/TPS (petugas lapangan pencatat panen). Semua data mengalir secara realtime melalui Supabase sehingga setiap kilogram sawit yang dipanen di lapangan langsung tercatat di dashboard pemilik kebun.

Proyek ini lahir dari kebutuhan nyata: pencatatan panen sawit yang selama ini manual (buku tulis, WhatsApp) rentan hilang, tidak teraudit, dan tidak memberikan gambaran bisnis yang jelas kepada pemilik kebun. PALM mengubah proses tersebut menjadi alur digital yang transparan — mulai dari timbang truk di TPS, penghitungan upah pekerja, hingga prediksi kapan pohon perlu di-replanting.

---

## Target Audiens

| Peran | Siapa | Kebutuhan Utama |
|---|---|---|
| **Pemilik Kebun** | Petani/pengusaha sawit anggota koperasi, melek smartphone tapi bukan tech-savvy | Lihat rekap panen, harga terkini, dan berapa uang yang masuk bulan ini |
| **Mandor / TPS** | Petugas lapangan yang input data di kebun, sering di area sinyal lemah | Input cepat, bisa offline, tidak perlu banyak ketik |
| **PT / Admin Koperasi** | Staf koperasi yang set harga dan pantau semua lahan | Layar Admin di app mobile yang sama (bukan panel web terpisah) — akun diprovisikan manual, bukan self-register |

---

## Fitur Utama — MVP

### Role: Pemilik Kebun
- [ ] Login dengan email/username + password (JWT custom, backend Node.js)
- [ ] Dashboard ringkasan: total panen bulan ini, total upah dibayar, harga TBS/kg terbaru
- [ ] Grafik harga sawit per kg — toggle mingguan / bulanan
- [ ] Daftar lahan (klaster): nama lahan, nomor sertifikat, luas (ha), usia pohon
- [ ] Detail per lahan: timeline pohon (tahun tanam → pertama berbuah → puncak → estimasi replanting), progress panen vs target
- [ ] Riwayat panen per lahan dengan filter bulan
- [ ] AI chatbot untuk tanya-jawab seputar data panen sendiri (analisis tren, estimasi pendapatan, rekomendasi replanting)
- [ ] Notifikasi push: harga sawit berubah, data panen baru masuk dari mandor

### Role: Mandor / TPS
- [ ] Login/registrasi mandiri dengan role mandor (nama lengkap + username + password, JWT custom); akun baru diassign ke lahan oleh Pemilik lewat "Kelola Lahan"
- [ ] Pilih lahan sebelum input data
- [ ] Input timbang: berat bruto (truk + muatan) dan berat truk kosong → hitung otomatis berat bersih
- [ ] Harga TBS/kg hari ini otomatis ter-set dari PT (tidak bisa diubah mandor)
- [ ] Kalkulasi nilai jual otomatis (berat bersih × harga TBS/kg)
- [ ] Manajemen pekerja/pemanen: tambah nama, catat porsi ancak (ha) per orang, upah borongan otomatis (Rp/ha, bukan Rp/kg)
- [ ] Autosave lokal setiap 20 menit sejak data terakhir diisi
- [ ] Mode offline: data tersimpan di local storage HP (SharedPreferences), sync otomatis saat kembali online
- [ ] Kirim data ke dashboard pemilik kebun lewat backend Node.js
- [ ] Rekap harian: bruto, bersih, total luas ancak, upah pekerja & mandor, nilai jual, biaya transport

### Role: Admin / PT
- [ ] Login dengan akun yang diprovisikan manual (bukan self-register) — role `admin`
- [ ] Set harga TBS/kg dengan tanggal berlaku
- [ ] Set tarif borongan/ha untuk pekerja & mandor — global atau khusus per lahan
- [ ] Input/backfill data historis sesi panen (pilih lahan, mandor, tanggal bebas) — untuk testing atau migrasi data lama

---

## Contoh Alur Bisnis Utama

```
PT set harga TBS/kg + tarif borongan/ha (pekerja & mandor) hari ini
        ↓
Mandor buka app → pilih Lahan A → input berat bruto + truk kosong
        ↓
App hitung berat bersih & nilai jual otomatis
        ↓
Mandor tambah daftar pekerja + porsi ancak (ha) masing-masing → upah borongan terhitung otomatis
        ↓
Mandor tekan "Kirim" → data masuk backend Node.js → Supabase
        ↓
Dashboard Pemilik Kebun update saat dibuka/refresh
        ↓
AI chatbot (Gemini, via backend) bisa jawab: "Pak, panen bulan ini naik 12% vs bulan lalu"
```

---

## Batasan MVP (Out of Scope untuk sekarang)

- Integrasi pembayaran / transfer upah langsung
- GPS tracking lokasi panen
- Foto dokumentasi tandan buah segar (TBS)
- Multi-koperasi / multi-PT
- Laporan keuangan akuntansi lengkap