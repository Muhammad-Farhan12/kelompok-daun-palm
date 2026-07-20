import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';

// Simpanan Anggota: pilih anggota → lihat saldo & riwayat → catat setor/tarik —
// Modul Pemberdayaan Ekonomi & Keuangan (Fase 2.3, docs/PRD-fase2.md §3, FR-E01/E02).
class AdminSimpananScreen extends StatefulWidget {
  const AdminSimpananScreen({super.key});

  @override
  State<AdminSimpananScreen> createState() => _AdminSimpananScreenState();
}

class _AdminSimpananScreenState extends State<AdminSimpananScreen> {
  List<dynamic> _anggotaList = [];
  Map<String, dynamic>? _anggotaTerpilih;
  Map<String, dynamic>? _dataSimpanan;
  bool _loadingAnggota = true;
  bool _loadingSimpanan = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAnggota();
  }

  Future<void> _loadAnggota() async {
    setState(() { _loadingAnggota = true; _error = null; });
    try {
      final list = await ApiService.getKemitraanList(status: 'aktif');
      if (mounted) setState(() { _anggotaList = list; _loadingAnggota = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loadingAnggota = false; });
    }
  }

  Future<void> _pilihAnggota(Map<String, dynamic> anggota) async {
    setState(() { _anggotaTerpilih = anggota; _loadingSimpanan = true; _dataSimpanan = null; });
    try {
      final pemilikId = anggota['pemilik_id'] as int;
      final data = await ApiService.getSimpananAnggota(pemilikId);
      if (mounted) setState(() { _dataSimpanan = data; _loadingSimpanan = false; });
    } on ApiException catch (e) {
      _showSnack(e.message);
      if (mounted) setState(() { _loadingSimpanan = false; });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openCatatSimpananDialog() async {
    if (_anggotaTerpilih == null) return;
    String jenis = 'wajib';
    String tipe = 'setor';
    final jumlahCtrl = TextEditingController();
    DateTime tanggal = DateTime.now();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(AppStrings.judulCatatSimpanan),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: jenis,
                  decoration: InputDecoration(labelText: AppStrings.labelJenisSimpanan),
                  items: AppConstants.jenisSimpananOptions
                      .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label)))
                      .toList(),
                  onChanged: (v) => setDialogState(() { jenis = v ?? jenis; }),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: tipe,
                  decoration: InputDecoration(labelText: AppStrings.labelTipeTransaksi),
                  items: AppConstants.tipeTransaksiSimpananOptions
                      .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label)))
                      .toList(),
                  onChanged: (v) => setDialogState(() { tipe = v ?? tipe; }),
                ),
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
                        await ApiService.catatSimpanan(
                          pemilikId: _anggotaTerpilih!['pemilik_id'] as int,
                          jenis: jenis,
                          tipeTransaksi: tipe,
                          jumlah: jumlah,
                          tanggal: '${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}',
                        );
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        _showSnack(AppStrings.successSimpananDicatat);
                        _pilihAnggota(_anggotaTerpilih!);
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
        title: Text(AppStrings.judulSimpananAnggota,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: _loadingAnggota
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _error != null
              ? Center(child: Text(_error!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger)))
              : Row(
                  children: [
                    SizedBox(
                      width: 140,
                      child: ListView.builder(
                        itemCount: _anggotaList.length,
                        itemBuilder: (context, i) {
                          final a = _anggotaList[i] as Map<String, dynamic>;
                          final nama = (a['pemilik'] as Map<String, dynamic>?)?['full_name'] as String? ?? '-';
                          final selected = _anggotaTerpilih?['pemilik_id'] == a['pemilik_id'];
                          return ListTile(
                            dense: true,
                            selected: selected,
                            selectedTileColor: AppColors.primarySurface,
                            title: Text(nama, style: AppTextStyles.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                            onTap: () => _pilihAnggota(a),
                          );
                        },
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: _anggotaTerpilih == null
                          ? Center(child: Text(AppStrings.labelPilihAnggota, style: AppTextStyles.bodyMedium))
                          : _loadingSimpanan
                              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                              : ListView(
                                  padding: const EdgeInsets.all(AppSpacing.screenH),
                                  children: [
                                    _buildSaldo(),
                                    const SizedBox(height: AppSpacing.lg),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: _openCatatSimpananDialog,
                                        icon: const Icon(Icons.add),
                                        label: Text(AppStrings.btnCatatSimpanan),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sectionGap),
                                    Text(AppStrings.headingRiwayatSimpanan, style: AppTextStyles.headingSmall),
                                    const SizedBox(height: AppSpacing.sm),
                                    ..._buildRiwayat(),
                                  ],
                                ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildSaldo() {
    final saldo = (_dataSimpanan?['saldo'] as Map<String, dynamic>?) ?? {};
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
          Text(AppStrings.headingSaldoSimpanan, style: AppTextStyles.headingSmall),
          const SizedBox(height: AppSpacing.sm),
          ...AppConstants.jenisSimpananOptions.map((o) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(o.label, style: AppTextStyles.bodyMedium),
                    Text(formatRupiah(saldo[o.value]), style: AppTextStyles.numberSmall),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  List<Widget> _buildRiwayat() {
    final riwayat = (_dataSimpanan?['riwayat'] as List<dynamic>?) ?? [];
    if (riwayat.isEmpty) return [Text(AppStrings.belumAdaRiwayatSimpanan, style: AppTextStyles.bodyMedium)];
    return riwayat.map((r) {
      final m = r as Map<String, dynamic>;
      final tanda = m['tipe_transaksi'] == 'setor' ? '+' : '-';
      return Card(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.cardSmall),
          side: BorderSide(color: AppColors.border),
        ),
        child: ListTile(
          title: Text('${AppStrings.jenisSimpananLabel(m['jenis'] as String? ?? '-')} — ${m['tanggal']}', style: AppTextStyles.bodyMedium),
          trailing: Text('$tanda${formatRupiah(m['jumlah'])}', style: AppTextStyles.numberSmall),
        ),
      );
    }).toList();
  }
}
