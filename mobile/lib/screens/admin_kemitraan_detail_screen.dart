import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../services/api_service.dart';

// Detail 1 calon/anggota: lahan, riwayat kontrak, aksi setujui/ubah status —
// Modul Manajemen Kemitraan Formal (Fase 2.1, docs/PRD-fase2.md §1, FR-M03/M07/M10).
class AdminKemitraanDetailScreen extends StatefulWidget {
  final int pemilikId;
  const AdminKemitraanDetailScreen({super.key, required this.pemilikId});

  @override
  State<AdminKemitraanDetailScreen> createState() => _AdminKemitraanDetailScreenState();
}

class _AdminKemitraanDetailScreenState extends State<AdminKemitraanDetailScreen> {
  Map<String, dynamic>? _detail;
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
      final detail = await ApiService.getKemitraanDetail(widget.pemilikId);
      if (mounted) setState(() { _detail = detail; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = AppStrings.errorMuatKemitraan; _loading = false; });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _setujuiPendaftaran() async {
    setState(() { _actionLoading = true; });
    try {
      await ApiService.setujuiKemitraan(widget.pemilikId);
      _showSnack(AppStrings.successPendaftaranDisetujui);
      await _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _actionLoading = false; });
    }
  }

  Future<void> _openUbahStatusDialog() async {
    final keanggotaan = _detail!;
    String status = keanggotaan['status'] as String? ?? 'pending';
    String kelasAnggota = keanggotaan['kelas_anggota'] as String? ?? 'biasa';
    final alasanCtrl = TextEditingController(text: keanggotaan['alasan_keluar'] as String? ?? '');
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final perluAlasan = status == 'nonaktif' || status == 'keluar';
          return AlertDialog(
            title: Text(AppStrings.judulUbahStatus),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: InputDecoration(labelText: AppStrings.labelStatusKeanggotaan),
                    items: AppConstants.statusKeanggotaanFilterOptions
                        .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label)))
                        .toList(),
                    onChanged: (v) => setDialogState(() { status = v ?? status; }),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: kelasAnggota,
                    decoration: InputDecoration(labelText: AppStrings.labelKelasAnggota),
                    items: AppConstants.kelasAnggotaOptions
                        .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label)))
                        .toList(),
                    onChanged: (v) => setDialogState(() { kelasAnggota = v ?? kelasAnggota; }),
                  ),
                  if (perluAlasan) ...[
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: alasanCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(labelText: AppStrings.labelAlasan),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: submitting ? null : () => Navigator.pop(dialogContext),
                child: Text(AppStrings.btnBatal),
              ),
              TextButton(
                onPressed: submitting
                    ? null
                    : () async {
                        if (perluAlasan && alasanCtrl.text.trim().isEmpty) {
                          ScaffoldMessenger.of(dialogContext)
                              .showSnackBar(SnackBar(content: Text(AppStrings.errorAlasanWajib)));
                          return;
                        }
                        setDialogState(() { submitting = true; });
                        try {
                          await ApiService.ubahStatusKemitraan(
                            widget.pemilikId,
                            status: status,
                            kelasAnggota: kelasAnggota,
                            alasanKeluar: perluAlasan ? alasanCtrl.text.trim() : null,
                          );
                          if (dialogContext.mounted) Navigator.pop(dialogContext);
                          _showSnack(AppStrings.successStatusDiubah);
                          await _load();
                        } on ApiException catch (e) {
                          if (dialogContext.mounted) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(e.message)));
                          }
                          setDialogState(() { submitting = false; });
                        }
                      },
                child: Text(AppStrings.btnSimpan),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulDetailKemitraan,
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
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.screenH),
                  children: [
                    _buildRingkasan(),
                    const SizedBox(height: AppSpacing.sectionGap),
                    _buildLahan(),
                    const SizedBox(height: AppSpacing.sectionGap),
                    _buildKontrak(),
                    const SizedBox(height: AppSpacing.sectionGap),
                    if ((_detail?['status'] as String?) == 'pending')
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _actionLoading ? null : _setujuiPendaftaran,
                          icon: const Icon(Icons.check_circle_outline),
                          label: Text(AppStrings.btnSetujuiPendaftaran),
                        ),
                      ),
                    if ((_detail?['status'] as String?) != 'pending')
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton.icon(
                          onPressed: _actionLoading ? null : _openUbahStatusDialog,
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(AppStrings.btnUbahStatus),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
    );
  }

  Widget _buildRingkasan() {
    final d = _detail!;
    final pemilik = d['pemilik'] as Map<String, dynamic>?;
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
          Text(pemilik?['full_name'] ?? '-', style: AppTextStyles.headingMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(pemilik?['username'] ?? '-', style: AppTextStyles.bodySmall),
          const Divider(height: AppSpacing.xl2),
          _infoRow(AppStrings.labelStatusKeanggotaan, AppStrings.statusKeanggotaanLabel(d['status'] as String? ?? '-')),
          _infoRow(AppStrings.labelKelasAnggota, AppStrings.kelasAnggotaLabel(d['kelas_anggota'] as String? ?? '-')),
          if (d['nomor_anggota'] != null) _infoRow(AppStrings.labelNomorAnggota, '${d['nomor_anggota']}'),
          if (d['tanggal_bergabung'] != null) _infoRow(AppStrings.labelTanggalBergabung, '${d['tanggal_bergabung']}'),
          if (d['alasan_keluar'] != null && (d['alasan_keluar'] as String).isNotEmpty)
            _infoRow(AppStrings.labelAlasan, d['alasan_keluar'] as String),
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

  Widget _buildLahan() {
    final lahan = (_detail?['lahan'] as List<dynamic>?) ?? [];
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
          Text(AppStrings.headingLahanMilik, style: AppTextStyles.headingSmall),
          const SizedBox(height: AppSpacing.sm),
          if (lahan.isEmpty)
            Text(AppStrings.belumAdaLahan, style: AppTextStyles.bodyMedium)
          else
            ...lahan.map((l) {
              final m = l as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text('${m['nama']} (${m['kode']}) — ${m['luas_ha']} ha', style: AppTextStyles.bodyMedium),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildKontrak() {
    final kontrak = (_detail?['kontrak'] as List<dynamic>?) ?? [];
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
          Text(AppStrings.headingRiwayatKontrak, style: AppTextStyles.headingSmall),
          const SizedBox(height: AppSpacing.sm),
          if (kontrak.isEmpty)
            Text(AppStrings.belumAdaKontrak, style: AppTextStyles.bodyMedium)
          else
            ...kontrak.map((k) {
              final m = k as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  '${m['versi_template']} — ${AppStrings.statusKontrakLabel(m['status'] as String? ?? '-')}',
                  style: AppTextStyles.bodyMedium,
                ),
              );
            }),
        ],
      ),
    );
  }
}
