class HargaBucket {
  final String label;
  final String periodStart;
  final String periodEnd;
  final double? hargaPerKg;

  HargaBucket({
    required this.label,
    required this.periodStart,
    required this.periodEnd,
    required this.hargaPerKg,
  });

  factory HargaBucket.fromJson(Map<String, dynamic> j) => HargaBucket(
    label: j['label'] as String? ?? '-',
    periodStart: j['periodStart'] as String? ?? '',
    periodEnd: j['periodEnd'] as String? ?? '',
    hargaPerKg: (j['hargaPerKg'] as num?)?.toDouble(),
  );
}

class PanenBucket {
  final String label;
  final String periodStart;
  final String periodEnd;
  final double totalBeratBersihKg;
  final double totalNilaiJual;
  final int jumlahSesi;

  PanenBucket({
    required this.label,
    required this.periodStart,
    required this.periodEnd,
    required this.totalBeratBersihKg,
    required this.totalNilaiJual,
    required this.jumlahSesi,
  });

  factory PanenBucket.fromJson(Map<String, dynamic> j) => PanenBucket(
    label: j['label'] as String? ?? '-',
    periodStart: j['periodStart'] as String? ?? '',
    periodEnd: j['periodEnd'] as String? ?? '',
    totalBeratBersihKg: (j['totalBeratBersihKg'] as num?)?.toDouble() ?? 0,
    totalNilaiJual: (j['totalNilaiJual'] as num?)?.toDouble() ?? 0,
    jumlahSesi: (j['jumlahSesi'] as num?)?.toInt() ?? 0,
  );
}
