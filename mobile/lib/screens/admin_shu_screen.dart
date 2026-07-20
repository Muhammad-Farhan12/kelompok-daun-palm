import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// SHU Final: hitung tutup buku tahunan, review draft, koreksi, sahkan, bayar,
// ekspor — Modul Pemberdayaan Ekonomi & Keuangan (Fase 2.3, docs/PRD-fase2.md §3, FR-E04-E13).
class AdminShuScreen extends StatefulWidget {
  const AdminShuScreen({super.key});

  @override
  State<AdminShuScreen> createState() => _AdminShuScreenState();
}

class _AdminShuScreenState extends State<AdminShuScreen> {
  int _tahunBuku = DateTime.now().year;
  List<dynamic> _shuList = [];
  bool _loading = true;
  String? _error;
  bool _eksporLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final list = await ApiService.getShuList(tahunBuku: _tahunBuku);
      if (mounted) setState(() { _shuList = list; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openHitungDialog() async {
    final biayaCtrl = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(AppStrings.judulHitungShu),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${AppStrings.labelTahunBuku}: $_tahunBuku', style: AppTextStyles.bodyLarge),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: biayaCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: AppStrings.labelBiayaOperasional, prefixText: 'Rp '),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: submitting ? null : () => Navigator.pop(dialogContext), child: Text(AppStrings.btnBatal)),
            TextButton(
              onPressed: submitting
                  ? null
                  : () async {
                      setDialogState(() { submitting = true; });
                      try {
                        await ApiService.hitungShu(
                          tahunBuku: _tahunBuku,
                          biayaOperasional: double.tryParse(biayaCtrl.text),
                        );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        _showSnack(AppStrings.successShuDihitung);
                        _load();
                      } on ApiException catch (e) {
                        if (dialogContext.mounted) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(e.message)));
                        }
                        setDialogState(() { submitting = false; });
                      }
                    },
              child: Text(AppStrings.btnHitungShu),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sahkan() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppStrings.btnSahkanShu),
        content: Text(AppStrings.konfirmasiSahkanShu),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(AppStrings.btnBatal)),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(AppStrings.btnSahkanShu)),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService.sahkanShu(_tahunBuku);
      _showSnack(AppStrings.successShuDisahkan);
      _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    }
  }

  Future<void> _openKoreksiDialog(Map<String, dynamic> row) async {
    final panenCtrl = TextEditingController(text: '${row['shu_dari_panen']}');
    final simpananCtrl = TextEditingController(text: '${row['shu_dari_simpanan']}');
    final catatanCtrl = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(AppStrings.judulKoreksiShu),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: panenCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: AppStrings.labelShuDariPanen),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: simpananCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: AppStrings.labelShuDariSimpanan),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: catatanCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: AppStrings.labelCatatanKoreksi),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: submitting ? null : () => Navigator.pop(dialogContext), child: Text(AppStrings.btnBatal)),
            TextButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (catatanCtrl.text.trim().isEmpty) return;
                      setDialogState(() { submitting = true; });
                      try {
                        await ApiService.koreksiShu(
                          row['id'] as int,
                          shuDariPanen: double.tryParse(panenCtrl.text),
                          shuDariSimpanan: double.tryParse(simpananCtrl.text),
                          catatanKoreksi: catatanCtrl.text.trim(),
                        );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        _showSnack(AppStrings.successShuDikoreksi);
                        _load();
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
        ),
      ),
    );
  }

  Future<void> _tandaiDibayar(int id) async {
    try {
      await ApiService.tandaiShuDibayar(id);
      _showSnack(AppStrings.successShuDibayar);
      _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    }
  }

  Future<void> _ekspor() async {
    setState(() { _eksporLoading = true; });
    try {
      final csv = await ApiService.getShuEksporCsv(_tahunBuku);
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppStrings.btnEksporLaporanShu),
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
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _eksporLoading = false; });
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
    final adaDraft = _shuList.any((r) => (r as Map<String, dynamic>)['status_pembayaran'] == 'draft');
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulShuFinal,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        actions: [
          IconButton(
            icon: _eksporLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnPrimary))
                : const Icon(Icons.file_download),
            tooltip: AppStrings.btnEksporLaporanShu,
            onPressed: _eksporLoading ? null : _ekspor,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () { setState(() { _tahunBuku--; }); _load(); },
                ),
                Text('$_tahunBuku', style: AppTextStyles.headingMedium),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () { setState(() { _tahunBuku++; }); _load(); },
                ),
                const Spacer(),
                ElevatedButton(onPressed: _openHitungDialog, child: Text(AppStrings.btnHitungShu)),
              ],
            ),
          ),
          if (adaDraft)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.warningSurface,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.disclaimerShuDraft, style: AppTextStyles.bodySmall.copyWith(color: AppColors.warning)),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(onPressed: _sahkan, child: Text(AppStrings.btnSahkanShu)),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _error != null
                    ? Center(child: Text(_error!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger)))
                    : _shuList.isEmpty
                        ? Center(child: Text(AppStrings.belumAdaDataShu, style: AppTextStyles.bodyMedium))
                        : ListView.builder(
                            padding: const EdgeInsets.all(AppSpacing.screenH),
                            itemCount: _shuList.length,
                            itemBuilder: (context, i) {
                              final row = _shuList[i] as Map<String, dynamic>;
                              final status = row['status_pembayaran'] as String? ?? 'draft';
                              final nama = (row['pemilik'] as Map<String, dynamic>?)?['full_name'] as String? ?? '-';
                              return Card(
                                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                                color: AppColors.surface,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppRadius.cardSmall),
                                  side: BorderSide(color: AppColors.border),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(child: Text(nama, style: AppTextStyles.bodyLarge)),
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
                                      const SizedBox(height: AppSpacing.xs),
                                      Text('${row['persen_kontribusi_panen']}% panen · ${row['persen_partisipasi_simpanan']}% simpanan',
                                          style: AppTextStyles.bodySmall),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(formatRupiah(row['shu_final_diterima']), style: AppTextStyles.numberMedium),
                                      if (status == 'draft' || status == 'disahkan_rat') ...[
                                        const SizedBox(height: AppSpacing.sm),
                                        Row(
                                          children: [
                                            if (status == 'draft')
                                              TextButton(onPressed: () => _openKoreksiDialog(row), child: Text(AppStrings.btnKoreksiShu)),
                                            if (status == 'disahkan_rat')
                                              TextButton(
                                                onPressed: () => _tandaiDibayar(row['id'] as int),
                                                child: Text(AppStrings.btnTandaiDibayar),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
