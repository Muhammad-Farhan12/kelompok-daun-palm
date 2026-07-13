class Lahan {
  final int id;
  final String nama;
  final String kode;
  final double luasHa;
  final String? lokasiDesa;
  final double? targetPanenKgPerBulan;

  // Status kepemilikan / tanam — lihat migration_005_sertifikat.sql
  final String statusLahan; // 'kosong' | 'ditanam'
  final int? tahunTanam;    // null kalau statusLahan == 'kosong'

  // Sertifikat
  final String? nomorSertifikat;
  final String jenisSertifikat; // SHM/HGU/HGB/SKT/Girik/AJB/Belum ada
  final String? namaPemilikSertifikat;
  final DateTime? tanggalTerbit;
  final DateTime? masaBerlakuSampai;
  final bool punyaStdb;
  final String? nomorStdb;
  final double? koordinatLat;
  final double? koordinatLng;
  final String statusVerifikasi; // pending/verified/ditolak/perlu_perbaikan
  final String? verifikasiCatatan;
  final bool riwayatTerkunci;

  bool get sudahDitanam => statusLahan == 'ditanam';

  Lahan({
    required this.id,
    required this.nama,
    required this.kode,
    required this.luasHa,
    this.lokasiDesa,
    this.targetPanenKgPerBulan,
    this.statusLahan = 'ditanam',
    this.tahunTanam,
    this.nomorSertifikat,
    this.jenisSertifikat = 'Belum ada',
    this.namaPemilikSertifikat,
    this.tanggalTerbit,
    this.masaBerlakuSampai,
    this.punyaStdb = false,
    this.nomorStdb,
    this.koordinatLat,
    this.koordinatLng,
    this.statusVerifikasi = 'pending',
    this.verifikasiCatatan,
    this.riwayatTerkunci = false,
  });

  factory Lahan.fromJson(Map<String, dynamic> j) => Lahan(
    id: j['id'] as int,
    nama: j['nama'] ?? '',
    kode: j['kode'] ?? '',
    luasHa: (j['luas_ha'] as num?)?.toDouble() ?? 0,
    lokasiDesa: j['lokasi_desa'] as String?,
    targetPanenKgPerBulan: (j['target_panen_kg_per_bulan'] as num?)?.toDouble(),
    statusLahan: j['status_lahan'] as String? ?? 'ditanam',
    tahunTanam: j['tahun_tanam'] as int?,
    nomorSertifikat: j['nomor_sertifikat'] as String?,
    jenisSertifikat: j['jenis_sertifikat'] as String? ?? 'Belum ada',
    namaPemilikSertifikat: j['nama_pemilik_sertifikat'] as String?,
    tanggalTerbit: j['tanggal_terbit'] != null ? DateTime.tryParse(j['tanggal_terbit']) : null,
    masaBerlakuSampai: j['masa_berlaku_sampai'] != null ? DateTime.tryParse(j['masa_berlaku_sampai']) : null,
    punyaStdb: j['punya_stdb'] as bool? ?? false,
    nomorStdb: j['nomor_stdb'] as String?,
    koordinatLat: (j['koordinat_lat'] as num?)?.toDouble(),
    koordinatLng: (j['koordinat_lng'] as num?)?.toDouble(),
    statusVerifikasi: j['status_verifikasi'] as String? ?? 'pending',
    verifikasiCatatan: j['verifikasi_catatan'] as String?,
    riwayatTerkunci: j['riwayat_terkunci'] as bool? ?? false,
  );
}
