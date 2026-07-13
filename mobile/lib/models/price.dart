class Price {
  final int id;
  final double hargaPerKg;
  final String berlakuDari;

  Price({
    required this.id,
    required this.hargaPerKg,
    required this.berlakuDari,
  });

  factory Price.fromJson(Map<String, dynamic> j) => Price(
    id: j['id'],
    hargaPerKg: (j['harga_per_kg'] as num).toDouble(),
    berlakuDari: j['berlaku_dari'],
  );
}
