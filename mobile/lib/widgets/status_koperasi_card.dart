import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Card "Status Koperasi" di dashboard Pemilik — posisi kontribusi vs anggota lain +
// simulasi SHU bulanan (PRD v2.2 §6.10, FR-KP01-KP06).
// Privasi (DC-07): hanya menampilkan rank & rata-rata agregat dari backend,
// tidak pernah menampilkan data anggota lain secara individual.
class StatusKoperasiCard extends StatefulWidget {
  const StatusKoperasiCard({super.key});

  @override
  State<StatusKoperasiCard> createState() => _StatusKoperasiCardState();
}

class _StatusKoperasiCardState extends State<StatusKoperasiCard> {
  Map<String, dynamic>? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final summary = await ApiService.getKoperasiSummary();
      if (mounted) setState(() { _summary = summary; _loading = false; });
    } catch (_) {
      // Diamkan saja (mis. sedang offline) — card cukup tidak ditampilkan.
      if (mounted) setState(() { _loading = false; });
    }
  }

  void _showDisclaimer() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppStrings.labelEstimasiShuBulanIni),
        content: Text(AppStrings.tooltipEstimasiShu, style: AppTextStyles.bodyMedium),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(AppStrings.btnBatal)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        height: 160,
        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }
    final summary = _summary;
    if (summary == null) return const SizedBox.shrink();

    final kontribusiKg = (summary['kontribusi_saya_kg'] as num?)?.toDouble() ?? 0;
    final kontribusiPersen = (summary['kontribusi_persen'] as num?)?.toDouble() ?? 0;
    final selisihPersen = (summary['selisih_dari_rata_rata_persen'] as num?)?.toDouble() ?? 0;
    final posisiRank = summary['posisi_rank'] as int?;
    final totalAnggota = (summary['total_anggota'] as num?)?.toInt() ?? 0;
    final estimasiShuRp = summary['estimasi_shu_rp'];
    final tren = ((summary['tren_kontribusi_3bulan'] as List<dynamic>?) ?? [])
        .map((e) => (e as num).toDouble())
        .toList();

    final selisihPositif = selisihPersen >= 0;
    final persenPerubahanBulanLalu = tren.length >= 2 && tren[tren.length - 2] > 0
        ? ((tren.last - tren[tren.length - 2]) / tren[tren.length - 2]) * 100
        : 0.0;
    final pesanMotivasi = (posisiRank != null && posisiRank <= 10)
        ? AppStrings.pesanTopKontributor(posisiRank)
        : AppStrings.pesanTrenKontribusi(persenPerubahanBulanLalu);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        border: Border.all(color: AppColors.primaryBorder),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.judulStatusKoperasi, style: AppTextStyles.headingSmall),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.labelKontribusiBulanIni, style: AppTextStyles.labelMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text('${kontribusiKg.toStringAsFixed(0)} kg',
                        style: AppTextStyles.numberMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('${kontribusiPersen.toStringAsFixed(1)}% dari total koperasi',
                        style: AppTextStyles.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.labelPeringkatKoperasi, style: AppTextStyles.labelMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      posisiRank != null ? AppStrings.posisiRankLabel(posisiRank, totalAnggota) : '-',
                      style: AppTextStyles.numberSmall,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          selisihPositif ? Icons.arrow_upward : Icons.arrow_downward,
                          size: 14,
                          color: selisihPositif ? AppColors.success : AppColors.danger,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            '${selisihPersen.abs().toStringAsFixed(0)}% ${AppStrings.labelVsRataRataAnggota}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: selisihPositif ? AppColors.success : AppColors.danger,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.cardSmall),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              AppStrings.labelEstimasiShuBulanIni,
                              style: AppTextStyles.labelMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          InkWell(
                            onTap: _showDisclaimer,
                            child: const Padding(
                              padding: EdgeInsets.only(left: AppSpacing.xs),
                              child: Icon(Icons.help_outline, size: 16, color: AppColors.textTertiary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        formatRupiah(estimasiShuRp),
                        style: AppTextStyles.numberMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (tren.length >= 2) ...[
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(width: 90, height: 40, child: _MiniTrenChart(tren: tren)),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(pesanMotivasi, style: AppTextStyles.bodyMedium.copyWith(fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }
}

class _MiniTrenChart extends StatelessWidget {
  final List<double> tren;
  const _MiniTrenChart({required this.tren});

  @override
  Widget build(BuildContext context) {
    final maxY = tren.reduce((a, b) => a > b ? a : b);
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY > 0 ? maxY * 1.2 : 1,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: tren.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
            isCurved: true,
            color: AppColors.primary,
            barWidth: 2,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: AppColors.primaryLight),
          ),
        ],
      ),
    );
  }
}
