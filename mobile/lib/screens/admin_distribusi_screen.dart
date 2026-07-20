import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';
import 'admin_buat_invoice_screen.dart';
import 'admin_invoice_detail_screen.dart';

// Daftar invoice ke PT + rekonsiliasi + ekspor — Modul Distribusi & Penjualan ke PT
// (Fase 2.2, docs/PRD-fase2.md §2, FR-D01-D13).
class AdminDistribusiScreen extends StatefulWidget {
  const AdminDistribusiScreen({super.key});

  @override
  State<AdminDistribusiScreen> createState() => _AdminDistribusiScreenState();
}

class _AdminDistribusiScreenState extends State<AdminDistribusiScreen> {
  List<dynamic> _invoiceList = [];
  Map<String, dynamic>? _rekonsiliasi;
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
      final results = await Future.wait([
        ApiService.getInvoiceList(),
        ApiService.getRekonsiliasi(),
      ]);
      if (mounted) {
        setState(() {
          _invoiceList = results[0] as List<dynamic>;
          _rekonsiliasi = results[1] as Map<String, dynamic>;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = AppStrings.errorMuatDistribusi; _loading = false; });
    }
  }

  Future<void> _ekspor() async {
    setState(() { _eksporLoading = true; });
    try {
      final csv = await ApiService.getDistribusiEksporCsv();
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppStrings.btnEksporLaporanInvoice),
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
      case 'dibayar_sebagian': return AppColors.warning;
      case 'dibatalkan': return AppColors.danger;
      case 'terkirim': return AppColors.info;
      default: return AppColors.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulDistribusiPt,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        actions: [
          IconButton(
            icon: _eksporLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnPrimary))
                : const Icon(Icons.file_download),
            tooltip: AppStrings.btnEksporLaporanInvoice,
            onPressed: _eksporLoading ? null : _ekspor,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminBuatInvoiceScreen()));
          if (created == true) _load();
        },
        icon: const Icon(Icons.add),
        label: Text(AppStrings.btnBuatInvoice),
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
                      if (_rekonsiliasi != null) _buildRekonsiliasi(),
                      const SizedBox(height: AppSpacing.sectionGap),
                      Text(AppStrings.judulDistribusiPt, style: AppTextStyles.headingSmall),
                      const SizedBox(height: AppSpacing.sm),
                      if (_invoiceList.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Center(child: Text(AppStrings.belumAdaInvoice, style: AppTextStyles.bodyMedium)),
                        )
                      else
                        ..._invoiceList.map((inv) {
                          final m = inv as Map<String, dynamic>;
                          final status = m['status'] as String? ?? 'draft';
                          return Card(
                            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                            color: AppColors.surface,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.cardSmall),
                              side: BorderSide(color: AppColors.border),
                            ),
                            child: ListTile(
                              title: Text('${m['nomor_invoice']}', style: AppTextStyles.bodyLarge),
                              subtitle: Text('${m['periode_mulai']} s/d ${m['periode_selesai']}', style: AppTextStyles.bodySmall),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                                decoration: BoxDecoration(
                                  color: _statusColor(status).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(AppRadius.badge),
                                ),
                                child: Text(AppStrings.statusInvoiceLabel(status),
                                    style: AppTextStyles.labelSmall.copyWith(color: _statusColor(status))),
                              ),
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(
                                    builder: (_) => AdminInvoiceDetailScreen(invoiceId: m['id'] as int)));
                                _load();
                              },
                            ),
                          );
                        }),
                      const SizedBox(height: AppSpacing.xl4),
                    ],
                  ),
                ),
    );
  }

  Widget _buildRekonsiliasi() {
    final r = _rekonsiliasi!;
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
          Text('${AppStrings.judulRekonsiliasi} ${r['tahun']}', style: AppTextStyles.headingSmall),
          const SizedBox(height: AppSpacing.sm),
          _row(AppStrings.labelTotalNilaiJualPemilik, formatRupiah(r['total_nilai_jual_pemilik'])),
          _row(AppStrings.labelTotalTagihanPt, formatRupiah(r['total_tagihan_pt'])),
          _row(AppStrings.labelMarginKolektif, formatRupiah(r['margin_kolektif'])),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTextStyles.bodyMedium),
            Text(value, style: AppTextStyles.numberSmall),
          ],
        ),
      );
}
