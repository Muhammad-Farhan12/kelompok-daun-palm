import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../models/period_bucket.dart';
import '../services/api_service.dart';
import '../utils/chart_period.dart';
import 'harga_bucket_chart.dart';
import 'panen_chart.dart';

class DashboardChartTabs extends StatefulWidget {
  const DashboardChartTabs({super.key});

  @override
  State<DashboardChartTabs> createState() => _DashboardChartTabsState();
}

class _DashboardChartTabsState extends State<DashboardChartTabs>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  ChartPeriod _period = ChartPeriod.monthly;

  List<HargaBucket> _hargaBuckets = [];
  List<PanenBucket> _panenBuckets = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiService.getPriceSummary(_period.apiValue),
        ApiService.getHarvestSummary(_period.apiValue),
      ]);
      final hargaJson = results[0]['buckets'] as List<dynamic>;
      final panenJson = results[1]['buckets'] as List<dynamic>;
      if (!mounted) return;
      setState(() {
        _hargaBuckets = hargaJson.map((e) => HargaBucket.fromJson(e)).toList();
        _panenBuckets = panenJson.map((e) => PanenBucket.fromJson(e)).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _onPeriodChanged(ChartPeriod p) {
    if (p == _period) return;
    setState(() { _period = p; });
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textTertiary,
            indicatorColor: AppColors.primary,
            labelStyle: AppTextStyles.labelLarge,
            unselectedLabelStyle: AppTextStyles.labelLarge,
            tabs: const [
              Tab(text: AppStrings.tabGrafikHarga),
              Tab(text: AppStrings.tabGrafikHasilPanen),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: ChartPeriod.values.map((p) {
                final selected = p == _period;
                return ChoiceChip(
                  label: Text(p.label, style: AppTextStyles.labelMedium),
                  selected: selected,
                  selectedColor: AppColors.primarySurface,
                  onSelected: (_) => _onPeriodChanged(p),
                );
              }).toList(),
            ),
          ),
          SizedBox(
            height: 260,
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_error!,
                                style: AppTextStyles.bodySmall.copyWith(color: AppColors.danger)),
                            const SizedBox(height: AppSpacing.sm),
                            TextButton(
                                onPressed: _loadData, child: Text(AppStrings.btnCobaLagi)),
                          ],
                        ),
                      )
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                                AppSpacing.sm, AppSpacing.sm, AppSpacing.sm, AppSpacing.lg),
                            child: HargaBucketChart(buckets: _hargaBuckets),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                                AppSpacing.sm, AppSpacing.sm, AppSpacing.sm, AppSpacing.lg),
                            child: PanenChart(buckets: _panenBuckets),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
