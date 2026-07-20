import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Laporan SHU final sendiri, semua tahun buku — Modul Pemberdayaan Ekonomi &
// Keuangan (Fase 2.3, docs/PRD-fase2.md §3, FR-E11).
class ShuSayaScreen extends StatefulWidget {
  const ShuSayaScreen({super.key});

  @override
  State<ShuSayaScreen> createState() => _ShuSayaScreenState();
}

class _ShuSayaScreenState extends State<ShuSayaScreen> {
  List<dynamic> _list = [];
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
      final list = await ApiService.getShuSaya();
      if (mounted) setState(() { _list = list; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'dibayar': return AppColors.success;
      case 'disahkan_rat': return AppColors.info;
      default: return AppColors.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulShuSaya,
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
              : _list.isEmpty
                  ? Center(child: Text(AppStrings.belumAdaRiwayatShu, style: AppTextStyles.bodyMedium))
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.primary,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.screenH),
                        itemCount: _list.length,
                        itemBuilder: (context, i) {
                          final row = _list[i] as Map<String, dynamic>;
                          final status = row['status_pembayaran'] as String? ?? 'draft';
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: AppSpacing.md),
                            padding: const EdgeInsets.all(AppSpacing.cardPadding),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              border: Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.circular(AppRadius.card),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('${AppStrings.labelTahunBuku} ${row['tahun_buku']}', style: AppTextStyles.headingSmall),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                                      decoration: BoxDecoration(
                                        color: _statusColor(status).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(AppRadius.badge),
                                      ),
                                      child: Text(AppStrings.statusShuLabel(status),
                                          style: AppTextStyles.labelSmall.copyWith(color: _statusColor(status))),
                                    ),
                                  ],
                                ),
                                if (status == 'draft') ...[
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(AppStrings.disclaimerShuDraft,
                                      style: AppTextStyles.caption.copyWith(color: AppColors.warning)),
                                ],
                                const Divider(height: AppSpacing.xl2),
                                _row(AppStrings.labelShuDariPanen, formatRupiah(row['shu_dari_panen'])),
                                _row(AppStrings.labelShuDariSimpanan, formatRupiah(row['shu_dari_simpanan'])),
                                if ((row['potongan_cicilan_pinjaman'] as num? ?? 0) > 0)
                                  _row(AppStrings.labelPotonganCicilan, '-${formatRupiah(row['potongan_cicilan_pinjaman'])}'),
                                const Divider(height: AppSpacing.xl2),
                                _row(AppStrings.labelShuBersihDiterima, formatRupiah(row['shu_final_diterima']), bold: true),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTextStyles.bodyMedium),
            Text(value, style: bold ? AppTextStyles.numberMedium : AppTextStyles.numberSmall),
          ],
        ),
      );
}
