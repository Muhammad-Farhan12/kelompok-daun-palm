import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Form buat invoice draft dari sesi panen belum ditagih — Modul Distribusi & Penjualan
// ke PT (Fase 2.2, docs/PRD-fase2.md §2, FR-D01/D02/D03/D04).
class AdminBuatInvoiceScreen extends StatefulWidget {
  const AdminBuatInvoiceScreen({super.key});

  @override
  State<AdminBuatInvoiceScreen> createState() => _AdminBuatInvoiceScreenState();
}

class _AdminBuatInvoiceScreenState extends State<AdminBuatInvoiceScreen> {
  DateTime _periodeMulai = DateTime.now().subtract(const Duration(days: 14));
  DateTime _periodeSelesai = DateTime.now();
  Map<String, dynamic>? _hasil;
  bool _loadingSesi = false;
  bool _submitting = false;
  final _hargaCtrl = TextEditingController();

  @override
  void dispose() {
    _hargaCtrl.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate(bool isMulai) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isMulai ? _periodeMulai : _periodeSelesai,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      if (isMulai) {
        _periodeMulai = picked;
      } else {
        _periodeSelesai = picked;
      }
    });
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _muatSesi() async {
    setState(() { _loadingSesi = true; _hasil = null; });
    try {
      final hasil = await ApiService.getSesiBelumDitagih(start: _fmt(_periodeMulai), end: _fmt(_periodeSelesai));
      if (mounted) {
        setState(() {
          _hasil = hasil;
          _hargaCtrl.text = '${hasil['harga_dasar_rata_rata'] ?? 0}';
          _loadingSesi = false;
        });
      }
    } on ApiException catch (e) {
      _showSnack(e.message);
      if (mounted) setState(() { _loadingSesi = false; });
    }
  }

  Future<void> _submit() async {
    final sesiList = (_hasil?['sesi'] as List<dynamic>?) ?? [];
    if (sesiList.isEmpty) return;
    final harga = double.tryParse(_hargaCtrl.text);
    if (harga == null || harga <= 0) return _showSnack('Isi harga per kg yang valid');

    setState(() { _submitting = true; });
    try {
      await ApiService.buatInvoice(
        periodeMulai: _fmt(_periodeMulai),
        periodeSelesai: _fmt(_periodeSelesai),
        hargaPerKg: harga,
        sesiIds: sesiList.map((s) => (s as Map<String, dynamic>)['id'] as int).toList(),
      );
      _showSnack(AppStrings.successInvoiceDibuat);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _submitting = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesiList = (_hasil?['sesi'] as List<dynamic>?) ?? [];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulBuatInvoice,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenH),
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pickDate(true),
                  child: Text('${AppStrings.labelPeriodeMulai}: ${_fmt(_periodeMulai)}'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pickDate(false),
                  child: Text('${AppStrings.labelPeriodeSelesai}: ${_fmt(_periodeSelesai)}'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loadingSesi ? null : _muatSesi,
              child: _loadingSesi
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(AppStrings.btnMuatSesi),
            ),
          ),
          if (_hasil != null) ...[
            const SizedBox(height: AppSpacing.sectionGap),
            if (sesiList.isEmpty)
              Center(child: Text(AppStrings.belumAdaSesiSiapTagih, style: AppTextStyles.bodyMedium))
            else ...[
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
                    Text('${sesiList.length} sesi panen', style: AppTextStyles.headingSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${AppStrings.labelTotalBeratSiapTagih}: ${_hasil?['total_berat_kg']} kg',
                      style: AppTextStyles.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _hargaCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: AppStrings.labelHargaPerKgFinal,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input)),
                        prefixText: 'Rp ',
                      ),
                    ),
                    if (double.tryParse(_hargaCtrl.text) != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Estimasi Total Tagihan: '
                        '${formatRupiah((double.tryParse('${_hasil?['total_berat_kg']}') ?? 0) * (double.tryParse(_hargaCtrl.text) ?? 0))}',
                        style: AppTextStyles.numberMedium,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(AppStrings.btnBuatInvoice),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
