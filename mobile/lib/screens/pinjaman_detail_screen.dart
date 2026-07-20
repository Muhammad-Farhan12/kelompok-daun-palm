import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Detail pinjaman sendiri: jadwal cicilan, riwayat bayar mandiri, tombol bayar
// cicilan sukarela — Modul Peningkatan Kapasitas & Saprotan (Fase 2.4, FR-SAP10/16-18).
class PinjamanDetailScreen extends StatefulWidget {
  final int pinjamanId;
  const PinjamanDetailScreen({super.key, required this.pinjamanId});

  @override
  State<PinjamanDetailScreen> createState() => _PinjamanDetailScreenState();
}

class _PinjamanDetailScreenState extends State<PinjamanDetailScreen> {
  Map<String, dynamic>? _data;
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
      final data = await ApiService.getPinjamanDetailSaya(widget.pinjamanId);
      if (mounted) setState(() { _data = data; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  double get _sisaPokok {
    final cicilan = (_data?['cicilan'] as List<dynamic>?) ?? [];
    double sisa = 0;
    for (final c in cicilan) {
      final m = c as Map<String, dynamic>;
      sisa += ((m['jumlah_wajib'] as num?)?.toDouble() ?? 0) - ((m['jumlah_terpotong'] as num?)?.toDouble() ?? 0);
    }
    return sisa;
  }

  Future<void> _openBayarMandiriDialog() async {
    final jumlahCtrl = TextEditingController();
    DateTime tanggal = DateTime.now();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(AppStrings.judulBayarCicilanMandiri),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${AppStrings.labelSisaPokok}: ${formatRupiah(_sisaPokok)}', style: AppTextStyles.bodyMedium),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: jumlahCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: AppStrings.labelJumlahSimpanan, prefixText: 'Rp '),
                ),
                const SizedBox(height: AppSpacing.md),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: dialogContext, initialDate: tanggal, firstDate: DateTime(2020), lastDate: DateTime.now(),
                    );
                    if (picked != null) setDialogState(() { tanggal = picked; });
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: AppStrings.labelTanggal),
                    child: Text('${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}'),
                  ),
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
                      final jumlah = double.tryParse(jumlahCtrl.text);
                      if (jumlah == null || jumlah <= 0) return;
                      setDialogState(() { submitting = true; });
                      try {
                        await ApiService.bayarCicilanMandiri(
                          widget.pinjamanId,
                          jumlah: jumlah,
                          tanggal: '${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}',
                        );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        _showSnack(AppStrings.successBayarMandiriDicatat);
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = _data?['status'] as String? ?? 'diajukan';
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulDetailPinjaman,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _error != null
              ? Center(child: Text(_error!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger)))
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.screenH),
                  children: [
                    Container(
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
                          Text(AppStrings.statusPinjamanLabel(status), style: AppTextStyles.headingSmall),
                          const Divider(height: AppSpacing.xl2),
                          Text(formatRupiah(_data?['nilai_rupiah']), style: AppTextStyles.numberMedium),
                          const SizedBox(height: AppSpacing.sm),
                          Text('${AppStrings.labelSisaPokok}: ${formatRupiah(_sisaPokok)}', style: AppTextStyles.bodyMedium),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),
                    Text(AppStrings.headingJadwalCicilan, style: AppTextStyles.headingSmall),
                    const SizedBox(height: AppSpacing.sm),
                    ..._buildCicilan(),
                    const SizedBox(height: AppSpacing.sectionGap),
                    Text(AppStrings.headingRiwayatBayarMandiri, style: AppTextStyles.headingSmall),
                    const SizedBox(height: AppSpacing.sm),
                    ..._buildRiwayatMandiri(),
                    if (status == 'disalurkan') ...[
                      const SizedBox(height: AppSpacing.sectionGap),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _openBayarMandiriDialog,
                          child: Text(AppStrings.btnBayarCicilanMandiri),
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }

  List<Widget> _buildCicilan() {
    final cicilan = (_data?['cicilan'] as List<dynamic>?) ?? [];
    if (cicilan.isEmpty) return [Text(AppStrings.belumAdaKontrak, style: AppTextStyles.bodyMedium)];
    return cicilan.map((c) {
      final m = c as Map<String, dynamic>;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Text(
          'Cicilan ${m['cicilan_ke']} (${m['tahun_buku_jatuh_tempo']}): ${formatRupiah(m['jumlah_wajib'])} — ${AppStrings.statusCicilanLabel(m['status'] as String? ?? '-')}',
          style: AppTextStyles.bodyMedium,
        ),
      );
    }).toList();
  }

  List<Widget> _buildRiwayatMandiri() {
    final riwayat = (_data?['pembayaran_mandiri'] as List<dynamic>?) ?? [];
    if (riwayat.isEmpty) return [Text(AppStrings.belumAdaRiwayatSimpanan, style: AppTextStyles.bodyMedium)];
    return riwayat.map((r) {
      final m = r as Map<String, dynamic>;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Text('${m['tanggal']} — ${formatRupiah(m['jumlah'])}', style: AppTextStyles.bodyMedium),
      );
    }).toList();
  }
}
