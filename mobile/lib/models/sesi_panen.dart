class AncakEntry {
  final int pekerjaId;
  final String pekerjaNama;
  final double porsiHa;

  AncakEntry({
    required this.pekerjaId,
    required this.pekerjaNama,
    required this.porsiHa,
  });

  Map<String, dynamic> toJson() => {
    'pekerja_id': pekerjaId,
    'pekerja_nama': pekerjaNama,
    'porsi_ha': porsiHa,
  };

  Map<String, dynamic> toApiJson() => {
    'pekerja_id': pekerjaId,
    'porsi_ha': porsiHa,
  };

  factory AncakEntry.fromJson(Map<String, dynamic> j) => AncakEntry(
    pekerjaId: j['pekerja_id'] as int,
    pekerjaNama: j['pekerja_nama'] ?? '',
    porsiHa: (j['porsi_ha'] as num).toDouble(),
  );
}

class SesiPanen {
  final String localId;
  final int lahanId;
  final String lahanNama;
  final double brutoKg;
  final double taraKg;
  final List<AncakEntry> ancak;
  final String sessionDate;
  bool synced;

  SesiPanen({
    required this.localId,
    required this.lahanId,
    required this.lahanNama,
    required this.brutoKg,
    required this.taraKg,
    required this.ancak,
    required this.sessionDate,
    this.synced = false,
  });

  double get netoKg => brutoKg - taraKg;
  double get totalLuasHa => ancak.fold(0.0, (sum, a) => sum + a.porsiHa);

  Map<String, dynamic> toJson() => {
    'local_id': localId,
    'lahan_id': lahanId,
    'lahan_nama': lahanNama,
    'bruto_kg': brutoKg,
    'tara_kg': taraKg,
    'ancak': ancak.map((a) => a.toJson()).toList(),
    'session_date': sessionDate,
    'synced': synced,
  };

  factory SesiPanen.fromJson(Map<String, dynamic> j) => SesiPanen(
    localId: j['local_id'] ?? '',
    lahanId: j['lahan_id'] as int,
    lahanNama: j['lahan_nama'] ?? '',
    brutoKg: (j['bruto_kg'] as num).toDouble(),
    taraKg: (j['tara_kg'] as num).toDouble(),
    ancak: ((j['ancak'] as List?) ?? [])
        .map((e) => AncakEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
    sessionDate: j['session_date'] ?? '',
    synced: j['synced'] ?? false,
  );

  Map<String, dynamic> toApiJson() => {
    'lahan_id': lahanId,
    'bruto_kg': brutoKg,
    'tara_kg': taraKg,
    'session_date': sessionDate,
    'ancak': ancak.map((a) => a.toApiJson()).toList(),
    // Dikirim ke backend sebagai kunci idempotensi (client_local_id) — supaya
    // pengiriman ganda (mis. retry jaringan, race condition sync) tidak membuat
    // sesi_panen dobel di server. Lihat harvestController.js simpanSesiPanen().
    'client_local_id': localId,
  };
}
