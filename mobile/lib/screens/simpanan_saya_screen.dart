import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Saldo & riwayat simpanan sendiri — Modul Pemberdayaan Ekonomi & Keuangan
// (Fase 2.3, docs/PRD-fase2.md §3, FR-E02).
class SimpananSayaScreen extends StatefulWidget {
  const SimpananSayaScreen({super.key});

  @override
  State<SimpananSayaScreen> createState() => _SimpananSayaScreenState();
}

class _SimpananSayaScreenState extends State<SimpananSayaScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getSimpananSaya();
      if (mounted) setState(() { _data = data; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final saldo = (_data?['saldo'] as Map<String, dynamic>?) ?? {};
    final riwayat = (_data?['riwayat'] as List<dynamic>?) ?? [];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulSimpananSaya,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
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
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(AppRadius.card),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppStrings.headingSaldoSimpanan, style: AppTextStyles.headingSmall),
                            const SizedBox(height: AppSpacing.sm),
                            ...AppConstants.jenisSimpananOptions.map((o) => Padding(
                                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(o.label, style: AppTextStyles.bodyMedium),
                                      Text(formatRupiah(saldo[o.value]), style: AppTextStyles.numberSmall),
                                    ],
                                  ),
                                )),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sectionGap),
                      Text(AppStrings.headingRiwayatSimpanan, style: AppTextStyles.headingSmall),
                      const SizedBox(height: AppSpacing.sm),
                      if (riwayat.isEmpty)
                        Text(AppStrings.belumAdaRiwayatSimpanan, style: AppTextStyles.bodyMedium)
                      else
                        ...riwayat.map((r) {
                          final m = r as Map<String, dynamic>;
                          final tanda = m['tipe_transaksi'] == 'setor' ? '+' : '-';
                          return Card(
                            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                            color: AppColors.surface,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.cardSmall),
                              side: BorderSide(color: AppColors.border),
                            ),
                            child: ListTile(
                              title: Text('${AppStrings.jenisSimpananLabel(m['jenis'] as String? ?? '-')} — ${m['tanggal']}',
                                  style: AppTextStyles.bodyMedium),
                              trailing: Text('$tanda${formatRupiah(m['jumlah'])}', style: AppTextStyles.numberSmall),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}
