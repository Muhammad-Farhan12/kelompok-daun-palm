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

  // ── Dashboard Koperasi ─────────────────────────────────────────────
  static const List<SelectOption> periodeKoperasiOptions = [
    SelectOption('bulan_ini', 'Bulan Ini'),
    SelectOption('minggu_ini', 'Minggu Ini'),
    SelectOption('hari_ini', 'Hari Ini'),
  ];

  static const List<int> bulanTrenOptions = [3, 6, 12];

  static const double thresholdPenurunanAnggotaPersen = 30;

  // ── Modul Kemitraan Formal (Fase 2.1) ───────────────────────────────
  static const List<SelectOption> statusKeanggotaanFilterOptions = [
    SelectOption('pending', 'Menunggu Persetujuan'),
    SelectOption('aktif', 'Aktif'),
    SelectOption('nonaktif', 'Nonaktif'),
    SelectOption('keluar', 'Keluar'),
  ];

  static const List<SelectOption> kelasAnggotaOptions = [
    SelectOption('biasa', 'Biasa'),
    SelectOption('pengurus', 'Pengurus'),
    SelectOption('kehormatan', 'Kehormatan'),
  ];

  // ── Simpanan & SHU Final (Fase 2.3) ──────────────────────────────────
  static const List<SelectOption> jenisSimpananOptions = [
    SelectOption('pokok', 'Pokok'),
    SelectOption('wajib', 'Wajib'),
    SelectOption('sukarela', 'Sukarela'),
  ];

  static const List<SelectOption> tipeTransaksiSimpananOptions = [
    SelectOption('setor', 'Setor'),
    SelectOption('tarik', 'Tarik'),
  ];

  // ── Saprotan & Pinjaman (Fase 2.4) ───────────────────────────────────
  static const List<SelectOption> kategoriSaprotanOptions = [
    SelectOption('pupuk', 'Pupuk'),
    SelectOption('obat_hama', 'Obat Hama'),
    SelectOption('lainnya', 'Lainnya'),
  ];

  static const List<SelectOption> jenisPinjamanOptions = [
    SelectOption('modal_tunai', 'Modal Tunai'),
    SelectOption('saprotan', 'Saprotan'),
  ];

  static const List<SelectOption> statusPinjamanFilterOptions = [
    SelectOption('diajukan', 'Diajukan'),
    SelectOption('disetujui', 'Disetujui'),
    SelectOption('disalurkan', 'Disalurkan'),
    SelectOption('lunas', 'Lunas'),
    SelectOption('macet', 'Macet'),
  ];
}
