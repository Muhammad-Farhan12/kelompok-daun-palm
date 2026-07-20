// Kumpulan string UI aplikasi (fitur baru — screen lama di luar scope).
class AppStrings {
  // ── Umum ─────────────────────────────────────────────────────────
  static const labelPilihLahan = 'Pilih Lahan';
  static const labelTanggal = 'Tanggal';
  static const labelCatatan = 'Catatan';
  static const btnSimpan = 'Simpan';
  static const btnBatal = 'Batal';
  static const btnCobaLagi = 'Coba Lagi';
  static const errorUmum = 'Terjadi kesalahan, coba lagi';
  static const errorTidakAdaKoneksi = 'Tidak ada koneksi internet';
  static const errorBelumPilihLahan = 'Pilih lahan terlebih dahulu';
  static const successDataTersimpan = 'Data berhasil disimpan';
  static const belumAdaLahan = 'Belum ada lahan — tambah lahan dulu di menu Kelola Lahan';

  // ── Add-on Sertifikat Tanah — Form Lahan ──────────────────────────
  static const judulTambahLahan = 'Tambah Lahan';
  static const judulEditLahan = 'Edit Lahan';
  static const btnTambahLahan = '+ Tambah Lahan';
  static const labelNamaLahan = 'Nama Lahan';
  static const labelKodeLahan = 'Kode Lahan';
  static const labelLuasHa = 'Luas (ha)';
  static const labelLokasiDesa = 'Lokasi / Desa';
  static const labelTargetPanen = 'Target Panen (kg/bulan)';
  static const headingStatusLahan = 'Status Lahan';
  static const statusLahanDitanam = 'Sudah Ditanam';
  static const statusLahanKosong = 'Masih Kosong (Belum Ditanam)';
  static const labelTahunTanam = 'Tahun Tanam';
  static const errorTahunTanamWajib = 'Tahun tanam wajib diisi untuk lahan yang sudah ditanam';
  static const errorTahunTanamLahanKosong = 'Lahan kosong tidak boleh punya tahun tanam';

  static const headingSertifikat = 'Data Sertifikat';
  static const labelJenisSertifikat = 'Jenis Sertifikat';
  static const labelNomorSertifikat = 'Nomor Sertifikat';
  static const labelNamaPemilikSertifikat = 'Nama Pemilik di Sertifikat';
  static const hintNamaPemilikSertifikat = 'Isi kalau beda dengan nama akun (mis. warisan)';
  static const labelTanggalTerbit = 'Tanggal Terbit';
  static const labelMasaBerlakuSampai = 'Masa Berlaku Sampai (khusus HGU)';
  static const labelPunyaStdb = 'Punya STDB?';
  static const labelNomorStdb = 'Nomor STDB';
  static const headingKoordinatGps = 'Koordinat GPS (opsional)';
  static const labelKoordinatLat = 'Latitude';
  static const labelKoordinatLng = 'Longitude';
  static const btnAmbilLokasi = 'Ambil Lokasi Saat Ini';
  static const errorAmbilLokasi = 'Gagal ambil lokasi GPS';
  static const btnSimpanPerubahan = 'Simpan Perubahan';

  static const badgeStatusPending = 'Menunggu Verifikasi';
  static const badgeStatusVerified = 'Terverifikasi';
  static const badgeStatusPerluPerbaikan = 'Perlu Perbaikan';
  static const badgeStatusDitolak = 'Ditolak';
  static const labelCatatanAdmin = 'Catatan Admin';

  // ── Add-on Sertifikat Tanah — Dokumen & Riwayat ───────────────────
  static const judulDokumenRiwayat = 'Dokumen & Riwayat Kepemilikan';
  static const headingDokumenSertifikat = 'Dokumen Sertifikat';
  static const btnUploadDokumen = '+ Upload Dokumen';
  static const belumAdaDokumen = 'Belum ada dokumen diupload';
  static const labelJenisDokumen = 'Jenis Dokumen';
  static const btnPilihFoto = 'Ambil/Pilih Foto';
  static const btnPilihPdf = 'Pilih File PDF';
  static const errorPilihFileDulu = 'Pilih file terlebih dahulu';
  static const successDokumenTerupload = 'Dokumen berhasil diupload';
  static const konfirmasiHapusDokumen = 'Hapus dokumen ini?';

