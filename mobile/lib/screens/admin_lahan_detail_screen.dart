import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../features/pemilik/widgets/status_verifikasi_badge.dart';
import '../services/api_service.dart';

class AdminLahanDetailScreen extends StatefulWidget {
  final int lahanId;
  const AdminLahanDetailScreen({super.key, required this.lahanId});

  @override
  State<AdminLahanDetailScreen> createState() => _AdminLahanDetailScreenState();
}

class _AdminLahanDetailScreenState extends State<AdminLahanDetailScreen> {
  Map<String, dynamic>? _detail;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final detail = await ApiService.getAdminLahanSertifikatDetail(widget.lahanId);
      setState(() { _detail = detail; _loading = false; });
    } catch (e) {
      setState(() { _error = AppStrings.errorUmum; _loading = false; });
    }
  }

  Future<void> _verifikasi(String status) async {
    final catatanCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppStrings.btnVerifikasi),
        content: TextField(
          controller: catatanCtrl,
          maxLines: 3,
          decoration: InputDecoration(hintText: AppStrings.hintCatatanVerifikasi, border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(AppStrings.btnBatal)),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(AppStrings.btnSimpan)),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _saving = true);
    try {
      await ApiService.verifikasiLahan(widget.lahanId, status: status, catatan: catatanCtrl.text.trim());
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(AppStrings.successDataTersimpan)));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _validasiRiwayat(int riwayatId) async {
    try {
      await ApiService.validasiRiwayat(riwayatId);
      await _load();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulDetailVerifikasi, style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : d == null
              ? Center(child: Text(_error ?? AppStrings.errorUmum))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, AppSpacing.lg, AppSpacing.screenH, AppSpacing.xl5),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(d['nama_lahan'] ?? '-', style: AppTextStyles.headingLarge)),
                          StatusVerifikasiBadge(status: d['status_verifikasi'] ?? 'pending'),
                        ],
                      ),
                      Text(d['nama_user'] ?? '-', style: AppTextStyles.bodyMedium),
                      const SizedBox(height: AppSpacing.md),
                      _infoRow(AppStrings.labelSkorKelayakan, '${d['skor_kelayakan'] ?? 0}/100'),
                      _infoRow(AppStrings.labelLuasHa, '${d['luas_ha'] ?? '-'} ha'),
                      _infoRow(AppStrings.labelJenisSertifikat, d['jenis_sertifikat'] ?? '-'),
                      _infoRow(AppStrings.labelNomorSertifikat, d['nomor_sertifikat'] ?? '-'),
                      _infoRow(AppStrings.labelNamaPemilikSertifikat, d['nama_pemilik_sertifikat'] ?? '-'),
                      if (d['nama_cocok'] == false)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text('⚠ Nama pemilik sertifikat tidak cocok dengan akun',
                              style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning)),
                        ),
                      _infoRow(AppStrings.labelPunyaStdb, d['punya_stdb'] == true ? 'Ya' : 'Tidak'),
                      if (d['jenis_sertifikat'] == 'HGU')
                        _infoRow(AppStrings.labelMasaBerlakuSampai, d['masa_berlaku_sampai'] ?? '-'),
                      _infoRow(AppStrings.labelJumlahAlertAktif, '${d['jumlah_alert_aktif'] ?? 0}'),
                      if (d['verifikasi_catatan'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: Text('${AppStrings.labelCatatanAdmin}: ${d['verifikasi_catatan']}',
                              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
                        ),

                      const SizedBox(height: AppSpacing.sectionGap),
                      Text(AppStrings.headingDokumenSertifikat, style: AppTextStyles.headingMedium),
                      const SizedBox(height: AppSpacing.md),
                      if ((d['dokumen'] as List?)?.isEmpty ?? true)
                        Text(AppStrings.belumAdaDokumen, style: AppTextStyles.bodyMedium)
                      else
                        ...(d['dokumen'] as List).map((dok) => Container(
                              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                              padding: const EdgeInsets.all(AppSpacing.listItemPadding),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                border: Border.all(color: AppColors.border),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.description, color: AppColors.primary),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(child: Text(dok['nama_file'] ?? '-', style: AppTextStyles.bodyMedium)),
                                ],
                              ),
                            )),

                      const SizedBox(height: AppSpacing.sectionGap),
                      Text(AppStrings.headingRiwayatKepemilikan, style: AppTextStyles.headingMedium),
                      const SizedBox(height: AppSpacing.md),
                      if ((d['riwayat'] as List?)?.isEmpty ?? true)
                        Text(AppStrings.belumAdaRiwayat, style: AppTextStyles.bodyMedium)
                      else
                        ...(d['riwayat'] as List).map((r) => Container(
                              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                              padding: const EdgeInsets.all(AppSpacing.listItemPadding),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                border: Border.all(color: AppColors.border),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text('${r['pemilik_sebelumnya']} → ${r['pemilik_sekarang']}',
                                        style: AppTextStyles.bodyMedium),
                                  ),
                                  if (r['divalidasi_koperasi'] == true)
                                    Text('Valid', style: AppTextStyles.labelSmall.copyWith(color: AppColors.success))
                                  else
                                    TextButton(
                                      onPressed: () => _validasiRiwayat(r['id'] as int),
                                      child: const Text('Validasi'),
                                    ),
                                ],
                              ),
                            )),

                      const SizedBox(height: AppSpacing.sectionGap),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _saving ? null : () => _verifikasi('ditolak'),
                              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                              child: Text(AppStrings.btnTolak),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _saving ? null : () => _verifikasi('perlu_perbaikan'),
                              style: OutlinedButton.styleFrom(foregroundColor: AppColors.warning),
                              child: Text(AppStrings.btnPerluPerbaikan, textAlign: TextAlign.center),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _saving ? null : () => _verifikasi('verified'),
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                          child: Text(AppStrings.btnVerifikasi, style: AppTextStyles.buttonLarge),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Row(
          children: [
            Expanded(flex: 2, child: Text(label, style: AppTextStyles.labelMedium)),
            Expanded(flex: 3, child: Text(value, style: AppTextStyles.bodyMedium)),
          ],
        ),
      );
}
