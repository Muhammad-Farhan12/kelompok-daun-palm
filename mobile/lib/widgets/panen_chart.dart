import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/period_bucket.dart';

class PanenChart extends StatelessWidget {
  final List<PanenBucket> buckets;
  const PanenChart({super.key, required this.buckets});

  @override
  Widget build(BuildContext context) {
    final hasData = buckets.any((b) => b.totalBeratBersihKg > 0);
    if (buckets.isEmpty || !hasData) {
      return const SizedBox(
        height: 220,
        child: Center(child: Text('Belum ada data panen', style: TextStyle(color: Colors.grey))),
      );
    }

    final maxY = buckets.map((b) => b.totalBeratBersihKg).reduce((a, b) => a > b ? a : b);

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          maxY: maxY * 1.2,
          gridData: const FlGridData(show: true),
          borderData: FlBorderData(show: true),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 50,
                getTitlesWidget: (v, _) =>
                    Text('${v.toInt()}', style: const TextStyle(fontSize: 10)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= buckets.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(buckets[i].label,
                        style: const TextStyle(fontSize: 9), textAlign: TextAlign.center),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          barGroups: buckets.asMap().entries.map((e) {
            return BarChartGroupData(
              x: e.key,
              barRods: [
                BarChartRodData(
                  toY: e.value.totalBeratBersihKg,
                  color: const Color(0xFF2E7D32),
                  width: 14,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}