  static const headingRiwayatKepemilikan = 'Riwayat Kepemilikan';
  static const btnTambahRiwayat = '+ Catat Riwayat Pengalihan';
  static const belumAdaRiwayat = 'Belum ada riwayat pengalihan';
  static const formJudulRiwayat = 'Catat Riwayat Pengalihan';
  static const labelPemilikSebelumnya = 'Nama Pemilik Sebelumnya';
  static const labelPemilikSekarang = 'Nama Pemilik Sekarang';
  static const labelJenisPengalihan = 'Jenis Pengalihan';
  static const labelTanggalPengalihan = 'Tanggal Pengalihan';
  static const labelNomorAkta = 'Nomor Akta';
  static const labelNotaris = 'Notaris';
  static const bannerRiwayatTerkunci =
      'Lahan ini terkunci untuk kredit/PSR sampai riwayat kepemilikan divalidasi koperasi';

  // ── Add-on Sertifikat Tanah — Admin ───────────────────────────────
  static const judulVerifikasiSertifikat = 'Verifikasi Sertifikat';
  static const judulAlertSertifikat = 'Alert Sertifikat';
  static const judulDetailVerifikasi = 'Detail Verifikasi Lahan';
  static const labelSkorKelayakan = 'Skor Kelayakan';
  static const labelJumlahAlertAktif = 'Alert Aktif';
  static const filterSemua = 'Semua';
  static const btnVerifikasi = 'Verifikasi';
  static const btnTolak = 'Tolak';
  static const btnPerluPerbaikan = 'Perlu Perbaikan';
  static const hintCatatanVerifikasi = 'Catatan untuk pemilik (opsional untuk verified)';
  static const belumAdaAlert = 'Tidak ada alert aktif — semua aman';
  static const btnTandaiSelesai = 'Tandai Selesai';
  static const judulEksporProgram = 'Ekspor Program';
  static const btnEksporKreditBank = 'Lahan Layak Kredit Bank';
  static const btnEksporPsr = 'Lahan Layak PSR BPDPKS';
  static const btnSalinKeClipboard = 'Salin ke Clipboard';
  static const successDisalinKeClipboard = 'CSV disalin ke clipboard';

  // ── Dashboard Koperasi (Admin) — PRD v2.2 FR-K01–K10 ──────────────
  static const judulDashboardKoperasi = 'Dashboard Koperasi';
  static const btnDashboardKoperasi = 'Dashboard Koperasi';
  static const labelTotalAnggotaAktif = 'Total Anggota Aktif';
  static const labelTotalLahanTersertifikat = 'Total Lahan Tersertifikat';
  static const labelTotalPanenBulanIni = 'Total Panen Bulan Ini';
  static const labelNilaiKolektif = 'Nilai Penjualan Kolektif';
  static const headingTopKontributor = 'Top 5 Kontributor';
  static const headingTrenProduksi = 'Tren Produksi Koperasi';
  static const headingAnggotaPerluPerhatian = 'Anggota Perlu Perhatian';
  static const belumAdaAnggotaTurun = 'Tidak ada anggota dengan penurunan produksi signifikan';
  static const belumAdaKontributor = 'Belum ada data produksi untuk periode ini';
  static const btnSetShuPool = 'Set SHU Pool Bulan Ini';
  static const judulSetShuPool = 'Set SHU Pool Bulanan';
  static const labelShuPool = 'SHU Pool (Rp)';
  static const successShuPoolTersimpan = 'SHU Pool berhasil diset';
  static const btnEksporLaporanKoperasi = 'Ekspor Laporan Koperasi (CSV)';
  static const filterHariIni = 'Hari Ini';
  static const filterMingguIni = 'Minggu Ini';
  static const filterBulanIni = 'Bulan Ini';
  static const judulDetailAnggota = 'Detail Anggota';
  static const headingLahanAnggota = 'Lahan';
  static const labelTotalProduksiBulanIni = 'Total Produksi Bulan Ini';
  static const errorMuatKoperasi = 'Gagal memuat data koperasi';

  // ── Card Status Koperasi (Pemilik) — PRD v2.2 FR-KP01–KP06 ────────
  static const judulStatusKoperasi = 'Status Koperasi';
  static const labelKontribusiBulanIni = 'Kontribusi Bulan Ini';
  static const labelPeringkatKoperasi = 'Peringkat di Koperasi';
  static const labelEstimasiShuBulanIni = 'Estimasi SHU Bulan Ini';
  static const labelVsRataRataAnggota = 'vs rata-rata anggota lain';
  static const headingTrenKontribusi3Bulan = 'Tren Kontribusi 3 Bulan';
  static const tooltipEstimasiShu =
      'Ini estimasi berdasarkan kontribusi Anda bulan ini. Nilai final SHU ditetapkan di Rapat Anggota Tahunan (RAT).';

