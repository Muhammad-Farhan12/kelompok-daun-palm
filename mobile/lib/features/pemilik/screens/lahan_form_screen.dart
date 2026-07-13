import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_radius.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../models/lahan.dart';
import '../../../services/api_service.dart';

class LahanFormScreen extends StatefulWidget {
  final Lahan? existing;
  const LahanFormScreen({super.key, this.existing});

  @override
  State<LahanFormScreen> createState() => _LahanFormScreenState();
}

class _LahanFormScreenState extends State<LahanFormScreen> {
  late final _namaCtrl = TextEditingController(text: widget.existing?.nama ?? '');
  late final _kodeCtrl = TextEditingController(text: widget.existing?.kode ?? '');
  late final _luasCtrl = TextEditingController(text: widget.existing?.luasHa.toString() ?? '');
  late final _lokasiCtrl = TextEditingController(text: widget.existing?.lokasiDesa ?? '');
  late final _targetCtrl = TextEditingController(
    text: widget.existing?.targetPanenKgPerBulan?.toString() ?? '',
  );
  late final _tahunTanamCtrl = TextEditingController(text: widget.existing?.tahunTanam?.toString() ?? '');
  late final _nomorSertifikatCtrl = TextEditingController(text: widget.existing?.nomorSertifikat ?? '');
  late final _namaPemilikSertifikatCtrl = TextEditingController(text: widget.existing?.namaPemilikSertifikat ?? '');
  late final _nomorStdbCtrl = TextEditingController(text: widget.existing?.nomorStdb ?? '');
  late final _latCtrl = TextEditingController(text: widget.existing?.koordinatLat?.toString() ?? '');
  late final _lngCtrl = TextEditingController(text: widget.existing?.koordinatLng?.toString() ?? '');

  late String _statusLahan = widget.existing?.statusLahan ?? 'ditanam';
  late String _jenisSertifikat = widget.existing?.jenisSertifikat ?? 'Belum ada';
  late bool _punyaStdb = widget.existing?.punyaStdb ?? false;
  DateTime? _tanggalTerbit;
  DateTime? _masaBerlakuSampai;

  bool _saving = false;
  bool _lokasiLoading = false;
  String? _error;

  bool get _isEdit => widget.existing != null;
  bool get _isHgu => _jenisSertifikat == 'HGU';

