class TarifBorongan {
  final double tarifPekerjaPerHa;
  final double tarifMandorPerHa;

  TarifBorongan({required this.tarifPekerjaPerHa, required this.tarifMandorPerHa});

  factory TarifBorongan.fromJson(Map<String, dynamic> j) => TarifBorongan(
    tarifPekerjaPerHa: (j['tarif_pekerja_per_ha'] as num).toDouble(),
    tarifMandorPerHa: (j['tarif_mandor_per_ha'] as num).toDouble(),
  );
}
