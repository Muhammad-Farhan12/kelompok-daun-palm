// Konstanta domain aplikasi — nilai enum backend & label tampilan.
class SelectOption {
  final String value;
  final String label;
  const SelectOption(this.value, this.label);
}

class AppConstants {
  // ── Add-on Sertifikat Tanah ──────────────────────────────────────
  static const List<SelectOption> jenisSertifikatOptions = [
    SelectOption('SHM', 'SHM (Hak Milik)'),
    SelectOption('HGU', 'HGU (Hak Guna Usaha)'),
    SelectOption('HGB', 'HGB (Hak Guna Bangunan)'),
    SelectOption('SKT', 'SKT (Surat Keterangan Tanah)'),
    SelectOption('Girik', 'Girik / Petok D'),
    SelectOption('AJB', 'AJB (Akta Jual Beli)'),
    SelectOption('Belum ada', 'Belum Ada'),
  ];

  static const List<SelectOption> jenisDokumenOptions = [
    SelectOption('sertifikat_utama', 'Sertifikat Utama'),
    SelectOption('stdb', 'STDB'),
    SelectOption('sppl', 'SPPL'),
    SelectOption('ajb', 'AJB'),
    SelectOption('akta_waris', 'Akta Waris'),
    SelectOption('ktp_pemilik', 'KTP Pemilik'),
    SelectOption('peta_lahan', 'Peta Lahan'),
    SelectOption('lainnya', 'Lainnya'),
  ];

  static const List<SelectOption> jenisPengalihanOptions = [
    SelectOption('warisan', 'Warisan'),
    SelectOption('jual_beli', 'Jual Beli'),
    SelectOption('hibah', 'Hibah'),
    SelectOption('balik_nama_awal', 'Balik Nama Awal'),
  ];

  static const List<SelectOption> statusVerifikasiOptions = [
    SelectOption('pending', 'Menunggu Verifikasi'),
    SelectOption('verified', 'Terverifikasi'),
    SelectOption('perlu_perbaikan', 'Perlu Perbaikan'),
    SelectOption('ditolak', 'Ditolak'),
  ];
}
