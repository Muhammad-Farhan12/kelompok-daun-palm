import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Detail pengajuan pinjaman: estimasi kapasitas bayar, setujui/tolak/salurkan/macet —
// Modul Peningkatan Kapasitas & Saprotan (Fase 2.4, docs/PRD-fase2.md §4, FR-SAP04-09/14).
class AdminPinjamanDetailScreen extends StatefulWidget {
  final int pinjamanId;
  const AdminPinjamanDetailScreen({super.key, required this.pinjamanId});

  @override
  State<AdminPinjamanDetailScreen> createState() => _AdminPinjamanDetailScreenState();
}

class _AdminPinjamanDetailScreenState extends State<AdminPinjamanDetailScreen> {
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
      final data = await ApiService.getPinjamanDetailAdmin(widget.pinjamanId);
      if (mounted) setState(() { _data = data; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openSetujuiDialog() async {
    final cicilanCtrl = TextEditingController(text: '${_data?['jumlah_cicilan'] ?? 1}');
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text((_data?['jenis'] as String?) == 'saprotan' ? AppStrings.btnSetujuiSalurkan : AppStrings.btnSetujui),
          content: TextField(
            controller: cicilanCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: AppStrings.labelJumlahCicilanTahun),
          ),
          actions: [
            TextButton(onPressed: submitting ? null : () => Navigator.pop(dialogContext), child: Text(AppStrings.btnBatal)),
            TextButton(
              onPressed: submitting
                  ? null
                  : () async {
                      final jumlahCicilan = int.tryParse(cicilanCtrl.text);
                      if (jumlahCicilan == null || jumlahCicilan < 1) return;
                      setDialogState(() { submitting = true; });
                      try {
                        await ApiService.setujuiPinjaman(widget.pinjamanId, jumlahCicilan: jumlahCicilan);
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        _showSnack(AppStrings.successPengajuanDiproses);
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

  Future<void> _tolak() async {
    setState(() { _actionLoading = true; });
    try {
      await ApiService.tolakPinjaman(widget.pinjamanId);
      _showSnack(AppStrings.successPengajuanDiproses);
      await _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _actionLoading = false; });
    }
  }

  Future<void> _salurkan() async {
    setState(() { _actionLoading = true; });
    try {
      await ApiService.salurkanPinjaman(widget.pinjamanId);
      _showSnack(AppStrings.successPengajuanDiproses);
      await _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _actionLoading = false; });
    }
  }

  Future<void> _tandaiMacet() async {
    setState(() { _actionLoading = true; });
    try {
      await ApiService.tandaiPinjamanMacet(widget.pinjamanId);
      _showSnack(AppStrings.successPengajuanDiproses);
      await _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _actionLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _data?['status'] as String? ?? 'diajukan';
    final jenis = _data?['jenis'] as String? ?? 'modal_tunai';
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
                          Text((_data?['pemilik'] as Map<String, dynamic>?)?['full_name'] ?? '-', style: AppTextStyles.headingMedium),
                          const SizedBox(height: AppSpacing.xs),
                          Text(AppStrings.statusPinjamanLabel(status), style: AppTextStyles.labelMedium),
                          const Divider(height: AppSpacing.xl2),
                          Text(jenis == 'saprotan'
                              ? '${AppStrings.jenisPinjamanSaprotan}: ${(_data?['item'] as Map<String, dynamic>?)?['nama_item'] ?? '-'} × ${_data?['jumlah_diminta']}'
                              : AppStrings.jenisPinjamanModalTunai, style: AppTextStyles.bodyMedium),
                          const SizedBox(height: AppSpacing.sm),
                          Text(formatRupiah(_data?['nilai_rupiah']), style: AppTextStyles.numberMedium),
                          if (_data?['tujuan'] != null && (_data?['tujuan'] as String).isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(_data!['tujuan'], style: AppTextStyles.bodyMedium),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            '${AppStrings.labelEstimasiKapasitasBayar}: ${formatRupiah(_data?['estimasi_kapasitas_bayar'])}',
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),
                    if ((_data?['cicilan'] as List<dynamic>?)?.isNotEmpty ?? false) ...[
                      Text(AppStrings.headingJadwalCicilan, style: AppTextStyles.headingSmall),
                      const SizedBox(height: AppSpacing.sm),
                      ...(_data!['cicilan'] as List<dynamic>).map((c) {
                        final m = c as Map<String, dynamic>;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Text(
                            'Cicilan ${m['cicilan_ke']} (${m['tahun_buku_jatuh_tempo']}): ${formatRupiah(m['jumlah_wajib'])} — ${AppStrings.statusCicilanLabel(m['status'] as String? ?? '-')}',
                            style: AppTextStyles.bodyMedium,
                          ),
                        );
                      }),
                      const SizedBox(height: AppSpacing.sectionGap),
                    ],
                    if (status == 'diajukan') ...[
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _actionLoading ? null : _openSetujuiDialog,
                          child: Text(jenis == 'saprotan' ? AppStrings.btnSetujuiSalurkan : AppStrings.btnSetujui),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: _actionLoading ? null : _tolak,
                          child: Text(AppStrings.btnTolakPengajuan, style: TextStyle(color: AppColors.danger)),
                        ),
                      ),
                    ],
                    if (status == 'disetujui' && jenis == 'modal_tunai')
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _actionLoading ? null : _salurkan,
                          child: Text(AppStrings.btnSalurkanDana),
                        ),
                      ),
                    if (status == 'disalurkan')
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: _actionLoading ? null : _tandaiMacet,
                          child: Text(AppStrings.btnTandaiMacet, style: TextStyle(color: AppColors.danger)),
                        ),
                      ),
                  ],
                ),
    );
  }
}
