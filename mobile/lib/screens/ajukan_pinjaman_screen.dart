import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Form ajukan pinjaman modal tunai/saprotan — Modul Peningkatan Kapasitas &
// Saprotan (Fase 2.4, docs/PRD-fase2.md §4, FR-SAP03).
class AjukanPinjamanScreen extends StatefulWidget {
  const AjukanPinjamanScreen({super.key});

  @override
  State<AjukanPinjamanScreen> createState() => _AjukanPinjamanScreenState();
}

class _AjukanPinjamanScreenState extends State<AjukanPinjamanScreen> {
  String _jenis = 'modal_tunai';
  List<dynamic> _itemList = [];
  Map<String, dynamic>? _itemTerpilih;
  final _jumlahCtrl = TextEditingController();
  final _tujuanCtrl = TextEditingController();
  bool _loadingItem = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadItem();
  }

  @override
  void dispose() {
    _jumlahCtrl.dispose();
    _tujuanCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadItem() async {
    setState(() { _loadingItem = true; });
    try {
      final list = await ApiService.getSaprotanSaya();
      if (mounted) setState(() { _itemList = list; _loadingItem = false; });
    } on ApiException catch (_) {
      if (mounted) setState(() { _loadingItem = false; });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  double get _estimasiNilai {
    final jumlah = double.tryParse(_jumlahCtrl.text) ?? 0;
    if (_jenis == 'modal_tunai') return jumlah;
    if (_itemTerpilih == null) return 0;
    return jumlah * ((_itemTerpilih!['harga_per_satuan'] as num?)?.toDouble() ?? 0);
  }

  Future<void> _submit() async {
    final jumlah = double.tryParse(_jumlahCtrl.text);
    if (jumlah == null || jumlah <= 0) return _showSnack('Isi jumlah yang valid');
    if (_jenis == 'saprotan' && _itemTerpilih == null) return _showSnack('Pilih item saprotan');

    setState(() { _submitting = true; });
    try {
      await ApiService.ajukanPinjaman(
        jenis: _jenis,
        itemId: _jenis == 'saprotan' ? _itemTerpilih!['id'] as int : null,
        jumlahDiminta: jumlah,
        tujuan: _tujuanCtrl.text.trim().isEmpty ? null : _tujuanCtrl.text.trim(),
      );
      _showSnack(AppStrings.successPengajuanDikirim);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() { _submitting = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulAjukanPinjaman,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenH),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _jenis,
            decoration: InputDecoration(
              labelText: AppStrings.labelJenisPinjaman,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input)),
            ),
            items: AppConstants.jenisPinjamanOptions
                .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label)))
                .toList(),
            onChanged: (v) => setState(() { _jenis = v ?? _jenis; _itemTerpilih = null; }),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_jenis == 'saprotan') ...[
            _loadingItem
                ? const Center(child: CircularProgressIndicator())
                : DropdownButtonFormField<Map<String, dynamic>>(
                    initialValue: _itemTerpilih,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: AppStrings.labelPilihItem,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input)),
                    ),
                    items: _itemList
                        .map((i) => DropdownMenuItem(
                              value: i as Map<String, dynamic>,
                              child: Text('${i['nama_item']} (${formatRupiah(i['harga_per_satuan'])}/${i['satuan']})'),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() { _itemTerpilih = v; }),
                  ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextField(
            controller: _jumlahCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: AppStrings.labelJumlahDiminta,
              suffixText: _jenis == 'saprotan' ? (_itemTerpilih?['satuan'] as String?) : null,
              prefixText: _jenis == 'modal_tunai' ? 'Rp ' : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input)),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _tujuanCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: AppStrings.labelTujuanPinjaman,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input)),
            ),
          ),
          if (_estimasiNilai > 0) ...[
            const SizedBox(height: AppSpacing.lg),
            Text('Estimasi Nilai: ${formatRupiah(_estimasiNilai)}', style: AppTextStyles.numberMedium),
          ],
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(AppStrings.btnAjukanPinjaman),
            ),
          ),
        ],
      ),
    );
  }
}
