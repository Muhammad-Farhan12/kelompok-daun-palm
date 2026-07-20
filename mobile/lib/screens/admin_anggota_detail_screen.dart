import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Read-only — Admin hanya boleh melihat, tidak bisa mengubah data lahan anggota (FR-K06).
class AdminAnggotaDetailScreen extends StatefulWidget {
  final int pemilikId;
  const AdminAnggotaDetailScreen({super.key, required this.pemilikId});

  @override
  State<AdminAnggotaDetailScreen> createState() => _AdminAnggotaDetailScreenState();
}

class _AdminAnggotaDetailScreenState extends State<AdminAnggotaDetailScreen> {
  Map<String, dynamic>? _detail;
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
      final detail = await ApiService.getAnggotaDetail(widget.pemilikId);
      if (mounted) setState(() { _detail = detail; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = AppStrings.errorMuatKoperasi; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(detail?['nama'] ?? AppStrings.judulDetailAnggota,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _error != null
              ? Center(child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger)),
                    const SizedBox(height: AppSpacing.md),
                    ElevatedButton(onPressed: _load, child: Text(AppStrings.btnCobaLagi)),
                  ],
                ))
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
                          color: AppColors.primarySurface,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(color: AppColors.primaryBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppStrings.labelTotalProduksiBulanIni, style: AppTextStyles.labelMedium),
                            const SizedBox(height: AppSpacing.xs),
                            Text('${detail?['total_kg_bulan_ini'] ?? 0} kg', style: AppTextStyles.numberLarge),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sectionGap),
                      Text(AppStrings.headingLahanAnggota, style: AppTextStyles.headingSmall),
                      const SizedBox(height: AppSpacing.sm),
                      ...(((detail?['lahan'] as List<dynamic>?) ?? []).map((l) => Card(
                            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                            color: AppColors.surface,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.cardSmall)),
                            child: ListTile(
                              title: Text('${l['nama']} (${l['kode']})', style: AppTextStyles.bodyLarge),
                              subtitle: Text('${l['luas_ha']} ha · ${l['status_verifikasi']}',
                                  style: AppTextStyles.bodySmall),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('${l['total_kg_bulan_ini']} kg', style: AppTextStyles.numberSmall),
                                  Text(formatRupiah(l['total_nilai_jual_bulan_ini']), style: AppTextStyles.caption),
                                ],
                              ),
                            ),
                          ))),
                      if (((detail?['lahan'] as List<dynamic>?) ?? []).isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Center(
                            child: Text(AppStrings.belumAdaLahan, style: AppTextStyles.bodyMedium),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
