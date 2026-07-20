import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../services/api_service.dart';

// Profil keanggotaan Pemilik: nomor anggota, kelas, tanggal bergabung, status
// kontrak — Modul Manajemen Kemitraan Formal (Fase 2.1, docs/PRD-fase2.md §1, FR-M09).
class ProfilKeanggotaanScreen extends StatefulWidget {
  const ProfilKeanggotaanScreen({super.key});

  @override
  State<ProfilKeanggotaanScreen> createState() => _ProfilKeanggotaanScreenState();
}

class _ProfilKeanggotaanScreenState extends State<ProfilKeanggotaanScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;
  bool _actionLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getKeanggotaanSaya();
      if (mounted) setState(() { _data = data; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = AppStrings.belumAdaDataKeanggotaan; _loading = false; });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _setujuiKontrak(int kontrakId) async {
    setState(() { _actionLoading = true; });
    try {
      await ApiService.setujuiKontrakKeanggotaan(kontrakId);
      _showSnack(AppStrings.successKontrakDisetujui);
      await _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _actionLoading = false; });
    }
  }

  Future<void> _tolakKontrak(int kontrakId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppStrings.btnTolakKontrak),
        content: Text(AppStrings.konfirmasiTolakKontrak),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(AppStrings.btnBatal)),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(AppStrings.btnTolakKontrak)),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() { _actionLoading = true; });
    try {
      await ApiService.tolakKontrakKeanggotaan(kontrakId);
      _showSnack(AppStrings.successKontrakDitolak);
      await _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _actionLoading = false; });
    }
  }

  Future<void> _openKontrakDialog() async {
    final kontrak = _data?['kontrak_terbaru'] as Map<String, dynamic>?;
    if (kontrak == null) return;
    final menungguTtd = kontrak['status'] == 'menunggu_ttd';

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppStrings.judulKontrakKeanggotaan),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(kontrak['isi_kontrak_snapshot'] as String? ?? '', style: AppTextStyles.bodyMedium),
          ),
        ),
        actions: menungguTtd
            ? [
                TextButton(
                  onPressed: _actionLoading
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                          _tolakKontrak(kontrak['id'] as int);
                        },
                  child: Text(AppStrings.btnTolakKontrak, style: TextStyle(color: AppColors.danger)),
                ),
                ElevatedButton(
                  onPressed: _actionLoading
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                          _setujuiKontrak(kontrak['id'] as int);
                        },
                  child: Text(AppStrings.btnSayaSetuju),
                ),
              ]
            : [TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(AppStrings.btnBatal))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulProfilKeanggotaan,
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
                      _buildRingkasan(),
                      if ((_data?['kontrak_terbaru'] as Map<String, dynamic>?)?['status'] == 'menunggu_ttd') ...[
                        const SizedBox(height: AppSpacing.lg),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          decoration: BoxDecoration(
                            color: AppColors.warningSurface,
                            border: Border.all(color: AppColors.warningBorder),
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(AppStrings.bannerKontrakMenunggu,
                                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.warning)),
                              const SizedBox(height: AppSpacing.sm),
                              OutlinedButton(
                                onPressed: _openKontrakDialog,
                                child: Text(AppStrings.judulKontrakKeanggotaan),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
    );
  }

  Widget _buildRingkasan() {
    final d = _data!;
    return Container(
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
          _infoRow(AppStrings.labelStatusKeanggotaan, AppStrings.statusKeanggotaanLabel(d['status'] as String? ?? '-')),
          _infoRow(AppStrings.labelNomorAnggota, d['nomor_anggota'] != null ? '${d['nomor_anggota']}' : '-'),
          _infoRow(AppStrings.labelKelasAnggota, AppStrings.kelasAnggotaLabel(d['kelas_anggota'] as String? ?? '-')),
          _infoRow(AppStrings.labelTanggalBergabung, d['tanggal_bergabung'] != null ? '${d['tanggal_bergabung']}' : '-'),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: AppTextStyles.labelMedium)),
          Expanded(flex: 3, child: Text(value, style: AppTextStyles.bodyLarge)),
        ],
      ),
    );
  }
}