  static String posisiRankLabel(int rank, int totalAnggota) => '#$rank dari $totalAnggota anggota';

  static String pesanTrenKontribusi(double persenPerubahan) {
    if (persenPerubahan > 0) {
      return 'Kontribusi Anda naik ${persenPerubahan.toStringAsFixed(0)}% dari bulan lalu';
    }
    if (persenPerubahan < 0) {
      return 'Kontribusi Anda turun ${persenPerubahan.abs().toStringAsFixed(0)}% dari bulan lalu';
    }
    return 'Kontribusi Anda stabil dari bulan lalu';
  }

  static String pesanTopKontributor(int rank) => 'Anda masuk Top $rank kontributor koperasi bulan ini';

  // ── Grafik Dashboard Pemilik ───────────────────────────────────────
  static const tabGrafikHarga = 'Harga';
  static const tabGrafikHasilPanen = 'Hasil Panen';
  static const belumAdaDataHarga = 'Belum ada data harga';
  static const belumAdaDataPanen = 'Belum ada data panen';

  // ── Harga Dasar Koperasi (rename dari "Harga TBS/kg") — docs/PRD-fase2.md §2, FR-D12 ──
  static const labelHargaDasarKoperasi = 'Harga Dasar Koperasi';
  static const tooltipHargaDasarKoperasi =
      'Ini harga dasar/lantai. Selisih dari harga jual final ke pabrik masuk ke Pool SHU tahunan Anda.';

  // ── Modul Kemitraan Formal (Fase 2.1) — Admin ─────────────────────
  static const judulKelolaKemitraan = 'Kelola Kemitraan';
  static const btnKelolaKemitraan = 'Kelola Kemitraan';
  static const judulDetailKemitraan = 'Detail Calon/Anggota';
  static const filterStatusSemua = 'Semua';
  static const belumAdaAnggota = 'Belum ada data pada status ini';
  static const hintCariNamaAnggota = 'Cari nama anggota...';
  static const btnSetujuiPendaftaran = 'Setujui Pendaftaran';
  static const successPendaftaranDisetujui = 'Pendaftaran disetujui, kontrak dibuat';
  static const btnUbahStatus = 'Ubah Status Keanggotaan';
  static const judulUbahStatus = 'Ubah Status Keanggotaan';
  static const labelStatusKeanggotaan = 'Status';
  static const labelKelasAnggota = 'Kelas Anggota';
  static const labelAlasan = 'Alasan (wajib untuk nonaktif/keluar)';
  static const errorAlasanWajib = 'Alasan wajib diisi untuk status nonaktif/keluar';
  static const successStatusDiubah = 'Status keanggotaan berhasil diubah';
  static const headingRiwayatKontrak = 'Riwayat Kontrak';
  static const belumAdaKontrak = 'Belum ada kontrak dibuat';
  static const headingLahanMilik = 'Lahan';
  static const errorMuatKemitraan = 'Gagal memuat data kemitraan';

  // ── Modul Kemitraan Formal (Fase 2.1) — Pemilik ───────────────────
  static const judulProfilKeanggotaan = 'Profil Keanggotaan';
  static const labelNomorAnggota = 'Nomor Anggota';
  static const labelTanggalBergabung = 'Tanggal Bergabung';
  static const bannerKontrakMenunggu =
      'Kontrak keanggotaan Anda menunggu persetujuan';
  static const judulKontrakKeanggotaan = 'Kontrak Keanggotaan';
  static const btnSayaSetuju = 'Saya Setuju';
  static const btnTolakKontrak = 'Tolak';
  static const konfirmasiTolakKontrak = 'Yakin menolak kontrak ini? Anda bisa hubungi koperasi untuk revisi.';
  static const successKontrakDisetujui = 'Kontrak disetujui — Anda resmi jadi anggota aktif';
  static const successKontrakDitolak = 'Kontrak ditolak';
  static const belumAdaDataKeanggotaan = 'Data keanggotaan belum tersedia';

  static String statusKeanggotaanLabel(String status) {
    switch (status) {
      case 'pending': return 'Menunggu Persetujuan';
      case 'aktif': return 'Aktif';
      case 'nonaktif': return 'Nonaktif';
      case 'keluar': return 'Keluar';
      default: return status;
    }
  }

