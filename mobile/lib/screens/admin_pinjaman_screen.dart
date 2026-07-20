import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';
import 'admin_pinjaman_detail_screen.dart';

// Daftar pengajuan pinjaman dengan filter status — Modul Peningkatan Kapasitas &
// Saprotan (Fase 2.4, docs/PRD-fase2.md §4, FR-SAP15).
class AdminPinjamanScreen extends StatefulWidget {
  const AdminPinjamanScreen({super.key});

  @override
  State<AdminPinjamanScreen> createState() => _AdminPinjamanScreenState();
}

class _AdminPinjamanScreenState extends State<AdminPinjamanScreen> {
  List<dynamic> _list = [];
  bool _loading = true;
  String? _error;
  String? _statusFilter;
  bool _eksporLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final list = await ApiService.getPinjamanList(status: _statusFilter);
      if (mounted) setState(() { _list = list; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  void _onStatusFilterChanged(String? value) {
    if (value == _statusFilter) return;
    setState(() { _statusFilter = value; });
    _load();
  }

  Future<void> _ekspor() async {
    setState(() { _eksporLoading = true; });
    try {
      final csv = await ApiService.getPinjamanEksporCsv();
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppStrings.btnEksporLaporanPinjaman),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(child: SelectableText(csv, style: AppTextStyles.bodySmall)),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csv));
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(AppStrings.successDisalinKeClipboard)));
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

  Color _statusColor(String status) {
    switch (status) {
      case 'lunas': return AppColors.success;
      case 'macet': return AppColors.danger;
      case 'ditolak': return AppColors.danger;
      case 'disalurkan': return AppColors.info;
      case 'disetujui': return AppColors.info;
      default: return AppColors.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulKelolaPinjaman,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        actions: [
          IconButton(
            icon: _eksporLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnPrimary))
                : const Icon(Icons.file_download),
            tooltip: AppStrings.btnEksporLaporanPinjaman,
            onPressed: _eksporLoading ? null : _ekspor,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            child: Wrap(
              spacing: AppSpacing.sm,
              children: [
                ChoiceChip(
                  label: Text(AppStrings.filterStatusSemua, style: AppTextStyles.labelMedium),
                  selected: _statusFilter == null,
                  selectedColor: AppColors.primarySurface,
                  onSelected: (_) => _onStatusFilterChanged(null),
                ),
                ...AppConstants.statusPinjamanFilterOptions.map((o) => ChoiceChip(
                      label: Text(o.label, style: AppTextStyles.labelMedium),
                      selected: _statusFilter == o.value,
                      selectedColor: AppColors.primarySurface,
                      onSelected: (_) => _onStatusFilterChanged(o.value),
                    )),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _error != null
                    ? Center(child: Text(_error!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger)))
                    : _list.isEmpty
                        ? Center(child: Text(AppStrings.belumAdaPengajuan, style: AppTextStyles.bodyMedium))
                        : RefreshIndicator(
                            onRefresh: _load,
                            color: AppColors.primary,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
                              itemCount: _list.length,
                              itemBuilder: (context, i) {
                                final p = _list[i] as Map<String, dynamic>;
                                final status = p['status'] as String? ?? 'diajukan';
                                final nama = (p['pemilik'] as Map<String, dynamic>?)?['full_name'] as String? ?? '-';
                                return Card(
                                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                                  color: AppColors.surface,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppRadius.cardSmall),
                                    side: BorderSide(color: AppColors.border),
                                  ),
                                  child: ListTile(
                                    title: Text(nama, style: AppTextStyles.bodyLarge),
                                    subtitle: Text(
                                      '${p['jenis'] == 'saprotan' ? AppStrings.jenisPinjamanSaprotan : AppStrings.jenisPinjamanModalTunai} — ${formatRupiah(p['nilai_rupiah'])}',
                                      style: AppTextStyles.bodySmall,
                                    ),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                                      decoration: BoxDecoration(
                                        color: _statusColor(status).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(AppRadius.badge),
                                      ),
                                      child: Text(AppStrings.statusPinjamanLabel(status),
                                          style: AppTextStyles.labelSmall.copyWith(color: _statusColor(status))),
                                    ),
                                    onTap: () async {
                                      await Navigator.push(context, MaterialPageRoute(
                                          builder: (_) => AdminPinjamanDetailScreen(pinjamanId: p['id'] as int)));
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
