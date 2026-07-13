import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/period_bucket.dart';

class HargaBucketChart extends StatelessWidget {
  final List<HargaBucket> buckets;
  const HargaBucketChart({super.key, required this.buckets});

  @override
  Widget build(BuildContext context) {
    final withData = buckets.where((b) => b.hargaPerKg != null).toList();
    if (withData.isEmpty) {
      return const SizedBox(
        height: 220,
        child: Center(child: Text('Belum ada data harga', style: TextStyle(color: Colors.grey))),
      );
    }

    final spots = buckets.asMap().entries
        .where((e) => e.value.hargaPerKg != null)
        .map((e) => FlSpot(e.key.toDouble(), e.value.hargaPerKg!))
        .toList();

    final minY = withData.map((b) => b.hargaPerKg!).reduce((a, b) => a < b ? a : b);
    final maxY = withData.map((b) => b.hargaPerKg!).reduce((a, b) => a > b ? a : b);

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minY: (minY * 0.95).floorToDouble(),
          maxY: (maxY == minY ? maxY + 1 : maxY * 1.05).ceilToDouble(),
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
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: false,
              color: const Color(0xFF2E7D32),
              barWidth: 2,
              dotData: const FlDotData(show: true),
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
