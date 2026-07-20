import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Detail invoice PT: rincian per anggota, generate PDF, tandai terkirim, catat
// pembayaran, batalkan — Modul Distribusi & Penjualan ke PT (Fase 2.2, FR-D05-D09).
class AdminInvoiceDetailScreen extends StatefulWidget {
  final int invoiceId;
  const AdminInvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  State<AdminInvoiceDetailScreen> createState() => _AdminInvoiceDetailScreenState();
}

class _AdminInvoiceDetailScreenState extends State<AdminInvoiceDetailScreen> {
  Map<String, dynamic>? _invoice;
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
      final data = await ApiService.getInvoiceDetail(widget.invoiceId);
      if (mounted) setState(() { _invoice = data; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = AppStrings.errorMuatDistribusi; _loading = false; });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _generatePdf() async {
    setState(() { _actionLoading = true; });
    try {
      await ApiService.generateInvoicePdf(widget.invoiceId);
      _showSnack(AppStrings.successPdfDibuat);
      await _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _actionLoading = false; });
    }
  }

  void _lihatTautanPdf() {
    final url = _invoice?['signed_url'] as String?;
    if (url == null) return;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppStrings.btnLihatPdf),
        content: SelectableText(url, style: AppTextStyles.bodySmall),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: Text(AppStrings.btnSalinKeClipboard),
          ),
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(AppStrings.btnBatal)),
        ],
      ),
    );
  }

  Future<void> _tandaiTerkirim() async {
    setState(() { _actionLoading = true; });
    try {
      await ApiService.tandaiInvoiceTerkirim(widget.invoiceId);
      _showSnack(AppStrings.successInvoiceTerkirim);
      await _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _actionLoading = false; });
    }
  }

  Future<void> _batalkan() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppStrings.btnBatalkanInvoice),
        content: Text(AppStrings.konfirmasiBatalkanInvoice),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(AppStrings.btnBatal)),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(AppStrings.btnBatalkanInvoice)),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() { _actionLoading = true; });
    try {
      await ApiService.batalkanInvoice(widget.invoiceId);
      _showSnack(AppStrings.successInvoiceDibatalkan);
      await _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _actionLoading = false; });
    }
  }

  Future<void> _openCatatPembayaranDialog() async {
    final jumlahCtrl = TextEditingController();
    final metodeCtrl = TextEditingController();
    DateTime tanggal = DateTime.now();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(AppStrings.judulCatatPembayaran),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: jumlahCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: AppStrings.labelJumlahDibayar, prefixText: 'Rp '),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: metodeCtrl,
                  decoration: InputDecoration(labelText: AppStrings.labelMetodePembayaran),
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
                    decoration: InputDecoration(labelText: AppStrings.labelTanggalBayar),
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
                        await ApiService.catatPembayaranPt(
                          widget.invoiceId,
                          jumlahDibayar: jumlah,
                          tanggalBayar: '${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}',
                          metode: metodeCtrl.text.trim().isEmpty ? null : metodeCtrl.text.trim(),
                        );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        _showSnack(AppStrings.successPembayaranDicatat);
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

  Color _statusColor(String status) {
    switch (status) {
      case 'lunas': return AppColors.success;
      case 'dibayar_sebagian': return AppColors.warning;
      case 'dibatalkan': return AppColors.danger;
      case 'terkirim': return AppColors.info;
      default: return AppColors.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _invoice?['status'] as String? ?? 'draft';
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulDetailInvoice,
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text('${_invoice?['nomor_invoice']}', style: AppTextStyles.headingMedium),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                                decoration: BoxDecoration(
                                  color: _statusColor(status).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(AppRadius.badge),
                                ),
                                child: Text(AppStrings.statusInvoiceLabel(status),
                                    style: AppTextStyles.labelSmall.copyWith(color: _statusColor(status))),
                              ),
                            ],
                          ),
                          const Divider(height: AppSpacing.xl2),
                          Text('${_invoice?['periode_mulai']} s/d ${_invoice?['periode_selesai']}', style: AppTextStyles.bodyMedium),
                          const SizedBox(height: AppSpacing.sm),
                          Text('${_invoice?['total_berat_kg']} kg', style: AppTextStyles.bodyMedium),
                          const SizedBox(height: AppSpacing.sm),
                          Text('${AppStrings.labelTotalTagihan}: ${formatRupiah(_invoice?['total_tagihan'])}',
                              style: AppTextStyles.numberMedium),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),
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
                          Text(AppStrings.headingRincianInvoice, style: AppTextStyles.headingSmall),
                          const SizedBox(height: AppSpacing.sm),
                          ..._buildRincian(),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),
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
                          Text(AppStrings.headingRiwayatPembayaranPt, style: AppTextStyles.headingSmall),
                          const SizedBox(height: AppSpacing.sm),
                          ..._buildPembayaran(),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),
                    _buildActions(status),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
    );
  }

  List<Widget> _buildRincian() {
    final detail = (_invoice?['detail'] as List<dynamic>?) ?? [];
    if (detail.isEmpty) return [Text(AppStrings.belumAdaAnggota, style: AppTextStyles.bodyMedium)];

    final grouped = <String, double>{};
    for (final d in detail) {
      final m = d as Map<String, dynamic>;
      final nama = (m['pemilik'] as Map<String, dynamic>?)?['full_name'] as String? ?? '-';
      grouped[nama] = (grouped[nama] ?? 0) + ((m['berat_bersih_kg'] as num?)?.toDouble() ?? 0);
    }
    return grouped.entries
        .map((e) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text('${e.key} — ${e.value.toStringAsFixed(2)} kg', style: AppTextStyles.bodyMedium),
            ))
        .toList();
  }

  List<Widget> _buildPembayaran() {
    final pembayaran = (_invoice?['pembayaran'] as List<dynamic>?) ?? [];
    if (pembayaran.isEmpty) return [Text(AppStrings.belumAdaPembayaran, style: AppTextStyles.bodyMedium)];
    return pembayaran.map((p) {
      final m = p as Map<String, dynamic>;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Text(
          '${m['tanggal_bayar']} — ${formatRupiah(m['jumlah_dibayar'])} (${m['metode'] ?? '-'})',
          style: AppTextStyles.bodyMedium,
        ),
      );
    }).toList();
  }

  Widget _buildActions(String status) {
    final buttons = <Widget>[];
    if (status == 'draft') {
      buttons.add(OutlinedButton.icon(
        onPressed: _actionLoading ? null : _generatePdf,
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: Text(AppStrings.btnGeneratePdf),
      ));
    }
    if (_invoice?['signed_url'] != null) {
      buttons.add(OutlinedButton.icon(
        onPressed: _lihatTautanPdf,
        icon: const Icon(Icons.link),
        label: Text(AppStrings.btnLihatPdf),
      ));
    }
    if (status == 'draft') {
      buttons.add(ElevatedButton.icon(
        onPressed: _actionLoading ? null : _tandaiTerkirim,
        icon: const Icon(Icons.send_outlined),
        label: Text(AppStrings.btnTandaiTerkirim),
      ));
      buttons.add(TextButton.icon(
        onPressed: _actionLoading ? null : _batalkan,
        icon: Icon(Icons.cancel_outlined, color: AppColors.danger),
        label: Text(AppStrings.btnBatalkanInvoice, style: TextStyle(color: AppColors.danger)),
      ));
    }
    if (status == 'terkirim' || status == 'dibayar_sebagian') {
      buttons.add(ElevatedButton.icon(
        onPressed: _actionLoading ? null : _openCatatPembayaranDialog,
        icon: const Icon(Icons.payments_outlined),
        label: Text(AppStrings.btnCatatPembayaran),
      ));
    }
    return Column(
      children: buttons
          .map((b) => Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: SizedBox(width: double.infinity, child: b)))
          .toList(),
    );
  }
}