  static String kelasAnggotaLabel(String kelas) {
    switch (kelas) {
      case 'biasa': return 'Biasa';
      case 'pengurus': return 'Pengurus';
      case 'kehormatan': return 'Kehormatan';
      default: return kelas;
    }
  }

  static String statusKontrakLabel(String status) {
    switch (status) {
      case 'menunggu_ttd': return 'Menunggu Persetujuan';
      case 'disetujui': return 'Disetujui';
      case 'ditolak': return 'Ditolak';
      case 'berakhir': return 'Berakhir';
      default: return status;
    }
  }

  // ── Distribusi & Penjualan ke PT (Fase 2.2) ────────────────────────
  static const judulDistribusiPt = 'Distribusi ke PT';
  static const btnDistribusiPt = 'Distribusi ke PT';
  static const btnBuatInvoice = '+ Buat Invoice';
  static const judulBuatInvoice = 'Buat Invoice';
  static const labelPeriodeMulai = 'Periode Mulai';
  static const labelPeriodeSelesai = 'Periode Selesai';
  static const btnMuatSesi = 'Muat Sesi Belum Ditagih';
  static const labelTotalBeratSiapTagih = 'Total Berat Siap Ditagih';
  static const labelHargaPerKgFinal = 'Harga per kg (Final Negosiasi PT)';
  static const belumAdaSesiSiapTagih = 'Tidak ada sesi panen siap ditagih pada periode ini';
  static const successInvoiceDibuat = 'Invoice berhasil dibuat';
  static const judulDetailInvoice = 'Detail Invoice';
  static const labelNomorInvoice = 'Nomor Invoice';
  static const labelTotalTagihan = 'Total Tagihan';
  static const labelTotalDibayar = 'Total Dibayar';
  static const btnGeneratePdf = 'Generate PDF';
  static const successPdfDibuat = 'PDF invoice berhasil dibuat';
  static const btnLihatPdf = 'Lihat Tautan PDF';
  static const btnTandaiTerkirim = 'Tandai Terkirim';
  static const successInvoiceTerkirim = 'Invoice ditandai terkirim';
  static const btnCatatPembayaran = 'Catat Pembayaran';
  static const judulCatatPembayaran = 'Catat Pembayaran PT';
  static const labelJumlahDibayar = 'Jumlah Dibayar';
  static const labelTanggalBayar = 'Tanggal Bayar';
  static const labelMetodePembayaran = 'Metode (opsional)';
  static const successPembayaranDicatat = 'Pembayaran berhasil dicatat';
  static const btnBatalkanInvoice = 'Batalkan Invoice';
  static const konfirmasiBatalkanInvoice = 'Batalkan invoice draft ini? Sesi panen akan kembali ke pool belum ditagih.';
  static const successInvoiceDibatalkan = 'Invoice dibatalkan';
  static const headingRincianInvoice = 'Rincian per Anggota';
  static const headingRiwayatPembayaranPt = 'Riwayat Pembayaran';
  static const belumAdaInvoice = 'Belum ada invoice';
  static const belumAdaPembayaran = 'Belum ada pembayaran tercatat';
  static const judulRekonsiliasi = 'Rekonsiliasi';
  static const labelTotalNilaiJualPemilik = 'Total Nilai Jual (Harga Dasar)';
  static const labelTotalTagihanPt = 'Total Tagihan ke PT';
  static const labelMarginKolektif = 'Margin Kolektif (Sumber SHU)';
  static const btnEksporLaporanInvoice = 'Ekspor Laporan Invoice (CSV)';
  static const errorMuatDistribusi = 'Gagal memuat data distribusi';

  static String statusInvoiceLabel(String status) {
    switch (status) {
      case 'draft': return 'Draft';
      case 'terkirim': return 'Terkirim';
      case 'dibayar_sebagian': return 'Dibayar Sebagian';
      case 'lunas': return 'Lunas';
      case 'dibatalkan': return 'Dibatalkan';
      default: return status;
    }
  }

