import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/price.dart';

class HargaChart extends StatelessWidget {
  final List<Price> prices;
  const HargaChart({super.key, required this.prices});

  @override
  Widget build(BuildContext context) {
    if (prices.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('Belum ada data harga', style: TextStyle(color: Colors.grey))),
      );
    }

    final sorted = [...prices]..sort((a, b) => a.berlakuDari.compareTo(b.berlakuDari));
    final spots = sorted.asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.hargaPerKg))
        .toList();

    final minY = sorted.map((p) => p.hargaPerKg).reduce((a, b) => a < b ? a : b);
    final maxY = sorted.map((p) => p.hargaPerKg).reduce((a, b) => a > b ? a : b);

    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minY: (minY * 0.95).floorToDouble(),
          maxY: (maxY * 1.05).ceilToDouble(),
          gridData: const FlGridData(show: true),
          borderData: FlBorderData(show: true),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 60,
                getTitlesWidget: (v, _) =>
                    Text('${v.toInt()}', style: const TextStyle(fontSize: 10)),
              ),
            ),
            bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: const Color(0xFF2E7D32),
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
