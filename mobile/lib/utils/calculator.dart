class Calculator {
  static double neto(double bruto, double tara) => bruto - tara;
  static double nilaiJual(double neto, double hargaPerKg) => neto * hargaPerKg;
  static double upahPekerja(double porsiHa, double tarifPekerjaPerHa) =>
      porsiHa * tarifPekerjaPerHa;
  static double upahMandor(double totalLuasHa, double tarifMandorPerHa) =>
      totalLuasHa * tarifMandorPerHa;
}
