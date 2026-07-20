import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';
import 'ajukan_pinjaman_screen.dart';
import 'pinjaman_detail_screen.dart';

// Daftar pinjaman aktif milik sendiri — Modul Peningkatan Kapasitas & Saprotan
// (Fase 2.4, docs/PRD-fase2.md §4, FR-SAP10).
class PinjamanSayaScreen extends StatefulWidget {
  const PinjamanSayaScreen({super.key});

  @override
  State<PinjamanSayaScreen> createState() => _PinjamanSayaScreenState();
}

class _PinjamanSayaScreenState extends State<PinjamanSayaScreen> {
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
      final list = await ApiService.getPinjamanSaya();
      if (mounted) setState(() { _list = list; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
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
        title: Text(AppStrings.judulPinjamanSaya,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final submitted = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AjukanPinjamanScreen()));
          if (submitted == true) _load();
        },
        icon: const Icon(Icons.add),
        label: Text(AppStrings.btnAjukanPinjaman),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _error != null
              ? Center(child: Text(_error!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger)))
              : _list.isEmpty
                  ? Center(child: Text(AppStrings.belumAdaPinjaman, style: AppTextStyles.bodyMedium))
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.primary,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.screenH),
                        itemCount: _list.length,
                        itemBuilder: (context, i) {
                          final p = _list[i] as Map<String, dynamic>;
                          final status = p['status'] as String? ?? 'diajukan';
                          return Card(
                            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                            color: AppColors.surface,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.cardSmall),
                              side: BorderSide(color: AppColors.border),
                            ),
                            child: ListTile(
                              title: Text(
                                p['jenis'] == 'saprotan'
                                    ? '${AppStrings.jenisPinjamanSaprotan}: ${(p['item'] as Map<String, dynamic>?)?['nama_item'] ?? '-'}'
                                    : AppStrings.jenisPinjamanModalTunai,
                                style: AppTextStyles.bodyLarge,
                              ),
                              subtitle: Text(formatRupiah(p['nilai_rupiah']), style: AppTextStyles.bodySmall),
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
                                    builder: (_) => PinjamanDetailScreen(pinjamanId: p['id'] as int)));
                                _load();
                              },
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
