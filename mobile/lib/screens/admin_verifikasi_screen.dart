import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../features/pemilik/widgets/status_verifikasi_badge.dart';
import '../services/api_service.dart';
import 'admin_lahan_detail_screen.dart';

class AdminVerifikasiScreen extends StatefulWidget {
  const AdminVerifikasiScreen({super.key});

  @override
  State<AdminVerifikasiScreen> createState() => _AdminVerifikasiScreenState();
}

class _AdminVerifikasiScreenState extends State<AdminVerifikasiScreen> {
  List<dynamic> _lahanList = [];
  bool _loading = true;
  String _filterStatus = 'semua';

  static const _filters = ['semua', 'pending', 'verified', 'perlu_perbaikan', 'ditolak'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final filter = _filterStatus == 'semua' ? null : {'status': _filterStatus};
      final list = await ApiService.getAdminLahanSertifikat(filter: filter);
      setState(() { _lahanList = list; _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  String _filterLabel(String f) => f == 'semua' ? AppStrings.filterSemua : _statusLabel(f);

  String _statusLabel(String status) {
    switch (status) {
      case 'verified': return AppStrings.badgeStatusVerified;
      case 'ditolak': return AppStrings.badgeStatusDitolak;
      case 'perlu_perbaikan': return AppStrings.badgeStatusPerluPerbaikan;
      default: return AppStrings.badgeStatusPending;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulVerifikasiSertifikat, style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH, vertical: AppSpacing.sm),
            child: SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, i) {
                  final f = _filters[i];
                  final selected = f == _filterStatus;
                  return ChoiceChip(
                    label: Text(_filterLabel(f)),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _filterStatus = f);
                      _load();
                    },
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _lahanList.isEmpty
                    ? Center(child: Text(AppStrings.belumAdaLahan, style: AppTextStyles.bodyMedium))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, 0, AppSpacing.screenH, AppSpacing.xl5),
                          itemCount: _lahanList.length,
                          itemBuilder: (context, i) {
                            final l = _lahanList[i];
                            return Container(
                              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                border: Border.all(color: AppColors.border),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: ListTile(
                                title: Text(l['nama_lahan'] ?? '-', style: AppTextStyles.labelLarge),
                                subtitle: Text(
                                  '${l['nama_user'] ?? '-'} · ${l['jenis_sertifikat'] ?? '-'} · Skor ${l['skor_kelayakan'] ?? 0}/100'
                                  '${(l['jumlah_alert_aktif'] ?? 0) > 0 ? ' · ${l['jumlah_alert_aktif']} alert' : ''}',
                                  style: AppTextStyles.bodySmall,
                                ),
                                trailing: StatusVerifikasiBadge(status: l['status_verifikasi'] ?? 'pending'),
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => AdminLahanDetailScreen(lahanId: l['id'] as int)),
                                  );
                                  await _load();
                                },
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
