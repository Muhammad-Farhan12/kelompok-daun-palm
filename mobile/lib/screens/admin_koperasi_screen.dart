import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';
import 'admin_anggota_detail_screen.dart';

// Dashboard Koperasi (Admin) — PRD v2.2 §6.9 (FR-K01–K10).
// Agregasi produksi seluruh anggota: 4 kartu statistik, top 5 kontributor,
// grafik tren, alert anggota turun produksi, set SHU pool, ekspor laporan.
class AdminKoperasiScreen extends StatefulWidget {
  const AdminKoperasiScreen({super.key});

  @override
  State<AdminKoperasiScreen> createState() => _AdminKoperasiScreenState();
}

class _AdminKoperasiScreenState extends State<AdminKoperasiScreen> {
  Map<String, dynamic>? _stats;
  bool _loading = true;
  String? _error;
  String _periode = 'bulan_ini';
  int _bulanTren = 6;
  bool _eksporLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final stats = await ApiService.getKoperasiStats(periode: _periode, bulanTren: _bulanTren);
      if (mounted) setState(() { _stats = stats; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = AppStrings.errorMuatKoperasi; _loading = false; });
    }
  }

  void _onPeriodeChanged(String value) {
    if (value == _periode) return;
    setState(() { _periode = value; });
    _load();
  }

  void _onBulanTrenChanged(int value) {
    if (value == _bulanTren) return;
    setState(() { _bulanTren = value; });
    _load();
  }

  Future<void> _openSetShuPool() async {
    final now = DateTime.now();
    final berlakuBulan = '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
    final ctrl = TextEditingController(
      text: _stats?['shu_pool_bulan_ini'] != null ? '${_stats!['shu_pool_bulan_ini']}' : '',
    );
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(AppStrings.judulSetShuPool),
          content: TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: false),
            decoration: InputDecoration(labelText: AppStrings.labelShuPool, prefixText: 'Rp '),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(dialogContext),
              child: Text(AppStrings.btnBatal),
            ),
            TextButton(
              onPressed: submitting
                  ? null
                  : () async {
                      final value = double.tryParse(ctrl.text);
                      if (value == null || value < 0) return;
                      setDialogState(() { submitting = true; });
                      try {
                        await ApiService.setKoperasiConfig(monthlyShuPool: value, berlakuBulan: berlakuBulan);
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        if (mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(AppStrings.successShuPoolTersimpan)));
                        }
                        _load();
                      } on ApiException catch (e) {
                        if (dialogContext.mounted) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(e.message)));
                        }
                        setDialogState(() { submitting = false; });
                      }
                    },
              child: Text(AppStrings.btnSimpan),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ekspor() async {
    setState(() { _eksporLoading = true; });
    try {
      final csv = await ApiService.getKoperasiEksporCsv();
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppStrings.btnEksporLaporanKoperasi),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(child: SelectableText(csv, style: AppTextStyles.bodySmall)),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csv));
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext)
                      .showSnackBar(SnackBar(content: Text(AppStrings.successDisalinKeClipboard)));
                }
              },
              child: Text(AppStrings.btnSalinKeClipboard),
            ),
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(AppStrings.btnBatal)),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() { _eksporLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulDashboardKoperasi,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        actions: [
          IconButton(
            icon: _eksporLoading
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnPrimary),
                  )
                : const Icon(Icons.file_download),
            tooltip: AppStrings.btnEksporLaporanKoperasi,
            onPressed: _eksporLoading ? null : _ekspor,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger)),
                      const SizedBox(height: AppSpacing.md),
                      ElevatedButton(onPressed: _load, child: Text(AppStrings.btnCobaLagi)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.screenH),
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: AppConstants.periodeKoperasiOptions.map((o) {
                          return ChoiceChip(
                            label: Text(o.label, style: AppTextStyles.labelMedium),
                            selected: _periode == o.value,
                            selectedColor: AppColors.primarySurface,
                            onSelected: (_) => _onPeriodeChanged(o.value),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _StatCard(
                                    label: AppStrings.labelTotalAnggotaAktif,
                                    value: '${_stats?['total_anggota_aktif'] ?? 0}',
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: _StatCard(
                                    label: AppStrings.labelTotalLahanTersertifikat,
                                    value: '${_stats?['total_lahan_tersertifikat'] ?? 0}',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: _StatCard(
                                    label: AppStrings.labelTotalPanenBulanIni,
                                    value: '${_stats?['total_panen_ton'] ?? 0} ton',
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: _StatCard(
                                    label: AppStrings.labelNilaiKolektif,
                                    value: formatRupiah(_stats?['total_nilai_jual']),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sectionGap),
                      _SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppStrings.headingTopKontributor, style: AppTextStyles.headingSmall),
                            const SizedBox(height: AppSpacing.sm),
                            _buildTopKontributor(),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sectionGap),
                      _SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppStrings.headingAnggotaPerluPerhatian, style: AppTextStyles.headingSmall),
                            const SizedBox(height: AppSpacing.sm),
                            _buildAnggotaTurun(),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sectionGap),
                      _SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppStrings.headingTrenProduksi, style: AppTextStyles.headingSmall),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: AppConstants.bulanTrenOptions.map((n) {
                                return ChoiceChip(
                                  label: Text('$n bln', style: AppTextStyles.labelSmall),
                                  selected: _bulanTren == n,
                                  selectedColor: AppColors.primarySurface,
                                  onSelected: (_) => _onBulanTrenChanged(n),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _buildTrenChart(),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sectionGap),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton.icon(
                          onPressed: _openSetShuPool,
                          icon: const Icon(Icons.savings_outlined),
                          label: Text(AppStrings.btnSetShuPool),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
    );
  }

  Widget _buildTopKontributor() {
    final top5 = (_stats?['top_5_kontributor'] as List<dynamic>?) ?? [];
    if (top5.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(child: Text(AppStrings.belumAdaKontributor, style: AppTextStyles.bodyMedium)),
      );
    }
    return Column(
      children: top5.asMap().entries.map((entry) {
        final rank = entry.key + 1;
        final anggota = entry.value as Map<String, dynamic>;
        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          color: AppColors.surfaceVariant,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.cardSmall),
            side: BorderSide(color: AppColors.border),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primarySurface,
              child: Text('$rank', style: AppTextStyles.labelLarge.copyWith(color: AppColors.primary)),
            ),
            title: Text(anggota['nama'] ?? '-',
                style: AppTextStyles.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${anggota['kontribusi_persen']}% dari total koperasi',
                style: AppTextStyles.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Text('${anggota['total_kg']} kg', style: AppTextStyles.numberSmall),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminAnggotaDetailScreen(pemilikId: anggota['pemilik_id'] as int),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAnggotaTurun() {
    final turun = (_stats?['anggota_turun'] as List<dynamic>?) ?? [];
    if (turun.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(child: Text(AppStrings.belumAdaAnggotaTurun, style: AppTextStyles.bodyMedium)),
      );
    }
    return Column(
      children: turun.map((a) {
        final anggota = a as Map<String, dynamic>;
        return Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          color: AppColors.dangerSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.cardSmall),
            side: BorderSide(color: AppColors.dangerBorder),
          ),
          child: ListTile(
            leading: const Icon(Icons.trending_down, color: AppColors.danger),
            title: Text(anggota['nama'] ?? '-',
                style: AppTextStyles.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Text(
              '-${anggota['penurunan_persen']}%',
              style: AppTextStyles.numberSmall.copyWith(color: AppColors.danger),
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminAnggotaDetailScreen(pemilikId: anggota['pemilik_id'] as int),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTrenChart() {
    final tren = (_stats?['tren_produksi'] as List<dynamic>?) ?? [];
    final hasData = tren.any((b) => ((b as Map<String, dynamic>)['total_ton'] as num? ?? 0) > 0);
    if (tren.isEmpty || !hasData) {
      return SizedBox(
        height: 200,
        child: Center(child: Text(AppStrings.belumAdaKontributor, style: AppTextStyles.bodyMedium)),
      );
    }
    final maxY = tren
        .map((b) => ((b as Map<String, dynamic>)['total_ton'] as num).toDouble())
        .reduce((a, b) => a > b ? a : b);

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
                reservedSize: 40,
                getTitlesWidget: (v, _) => Text('${v.toInt()}', style: AppTextStyles.caption),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= tren.length) return const SizedBox.shrink();
                  final bulan = (tren[i] as Map<String, dynamic>)['bulan'] as String;
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(bulan, style: AppTextStyles.caption, textAlign: TextAlign.center),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          barGroups: tren.asMap().entries.map((e) {
            final totalTon = ((e.value as Map<String, dynamic>)['total_ton'] as num).toDouble();
            return BarChartGroupData(
              x: e.key,
              barRods: [
                BarChartRodData(
                  toY: totalTon,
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

// Panel pembungkus tiap section (stat grid, top kontributor, anggota turun,
// tren produksi) supaya dashboard terbagi jelas per blok, bukan daftar heading
// yang menyatu dengan background.
class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: child,
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppRadius.cardSmall),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: AppTextStyles.labelMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: AppTextStyles.numberMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
