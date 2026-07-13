class Pekerja {
  final int id;
  final String fullName;
  final String? kodePekerja;

  Pekerja({required this.id, required this.fullName, this.kodePekerja});

  factory Pekerja.fromJson(Map<String, dynamic> j) => Pekerja(
    id: j['id'] as int,
    fullName: j['full_name'] ?? '',
    kodePekerja: j['kode_pekerja'],
  );
}
