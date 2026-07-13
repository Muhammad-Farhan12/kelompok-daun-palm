// Kumpulan string UI aplikasi (fitur baru — screen lama di luar scope).
class AppStrings {
  // ── Umum ─────────────────────────────────────────────────────────
  static const labelPilihLahan = 'Pilih Lahan';
  static const labelTanggal = 'Tanggal';
  static const labelCatatan = 'Catatan';
  static const btnSimpan = 'Simpan';
  static const btnBatal = 'Batal';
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
}
