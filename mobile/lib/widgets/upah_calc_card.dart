import 'package:flutter/material.dart';
import '../core/constants/app_strings.dart';
import '../models/sesi_panen.dart';

class UpahCalcCard extends StatelessWidget {
  final double netoKg;
  final double hargaPerKg;
  final double nilaiJual;
  final double totalLuasHa;
  final double tarifMandorPerHa;
  final double upahMandor;
  final List<AncakEntry> ancak;
  final double tarifPekerjaPerHa;

  const UpahCalcCard({
    super.key,
    required this.netoKg,
    required this.hargaPerKg,
    required this.nilaiJual,
    required this.totalLuasHa,
    required this.tarifMandorPerHa,
    required this.upahMandor,
    required this.ancak,
    required this.tarifPekerjaPerHa,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green[50],
        border: Border.all(color: Colors.green[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Kalkulasi', style: TextStyle(fontWeight: FontWeight.bold)),
          const Divider(),
          _Row(label: 'Berat Neto', value: '${netoKg.toStringAsFixed(1)} kg'),
          _Row(label: AppStrings.labelHargaDasarKoperasi, value: 'Rp ${hargaPerKg.toStringAsFixed(0)}'),
          _Row(label: 'Nilai Jual', value: 'Rp ${nilaiJual.toStringAsFixed(0)}', bold: true),
          const Divider(),
          _Row(label: 'Total Luas Ancak', value: '${totalLuasHa.toStringAsFixed(2)} ha'),
          _Row(label: 'Tarif Mandor/ha', value: 'Rp ${tarifMandorPerHa.toStringAsFixed(0)}'),
          _Row(label: 'Upah Mandor', value: 'Rp ${upahMandor.toStringAsFixed(0)}', bold: true),
          if (ancak.isNotEmpty) ...[
            const Divider(),
            const Text('Upah Pekerja (borongan/ha)', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            ...ancak.map((a) => _Row(
              label: '${a.pekerjaNama} (${a.porsiHa.toStringAsFixed(2)} ha)',
              value: 'Rp ${(a.porsiHa * tarifPekerjaPerHa).toStringAsFixed(0)}',
            )),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _Row({required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
