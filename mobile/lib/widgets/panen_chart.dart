import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../models/period_bucket.dart';

class PanenChart extends StatelessWidget {
  final List<PanenBucket> buckets;
  const PanenChart({super.key, required this.buckets});

  @override
  Widget build(BuildContext context) {
    final hasData = buckets.any((b) => b.totalBeratBersihKg > 0);
    if (buckets.isEmpty || !hasData) {
      return SizedBox(
        height: 220,
        child: Center(
          child: Text(AppStrings.belumAdaDataPanen,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textTertiary)),
        ),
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
                    Text('${v.toInt()}', style: AppTextStyles.caption),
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
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(buckets[i].label,
                        style: AppTextStyles.caption, textAlign: TextAlign.center),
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
                  color: AppColors.chartGreen,
                  width: 14,
                  borderRadius: BorderRadius.circular(AppRadius.badge),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}