  // ── Simpanan & SHU Final (Fase 2.3) — Admin ────────────────────────
  static const judulSimpananAnggota = 'Simpanan Anggota';
  static const btnSimpananAnggota = 'Simpanan Anggota';
  static const btnCatatSimpanan = '+ Catat Simpanan';
  static const judulCatatSimpanan = 'Catat Simpanan';
  static const labelPilihAnggota = 'Pilih Anggota';
  static const labelJenisSimpanan = 'Jenis Simpanan';
  static const labelTipeTransaksi = 'Tipe Transaksi';
  static const labelJumlahSimpanan = 'Jumlah';
  static const successSimpananDicatat = 'Simpanan berhasil dicatat';
  static const headingSaldoSimpanan = 'Saldo Simpanan';
  static const headingRiwayatSimpanan = 'Riwayat Transaksi';
  static const belumAdaRiwayatSimpanan = 'Belum ada transaksi simpanan';

  static const judulShuFinal = 'SHU Final';
  static const btnShuFinal = 'SHU Final';
  static const btnHitungShu = 'Hitung SHU Tahun Ini';
  static const judulHitungShu = 'Hitung SHU Tahunan';
  static const labelTahunBuku = 'Tahun Buku';
  static const labelBiayaOperasional = 'Biaya Operasional Koperasi (Rp)';
  static const successShuDihitung = 'Draft SHU berhasil dihitung';
  static const btnSahkanShu = 'Sahkan (Hasil RAT)';
  static const konfirmasiSahkanShu = 'Sahkan semua draft SHU tahun ini? Setelah disahkan tidak bisa diedit lagi.';
  static const successShuDisahkan = 'SHU berhasil disahkan';
  static const btnKoreksiShu = 'Koreksi';
  static const judulKoreksiShu = 'Koreksi SHU';
  static const labelCatatanKoreksi = 'Catatan Koreksi (wajib)';
  static const successShuDikoreksi = 'SHU berhasil dikoreksi';
  static const btnTandaiDibayar = 'Tandai Dibayar';
  static const successShuDibayar = 'SHU ditandai sudah dibayar';
  static const btnEksporLaporanShu = 'Ekspor Laporan SHU (CSV)';
  static const belumAdaDataShu = 'Belum ada data SHU untuk tahun ini';
  static const disclaimerShuDraft =
      'Data ini masih draft dan bisa berubah. Hanya status "Disahkan RAT" yang final.';

  // ── Simpanan & SHU Saya (Fase 2.3) — Pemilik ───────────────────────
  static const judulSimpananSaya = 'Simpanan Saya';
  static const judulShuSaya = 'SHU Saya';
  static const labelShuDariPanen = 'SHU dari Kontribusi Panen';
  static const labelShuDariSimpanan = 'SHU dari Partisipasi Simpanan';
  static const labelPotonganCicilan = 'Potongan Cicilan Pinjaman';
  static const labelShuBersihDiterima = 'SHU Bersih Diterima';
  static const belumAdaRiwayatShu = 'Belum ada riwayat SHU';

  static String statusShuLabel(String status) {
    switch (status) {
      case 'draft': return 'Draft';
      case 'disahkan_rat': return 'Disahkan RAT';
      case 'dibayar': return 'Sudah Dibayar';
      default: return status;
    }
  }

  // ── Tab Bar Dashboard (Admin & Pemilik) ────────────────────────────
  static const tabRingkasan = 'Ringkasan';
  static const tabOperasional = 'Operasional';
  static const tabSertifikat = 'Sertifikat';
  static const tabKoperasi = 'Koperasi';
  static const tabKeuangan = 'Keuangan';
  static const headingMenuKoperasi = 'Menu Koperasi';
  static const headingMenuKeuangan = 'Menu Keuangan';
  static const headingMenuSertifikat = 'Menu Sertifikat';
  static const subJudulDashboardKoperasi = 'Statistik & agregasi produksi anggota';
  static const subJudulKemitraan = 'Kelola calon & anggota koperasi';
  static const subJudulDistribusiPt = 'Invoice & pembayaran dari PT';
  static const subJudulSimpanan = 'Setor/tarik simpanan anggota';
  static const subJudulShu = 'Hitung & sahkan SHU tahunan';
  static const subJudulSaprotan = 'Inventaris pupuk & obat hama';
  static const subJudulPinjaman = 'Pengajuan pinjaman anggota';
  static const subJudulProfilKeanggotaan = 'Nomor anggota, kelas, kontrak';
  static const subJudulSimpananSaya = 'Saldo & riwayat transaksi';
  static const subJudulShuSaya = 'Laporan SHU final per tahun';
  static const subJudulPinjamanSaya = 'Pinjaman aktif & bayar cicilan';

