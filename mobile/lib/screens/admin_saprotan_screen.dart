import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Gudang Saprotan: daftar item, tambah item, restock — Modul Peningkatan Kapasitas
// & Saprotan (Fase 2.4, docs/PRD-fase2.md §4, FR-SAP01/SAP02).
class AdminSaprotanScreen extends StatefulWidget {
  const AdminSaprotanScreen({super.key});

  @override
  State<AdminSaprotanScreen> createState() => _AdminSaprotanScreenState();
}

class _AdminSaprotanScreenState extends State<AdminSaprotanScreen> {
  List<dynamic> _list = [];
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
      final list = await ApiService.getSaprotanList();
      if (mounted) setState(() { _list = list; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openTambahItemDialog() async {
    final namaCtrl = TextEditingController();
    final satuanCtrl = TextEditingController();
    final hargaCtrl = TextEditingController();
    final stokMinCtrl = TextEditingController();
    String kategori = 'pupuk';
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(AppStrings.judulTambahItem),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: namaCtrl, decoration: InputDecoration(labelText: AppStrings.labelNamaItem)),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: kategori,
                  decoration: InputDecoration(labelText: AppStrings.labelKategori),
                  items: AppConstants.kategoriSaprotanOptions
                      .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label)))
                      .toList(),
                  onChanged: (v) => setDialogState(() { kategori = v ?? kategori; }),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(controller: satuanCtrl, decoration: InputDecoration(labelText: AppStrings.labelSatuan)),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: hargaCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: AppStrings.labelHargaPerSatuan, prefixText: 'Rp '),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: stokMinCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: AppStrings.labelStokMinimum),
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
                      final harga = double.tryParse(hargaCtrl.text);
                      if (namaCtrl.text.trim().isEmpty || satuanCtrl.text.trim().isEmpty || harga == null) return;
                      setDialogState(() { submitting = true; });
                      try {
                        await ApiService.tambahItemSaprotan(
                          namaItem: namaCtrl.text.trim(),
                          kategori: kategori,
                          satuan: satuanCtrl.text.trim(),
                          hargaPerSatuan: harga,
                          stokMinimumAlert: double.tryParse(stokMinCtrl.text),
                        );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        _showSnack(AppStrings.successItemDitambahkan);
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

  Future<void> _openRestockDialog(Map<String, dynamic> item) async {
    final jumlahCtrl = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('${AppStrings.judulRestock}: ${item['nama_item']}'),
          content: TextField(
            controller: jumlahCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: AppStrings.labelJumlahRestock, suffixText: item['satuan']),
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
                        await ApiService.restockSaprotan(item['id'] as int, jumlah: jumlah);
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        _showSnack(AppStrings.successRestockDicatat);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulGudangSaprotan,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openTambahItemDialog,
        icon: const Icon(Icons.add),
        label: Text(AppStrings.btnTambahItem),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _error != null
              ? Center(child: Text(_error!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger)))
              : _list.isEmpty
                  ? Center(child: Text(AppStrings.belumAdaItemSaprotan, style: AppTextStyles.bodyMedium))
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.primary,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.screenH),
                        itemCount: _list.length,
                        itemBuilder: (context, i) {
                          final item = _list[i] as Map<String, dynamic>;
                          final perluRestock = item['perlu_restock'] == true;
                          return Card(
                            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                            color: AppColors.surface,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.cardSmall),
                              side: BorderSide(color: perluRestock ? AppColors.warningBorder : AppColors.border),
                            ),
                            child: ListTile(
                              title: Text(item['nama_item'] ?? '-', style: AppTextStyles.bodyLarge),
                              subtitle: Text(
                                '${item['stok_saat_ini']} ${item['satuan']} — ${formatRupiah(item['harga_per_satuan'])}/${item['satuan']}'
                                '${perluRestock ? '  •  ${AppStrings.badgePerluRestock}' : ''}',
                                style: AppTextStyles.bodySmall.copyWith(color: perluRestock ? AppColors.warning : AppColors.textTertiary),
                              ),
                              trailing: TextButton(
                                onPressed: () => _openRestockDialog(item),
                                child: Text(AppStrings.btnRestock),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
