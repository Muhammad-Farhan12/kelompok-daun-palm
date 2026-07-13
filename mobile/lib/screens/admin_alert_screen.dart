import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../services/api_service.dart';
import 'admin_lahan_detail_screen.dart';

class AdminAlertScreen extends StatefulWidget {
  const AdminAlertScreen({super.key});

  @override
  State<AdminAlertScreen> createState() => _AdminAlertScreenState();
}

class _AdminAlertScreenState extends State<AdminAlertScreen> {
  List<dynamic> _alerts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final alerts = await ApiService.getAdminLahanAlert();
      setState(() { _alerts = alerts; _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Color _urgensiColor(String urgensi) {
    switch (urgensi) {
      case 'kritis': return AppColors.danger;
      case 'tinggi': return AppColors.warning;
      case 'sedang': return AppColors.info;
      default: return AppColors.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulAlertSertifikat, style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _alerts.isEmpty
              ? Center(child: Text(AppStrings.belumAdaAlert, style: AppTextStyles.bodyMedium))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, AppSpacing.lg, AppSpacing.screenH, AppSpacing.xl5),
                    itemCount: _alerts.length,
                    itemBuilder: (context, i) {
                      final a = _alerts[i];
                      final urgensi = a['tingkat_urgensi'] as String? ?? 'rendah';
                      final lahan = a['lahan'] as Map<String, dynamic>?;
                      return Container(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        padding: const EdgeInsets.all(AppSpacing.listItemPadding),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border(left: BorderSide(color: _urgensiColor(urgensi), width: 4)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(urgensi.toUpperCase(),
                                    style: AppTextStyles.labelSmall.copyWith(color: _urgensiColor(urgensi))),
                                Text(lahan?['nama'] ?? '-', style: AppTextStyles.labelMedium),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(a['pesan'] ?? '-', style: AppTextStyles.bodyMedium),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () async {
                                    final lahanId = a['lahan_id'] as int?;
                                    if (lahanId != null) {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => AdminLahanDetailScreen(lahanId: lahanId)),
                                      );
                                    }
                                  },
                                  child: const Text('Lihat Lahan'),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                TextButton(
                                  onPressed: () async {
                                    await ApiService.tandaiAlertSelesai(a['id'] as int);
                                    await _load();
                                  },
                                  child: Text(AppStrings.btnTandaiSelesai),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
