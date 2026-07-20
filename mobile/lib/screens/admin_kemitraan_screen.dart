import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../services/api_service.dart';
import 'admin_kemitraan_detail_screen.dart';

// Daftar calon/anggota koperasi dengan filter status & pencarian nama —
// Modul Manajemen Kemitraan Formal (Fase 2.1, docs/PRD-fase2.md §1, FR-M02).
class AdminKemitraanScreen extends StatefulWidget {
  const AdminKemitraanScreen({super.key});

  @override
  State<AdminKemitraanScreen> createState() => _AdminKemitraanScreenState();
}

class _AdminKemitraanScreenState extends State<AdminKemitraanScreen> {
  List<dynamic> _list = [];
  bool _loading = true;
  String? _error;
  String? _statusFilter;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final list = await ApiService.getKemitraanList(
        status: _statusFilter,
        search: _searchCtrl.text.trim(),
      );
      if (mounted) setState(() { _list = list; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = AppStrings.errorMuatKemitraan; _loading = false; });
    }
  }

  void _onStatusFilterChanged(String? value) {
    if (value == _statusFilter) return;
    setState(() { _statusFilter = value; });
    _load();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'aktif': return AppColors.success;
      case 'nonaktif': return AppColors.warning;
      case 'keluar': return AppColors.danger;
      default: return AppColors.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulKelolaKemitraan,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchCtrl,
                  style: AppTextStyles.bodyLarge,
                  decoration: InputDecoration(
                    hintText: AppStrings.hintCariNamaAnggota,
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input)),
                    isDense: true,
                  ),
                  onSubmitted: (_) => _load(),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    ChoiceChip(
                      label: Text(AppStrings.filterStatusSemua, style: AppTextStyles.labelMedium),
                      selected: _statusFilter == null,
                      selectedColor: AppColors.primarySurface,
                      onSelected: (_) => _onStatusFilterChanged(null),
                    ),
                    ...AppConstants.statusKeanggotaanFilterOptions.map((o) => ChoiceChip(
                          label: Text(o.label, style: AppTextStyles.labelMedium),
                          selected: _statusFilter == o.value,
                          selectedColor: AppColors.primarySurface,
                          onSelected: (_) => _onStatusFilterChanged(o.value),
                        )),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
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
                        ? Center(child: Text(AppStrings.belumAdaAnggota, style: AppTextStyles.bodyMedium))
                        : RefreshIndicator(
                            onRefresh: _load,
                            color: AppColors.primary,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
                              itemCount: _list.length,
                              itemBuilder: (context, i) {
                                final k = _list[i] as Map<String, dynamic>;
                                final pemilik = k['pemilik'] as Map<String, dynamic>?;
                                final status = k['status'] as String? ?? 'pending';
                                return Card(
                                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                                  color: AppColors.surface,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppRadius.cardSmall),
                                    side: BorderSide(color: AppColors.border),
                                  ),
                                  child: ListTile(
                                    title: Text(pemilik?['full_name'] ?? '-',
                                        style: AppTextStyles.bodyLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                                    subtitle: Text(
                                      k['nomor_anggota'] != null
                                          ? '${k['nomor_anggota']}'
                                          : pemilik?['username'] ?? '-',
                                      style: AppTextStyles.bodySmall,
                                    ),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                                      decoration: BoxDecoration(
                                        color: _statusColor(status).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(AppRadius.badge),
                                      ),
                                      child: Text(
                                        AppStrings.statusKeanggotaanLabel(status),
                                        style: AppTextStyles.labelSmall.copyWith(color: _statusColor(status)),
                                      ),
                                    ),
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => AdminKemitraanDetailScreen(
                                            pemilikId: k['pemilik_id'] as int,
                                          ),
                                        ),
                                      );
                                      _load();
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