  @override
  void initState() {
    super.initState();
    _tanggalTerbit = widget.existing?.tanggalTerbit;
    _masaBerlakuSampai = widget.existing?.masaBerlakuSampai;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _kodeCtrl.dispose();
    _luasCtrl.dispose();
    _lokasiCtrl.dispose();
    _targetCtrl.dispose();
    _tahunTanamCtrl.dispose();
    _nomorSertifikatCtrl.dispose();
    _namaPemilikSertifikatCtrl.dispose();
    _nomorStdbCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate({required bool isTanggalTerbit}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isTanggalTerbit ? _tanggalTerbit : _masaBerlakuSampai) ?? DateTime.now(),
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isTanggalTerbit) {
        _tanggalTerbit = picked;
      } else {
        _masaBerlakuSampai = picked;
      }
    });
  }

  Future<void> _ambilLokasi() async {
    setState(() { _lokasiLoading = true; _error = null; });
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception(AppStrings.errorAmbilLokasi);
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception(AppStrings.errorAmbilLokasi);
      }
      final pos = await Geolocator.getCurrentPosition();
      setState(() {
        _latCtrl.text = pos.latitude.toStringAsFixed(7);
        _lngCtrl.text = pos.longitude.toStringAsFixed(7);
      });
    } catch (e) {
      setState(() => _error = AppStrings.errorAmbilLokasi);
    } finally {
      if (mounted) setState(() => _lokasiLoading = false);
    }
  }

  Future<void> _submit() async {
    final nama = _namaCtrl.text.trim();
    final kode = _kodeCtrl.text.trim();
    final luas = double.tryParse(_luasCtrl.text.trim());
    if (nama.isEmpty || kode.isEmpty || luas == null || luas <= 0) {
      setState(() => _error = AppStrings.errorUmum);
      return;
    }

    int? tahunTanam;
    if (_statusLahan == 'ditanam') {
      tahunTanam = int.tryParse(_tahunTanamCtrl.text.trim());
      if (tahunTanam == null) {
        setState(() => _error = AppStrings.errorTahunTanamWajib);
        return;
      }
    }

    setState(() { _saving = true; _error = null; });

    final data = <String, dynamic>{
      'nama': nama,
      'kode': kode,
      'luas_ha': luas,
      'lokasi_desa': _lokasiCtrl.text.trim().isEmpty ? null : _lokasiCtrl.text.trim(),
      'target_panen_kg_per_bulan': double.tryParse(_targetCtrl.text.trim()),
      'status_lahan': _statusLahan,
      'tahun_tanam': tahunTanam,
      'nomor_sertifikat': _nomorSertifikatCtrl.text.trim().isEmpty ? null : _nomorSertifikatCtrl.text.trim(),
      'jenis_sertifikat': _jenisSertifikat,
      'nama_pemilik_sertifikat':
          _namaPemilikSertifikatCtrl.text.trim().isEmpty ? null : _namaPemilikSertifikatCtrl.text.trim(),
      'tanggal_terbit': _tanggalTerbit != null ? _fmtDate(_tanggalTerbit!) : null,
      'masa_berlaku_sampai': _isHgu && _masaBerlakuSampai != null ? _fmtDate(_masaBerlakuSampai!) : null,
      'punya_stdb': _punyaStdb,
      'nomor_stdb': _nomorStdbCtrl.text.trim().isEmpty ? null : _nomorStdbCtrl.text.trim(),
      'koordinat_lat': double.tryParse(_latCtrl.text.trim()),
      'koordinat_lng': double.tryParse(_lngCtrl.text.trim()),
    };

    try {
      if (_isEdit) {
        await ApiService.updateLahan(widget.existing!.id, data);
      } else {
        await ApiService.createLahan(data);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = AppStrings.errorUmum);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEdit ? AppStrings.judulEditLahan : AppStrings.judulTambahLahan,
            style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, AppSpacing.lg, AppSpacing.screenH, AppSpacing.xl5),
        children: [
          _field(_namaCtrl, AppStrings.labelNamaLahan),
          const SizedBox(height: AppSpacing.formFieldGap),
          _field(_kodeCtrl, AppStrings.labelKodeLahan),
          const SizedBox(height: AppSpacing.formFieldGap),
          _field(_luasCtrl, AppStrings.labelLuasHa, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          const SizedBox(height: AppSpacing.formFieldGap),
          _field(_lokasiCtrl, AppStrings.labelLokasiDesa),
          const SizedBox(height: AppSpacing.formFieldGap),
          _field(_targetCtrl, AppStrings.labelTargetPanen, keyboardType: const TextInputType.numberWithOptions(decimal: true)),

          const SizedBox(height: AppSpacing.sectionGap),
          Text(AppStrings.headingStatusLahan, style: AppTextStyles.headingMedium),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ditanam', label: Text(AppStrings.statusLahanDitanam)),
              ButtonSegment(value: 'kosong', label: Text(AppStrings.statusLahanKosong)),
            ],
            selected: {_statusLahan},
            onSelectionChanged: (s) => setState(() => _statusLahan = s.first),
          ),
          if (_statusLahan == 'ditanam') ...[
            const SizedBox(height: AppSpacing.formFieldGap),
            _field(_tahunTanamCtrl, AppStrings.labelTahunTanam, keyboardType: TextInputType.number),
          ],

          const SizedBox(height: AppSpacing.sectionGap),
          Text(AppStrings.headingSertifikat, style: AppTextStyles.headingMedium),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: _jenisSertifikat,
            decoration: _decoration(AppStrings.labelJenisSertifikat),
            items: AppConstants.jenisSertifikatOptions
                .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label)))
                .toList(),
            onChanged: (v) => setState(() => _jenisSertifikat = v ?? _jenisSertifikat),
          ),
          const SizedBox(height: AppSpacing.formFieldGap),
          _field(_nomorSertifikatCtrl, AppStrings.labelNomorSertifikat),
          const SizedBox(height: AppSpacing.formFieldGap),
          _field(_namaPemilikSertifikatCtrl, AppStrings.labelNamaPemilikSertifikat, hint: AppStrings.hintNamaPemilikSertifikat),
          const SizedBox(height: AppSpacing.formFieldGap),
          _dateRow(AppStrings.labelTanggalTerbit, _tanggalTerbit, () => _pickDate(isTanggalTerbit: true)),
          if (_isHgu) ...[
            const SizedBox(height: AppSpacing.formFieldGap),
            _dateRow(AppStrings.labelMasaBerlakuSampai, _masaBerlakuSampai, () => _pickDate(isTanggalTerbit: false)),
          ],
          const SizedBox(height: AppSpacing.formFieldGap),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(AppStrings.labelPunyaStdb, style: AppTextStyles.labelLarge),
            value: _punyaStdb,
            activeThumbColor: AppColors.primary,
            onChanged: (v) => setState(() => _punyaStdb = v),
          ),
          if (_punyaStdb) ...[
            const SizedBox(height: AppSpacing.formFieldGap),
            _field(_nomorStdbCtrl, AppStrings.labelNomorStdb),
          ],

          const SizedBox(height: AppSpacing.sectionGap),
          Text(AppStrings.headingKoordinatGps, style: AppTextStyles.headingMedium),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: _field(_latCtrl, AppStrings.labelKoordinatLat, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true))),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: _field(_lngCtrl, AppStrings.labelKoordinatLng, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true))),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _lokasiLoading ? null : _ambilLokasi,
            icon: _lokasiLoading
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location),
            label: Text(AppStrings.btnAmbilLokasi),
          ),

          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(_error!, style: AppTextStyles.bodySmall.copyWith(color: AppColors.danger)),
          ],
          const SizedBox(height: AppSpacing.xl2),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _saving ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
              ),
              child: _saving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(_isEdit ? AppStrings.btnSimpanPerubahan : AppStrings.btnTambahLahan, style: AppTextStyles.buttonLarge),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: AppTextStyles.labelMedium,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.input), borderSide: BorderSide(color: AppColors.border)),
      );

  Widget _field(TextEditingController ctrl, String label, {TextInputType? keyboardType, String? hint}) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: _decoration(label, hint: hint),
      style: AppTextStyles.bodyLarge,
    );
  }

  Widget _dateRow(String label, DateTime? value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: _decoration(label),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(value != null ? _fmtDate(value) : '-', style: AppTextStyles.bodyLarge),
            const Icon(Icons.calendar_today, size: 18, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
