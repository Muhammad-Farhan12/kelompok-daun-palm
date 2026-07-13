import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_radius.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../models/lahan.dart';
import '../../../services/api_service.dart';

class DokumenSertifikatScreen extends StatefulWidget {
  final Lahan lahan;
  const DokumenSertifikatScreen({super.key, required this.lahan});

  @override
  State<DokumenSertifikatScreen> createState() => _DokumenSertifikatScreenState();
}

class _DokumenSertifikatScreenState extends State<DokumenSertifikatScreen> {
  List<dynamic> _dokumen = [];
  List<dynamic> _riwayat = [];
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
      final dokumen = await ApiService.getDokumenSertifikat(widget.lahan.id);
      final riwayat = await ApiService.getRiwayatKepemilikan(widget.lahan.id);
      setState(() { _dokumen = dokumen; _riwayat = riwayat; _loading = false; });
    } catch (e) {
      setState(() { _error = AppStrings.errorUmum; _loading = false; });
    }
  }

  Future<void> _uploadDokumen(String jenisDokumen, String filePath) async {
    try {
      await ApiService.uploadDokumenSertifikat(
        lahanId: widget.lahan.id, filePath: filePath, jenisDokumen: jenisDokumen,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.successDokumenTerupload)),
      );
    } on ApiException catch (e) {
      _showSnack(e.message);
    } catch (_) {
      _showSnack(AppStrings.errorUmum);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showUploadDialog() async {
    String jenisDokumen = AppConstants.jenisDokumenOptions.first.value;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.bottomSheet))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.screenH, right: AppSpacing.screenH, top: AppSpacing.lg,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.btnUploadDokumen, style: AppTextStyles.headingMedium),
              const SizedBox(height: AppSpacing.formFieldGap),
              DropdownButtonFormField<String>(
                initialValue: jenisDokumen,
                decoration: InputDecoration(labelText: AppStrings.labelJenisDokumen, border: const OutlineInputBorder()),
                items: AppConstants.jenisDokumenOptions
                    .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label)))
                    .toList(),
                onChanged: (v) => setSheetState(() => jenisDokumen = v ?? jenisDokumen),
              ),
              const SizedBox(height: AppSpacing.xl2),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.camera_alt),
                      label: Text(AppStrings.btnPilihFoto),
                      onPressed: () async {
                        final picker = ImagePicker();
                        final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
                        if (!sheetContext.mounted) return;
                        Navigator.pop(sheetContext);
                        if (picked != null) await _uploadDokumen(jenisDokumen, picked.path);
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.picture_as_pdf),
                      label: Text(AppStrings.btnPilihPdf),
                      onPressed: () async {
                        final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
                        if (!sheetContext.mounted) return;
                        Navigator.pop(sheetContext);
                        final path = result?.files.single.path;
                        if (path != null) await _uploadDokumen(jenisDokumen, path);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showRiwayatForm() async {
    final sebelumnyaCtrl = TextEditingController();
    final sekarangCtrl = TextEditingController();
    final aktaCtrl = TextEditingController();
    final notarisCtrl = TextEditingController();
    String jenisPengalihan = AppConstants.jenisPengalihanOptions.first.value;
    DateTime tanggal = DateTime.now();
    bool saving = false;
    String? formError;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.bottomSheet))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.screenH, right: AppSpacing.screenH, top: AppSpacing.lg,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + AppSpacing.lg,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.formJudulRiwayat, style: AppTextStyles.headingMedium),
                const SizedBox(height: AppSpacing.formFieldGap),
                TextField(controller: sebelumnyaCtrl,
                    decoration: InputDecoration(labelText: AppStrings.labelPemilikSebelumnya, border: const OutlineInputBorder())),
                const SizedBox(height: AppSpacing.formFieldGap),
                TextField(controller: sekarangCtrl,
                    decoration: InputDecoration(labelText: AppStrings.labelPemilikSekarang, border: const OutlineInputBorder())),
                const SizedBox(height: AppSpacing.formFieldGap),
                DropdownButtonFormField<String>(
                  initialValue: jenisPengalihan,
                  decoration: InputDecoration(labelText: AppStrings.labelJenisPengalihan, border: const OutlineInputBorder()),
                  items: AppConstants.jenisPengalihanOptions
                      .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label)))
                      .toList(),
                  onChanged: (v) => setSheetState(() => jenisPengalihan = v ?? jenisPengalihan),
                ),
                const SizedBox(height: AppSpacing.formFieldGap),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(AppStrings.labelTanggalPengalihan, style: AppTextStyles.labelMedium),
                  subtitle: Text('${tanggal.day}/${tanggal.month}/${tanggal.year}', style: AppTextStyles.bodyLarge),
                  trailing: const Icon(Icons.calendar_today, color: AppColors.primary),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: sheetContext, initialDate: tanggal,
                      firstDate: DateTime(1970), lastDate: DateTime.now(),
                    );
                    if (picked != null) setSheetState(() => tanggal = picked);
                  },
                ),
                const SizedBox(height: AppSpacing.formFieldGap),
                TextField(controller: aktaCtrl,
                    decoration: InputDecoration(labelText: AppStrings.labelNomorAkta, border: const OutlineInputBorder())),
                const SizedBox(height: AppSpacing.formFieldGap),
                TextField(controller: notarisCtrl,
                    decoration: InputDecoration(labelText: AppStrings.labelNotaris, border: const OutlineInputBorder())),
                if (formError != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(formError!, style: AppTextStyles.bodySmall.copyWith(color: AppColors.danger)),
                ],
                const SizedBox(height: AppSpacing.xl2),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: saving ? null : () async {
                      if (sebelumnyaCtrl.text.trim().isEmpty || sekarangCtrl.text.trim().isEmpty) {
                        setSheetState(() => formError = AppStrings.errorUmum);
                        return;
                      }
                      setSheetState(() { saving = true; formError = null; });
                      try {
                        await ApiService.createRiwayatKepemilikan(widget.lahan.id, {
                          'pemilik_sebelumnya': sebelumnyaCtrl.text.trim(),
                          'pemilik_sekarang': sekarangCtrl.text.trim(),
                          'jenis_pengalihan': jenisPengalihan,
                          'tanggal_pengalihan':
                              '${tanggal.year}-${tanggal.month.toString().padLeft(2, '0')}-${tanggal.day.toString().padLeft(2, '0')}',
                          'nomor_akta': aktaCtrl.text.trim().isEmpty ? null : aktaCtrl.text.trim(),
                          'notaris': notarisCtrl.text.trim().isEmpty ? null : notarisCtrl.text.trim(),
                        });
                        if (!sheetContext.mounted) return;
                        Navigator.pop(sheetContext);
                        await _load();
                        _showSnack(AppStrings.successDataTersimpan);
                      } on ApiException catch (e) {
                        setSheetState(() { saving = false; formError = e.message; });
                      } catch (_) {
                        setSheetState(() { saving = false; formError = AppStrings.errorUmum; });
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                    ),
                    child: saving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(AppStrings.btnSimpan, style: AppTextStyles.buttonLarge),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _jenisDokumenLabel(String value) => AppConstants.jenisDokumenOptions
      .firstWhere((o) => o.value == value, orElse: () => SelectOption(value, value)).label;

  String _jenisPengalihanLabel(String value) => AppConstants.jenisPengalihanOptions
      .firstWhere((o) => o.value == value, orElse: () => SelectOption(value, value)).label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulDokumenRiwayat, style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, AppSpacing.lg, AppSpacing.screenH, AppSpacing.xl5),
                children: [
                  if (widget.lahan.riwayatTerkunci)
                    Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                      padding: const EdgeInsets.all(AppSpacing.cardPadding),
                      decoration: BoxDecoration(
                        color: AppColors.warningSurface,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(color: AppColors.warningBorder),
                      ),
                      child: Text(AppStrings.bannerRiwayatTerkunci,
                          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.warning)),
                    ),
                  if (_error != null)
                    Text(_error!, style: AppTextStyles.bodySmall.copyWith(color: AppColors.danger)),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppStrings.headingDokumenSertifikat, style: AppTextStyles.headingMedium),
                      TextButton.icon(
                        onPressed: _showUploadDialog,
                        icon: const Icon(Icons.upload_file, size: 18),
                        label: Text(AppStrings.btnUploadDokumen),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_dokumen.isEmpty)
                    Text(AppStrings.belumAdaDokumen, style: AppTextStyles.bodyMedium)
                  else
                    ..._dokumen.map((d) => Container(
                          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                          padding: const EdgeInsets.all(AppSpacing.listItemPadding),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.description, color: AppColors.primary),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_jenisDokumenLabel(d['jenis_dokumen'] ?? ''), style: AppTextStyles.labelLarge),
                                    Text(d['nama_file'] ?? '', style: AppTextStyles.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (dialogContext) => AlertDialog(
                                      content: Text(AppStrings.konfirmasiHapusDokumen),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(AppStrings.btnBatal)),
                                        TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus')),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    try {
                                      await ApiService.deleteDokumenSertifikat(widget.lahan.id, d['id'] as int);
                                      await _load();
                                    } on ApiException catch (e) {
                                      _showSnack(e.message);
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                        )),

                  const SizedBox(height: AppSpacing.sectionGap),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppStrings.headingRiwayatKepemilikan, style: AppTextStyles.headingMedium),
                      TextButton.icon(
                        onPressed: _showRiwayatForm,
                        icon: const Icon(Icons.history_edu, size: 18),
                        label: Text(AppStrings.btnTambahRiwayat),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_riwayat.isEmpty)
                    Text(AppStrings.belumAdaRiwayat, style: AppTextStyles.bodyMedium)
                  else
                    ..._riwayat.map((r) => Container(
                          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                          padding: const EdgeInsets.all(AppSpacing.listItemPadding),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${r['pemilik_sebelumnya']} → ${r['pemilik_sekarang']}', style: AppTextStyles.labelLarge),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '${_jenisPengalihanLabel(r['jenis_pengalihan'] ?? '')} · ${r['tanggal_pengalihan'] ?? '-'}',
                                style: AppTextStyles.bodySmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                r['divalidasi_koperasi'] == true ? 'Sudah divalidasi koperasi' : 'Menunggu validasi koperasi',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: r['divalidasi_koperasi'] == true ? AppColors.success : AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                        )),
                ],
              ),
            ),
    );
  }
}