  static String jenisSimpananLabel(String jenis) {
    switch (jenis) {
      case 'pokok': return 'Pokok';
      case 'wajib': return 'Wajib';
      case 'sukarela': return 'Sukarela';
      default: return jenis;
    }
  }

  // ── Saprotan & Pinjaman (Fase 2.4) — Admin ─────────────────────────
  static const judulGudangSaprotan = 'Gudang Saprotan';
  static const btnGudangSaprotan = 'Gudang Saprotan';
  static const btnTambahItem = '+ Tambah Item';
  static const judulTambahItem = 'Tambah Item Saprotan';
  static const labelNamaItem = 'Nama Item';
  static const labelKategori = 'Kategori';
  static const labelSatuan = 'Satuan';
  static const labelHargaPerSatuan = 'Harga per Satuan';
  static const labelStokMinimum = 'Stok Minimum Alert';
  static const successItemDitambahkan = 'Item berhasil ditambahkan';
  static const btnRestock = 'Restock';
  static const judulRestock = 'Restock Item';
  static const labelJumlahRestock = 'Jumlah Masuk';
  static const successRestockDicatat = 'Restock berhasil dicatat';
  static const badgePerluRestock = 'Perlu Restock';
  static const belumAdaItemSaprotan = 'Belum ada item saprotan';

  static const judulKelolaPinjaman = 'Kelola Pinjaman';
  static const btnKelolaPinjaman = 'Kelola Pinjaman';
  static const judulDetailPinjaman = 'Detail Pinjaman';
  static const labelEstimasiKapasitasBayar = 'Estimasi Kapasitas Bayar (6 bln terakhir)';
  static const labelJumlahCicilanTahun = 'Jumlah Cicilan (tahun buku)';
  static const btnSetujuiSalurkan = 'Setujui & Salurkan';
  static const btnSetujui = 'Setujui';
  static const btnTolakPengajuan = 'Tolak';
  static const btnSalurkanDana = 'Catat Tersalurkan';
  static const btnTandaiMacet = 'Tandai Macet';
  static const successPengajuanDiproses = 'Pengajuan berhasil diproses';
  static const belumAdaPengajuan = 'Belum ada pengajuan pinjaman';
  static const btnEksporLaporanPinjaman = 'Ekspor Laporan Pinjaman (CSV)';

  // ── Saprotan & Pinjaman (Fase 2.4) — Pemilik ───────────────────────
  static const judulAjukanPinjaman = 'Ajukan Pinjaman';
  static const btnAjukanPinjaman = 'Ajukan Pinjaman';
  static const labelJenisPinjaman = 'Jenis Pinjaman';
  static const jenisPinjamanModalTunai = 'Modal Tunai';
  static const jenisPinjamanSaprotan = 'Saprotan';
  static const labelPilihItem = 'Pilih Item';
  static const labelJumlahDiminta = 'Jumlah Diminta';
  static const labelTujuanPinjaman = 'Tujuan (opsional)';
  static const successPengajuanDikirim = 'Pengajuan pinjaman berhasil dikirim';
  static const judulPinjamanSaya = 'Pinjaman Saya';
  static const belumAdaPinjaman = 'Belum ada pinjaman';
  static const headingJadwalCicilan = 'Jadwal Cicilan';
  static const btnBayarCicilanMandiri = 'Bayar Cicilan Mandiri';
  static const judulBayarCicilanMandiri = 'Bayar Cicilan Mandiri';
  static const successBayarMandiriDicatat = 'Pembayaran mandiri berhasil dicatat';
  static const headingRiwayatBayarMandiri = 'Riwayat Bayar Mandiri';
  static const labelSisaPokok = 'Sisa Pokok Pinjaman';

  static String statusPinjamanLabel(String status) {
    switch (status) {
      case 'diajukan': return 'Diajukan';
      case 'disetujui': return 'Disetujui';
      case 'ditolak': return 'Ditolak';
      case 'disalurkan': return 'Disalurkan';
      case 'lunas': return 'Lunas';
      case 'macet': return 'Macet';
      default: return status;
    }
  }

  static String statusCicilanLabel(String status) {
    switch (status) {
      case 'belum_jatuh_tempo': return 'Belum Jatuh Tempo';
      case 'lunas': return 'Lunas';
      case 'terpotong_sebagian': return 'Terpotong Sebagian';
      case 'gagal_potong': return 'Gagal Potong';
      default: return status;
    }
  }
}
