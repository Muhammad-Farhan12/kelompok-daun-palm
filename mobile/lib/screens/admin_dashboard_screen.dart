import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../models/pekerja.dart';
import '../models/sesi_panen.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../widgets/nav_menu_card.dart';
import '../widgets/verify_email_banner.dart';
import 'admin_alert_screen.dart';
import 'admin_distribusi_screen.dart';
import 'admin_ekspor_screen.dart';
import 'admin_kemitraan_screen.dart';
import 'admin_koperasi_screen.dart';
import 'admin_pinjaman_screen.dart';
import 'admin_saprotan_screen.dart';
import 'admin_shu_screen.dart';
import 'admin_simpanan_screen.dart';
import 'admin_verifikasi_screen.dart';
import 'change_password_screen.dart';
import 'role_select_screen.dart';

// Dashboard Admin — direstrukturisasi jadi 3 tab utama (17 Jul 2026): Operasional
// (harga/tarif/input historis), Sertifikat, Koperasi (semua modul Fase 2.1-2.4)
// menggantikan tumpukan panjang OutlinedButton. Nama "PT" dihapus dari judul —
// sekarang murni "Admin" (lihat juga role_select_screen.dart & login_screen.dart).
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AncakInput {
  Pekerja? pekerja;
  final porsiCtrl = TextEditingController();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // Harga TBS
  final _hargaCtrl = TextEditingController();
  DateTime _hargaTanggal = DateTime.now();
  bool _hargaLoading = false;

  // Tarif Borongan
  final _tarifPekerjaCtrl = TextEditingController();
  final _tarifMandorCtrl = TextEditingController();
  DateTime _tarifTanggal = DateTime.now();
  Map<String, dynamic>? _tarifLahan; // null = global
  bool _tarifLoading = false;

  // Input historis
  final _brutoCtrl = TextEditingController();
  final _taraCtrl = TextEditingController();
  DateTime _historisTanggal = DateTime.now();
  List<dynamic> _lahanList = [];
  Map<String, dynamic>? _historisLahan;
  List<dynamic> _mandorList = [];
  Map<String, dynamic>? _historisMandor;
  List<Pekerja> _pekerjaList = [];
  final List<_AncakInput> _ancakInputs = [];
  bool _historisLoading = false;

  bool _loadingLahan = true;
  bool? _emailVerified;

  @override
  void initState() {
    super.initState();
    _loadLahan();
    _loadEmailStatus();
  }

  Future<void> _loadEmailStatus() async {
    try {
      final me = await ApiService.getMe();
      if (mounted) setState(() { _emailVerified = me['email_verified'] == true; });
    } catch (_) {
      // Diamkan saja — banner cukup tidak ditampilkan.
    }
  }

  Future<void> _loadLahan() async {
    setState(() { _loadingLahan = true; });
    try {
      final list = await ApiService.getLahan();
      setState(() { _lahanList = list; _loadingLahan = false; });
    } catch (_) {
      setState(() { _loadingLahan = false; });
    }
  }

  Future<void> _onHistorisLahanChanged(Map<String, dynamic>? lahan) async {
    setState(() {
      _historisLahan = lahan;
      _historisMandor = null;
      _mandorList = [];
      _pekerjaList = [];
      _ancakInputs.clear();
    });
    if (lahan == null) return;
    final lahanId = lahan['id'] as int;
    try {
      final mandors = await ApiService.getLahanMandors(lahanId);
      final pekerja = await ApiService.getPekerja(lahanId);
      setState(() {
        _mandorList = mandors;
        _pekerjaList = pekerja.map((e) => Pekerja.fromJson(e)).toList();
      });
    } catch (_) {}
  }

  Future<DateTime?> _pickDate(DateTime initial) => showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
      );

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _submitHarga() async {
    final harga = double.tryParse(_hargaCtrl.text);
    if (harga == null || harga <= 0) return _showSnack('Isi ${AppStrings.labelHargaDasarKoperasi} yang valid');
    setState(() { _hargaLoading = true; });
    try {
      await ApiService.setHargaTbs(hargaPerKg: harga, berlakuDari: _fmt(_hargaTanggal));
      _showSnack('${AppStrings.labelHargaDasarKoperasi} berhasil diset');
      _hargaCtrl.clear();
    } on ApiException catch (e) {
      _showSnack('Gagal: ${e.message}');
    } finally {
      if (mounted) setState(() { _hargaLoading = false; });
    }
  }

  Future<void> _submitTarif() async {
    final tarifPekerja = double.tryParse(_tarifPekerjaCtrl.text);
    final tarifMandor = double.tryParse(_tarifMandorCtrl.text);
    if (tarifPekerja == null || tarifMandor == null || tarifPekerja <= 0 || tarifMandor <= 0) {
      return _showSnack('Isi tarif pekerja & mandor yang valid');
    }
    setState(() { _tarifLoading = true; });
    try {
      await ApiService.setTarifBorongan(
        lahanId: _tarifLahan?['id'] as int?,
        tarifPekerjaPerHa: tarifPekerja,
        tarifMandorPerHa: tarifMandor,
        berlakuDari: _fmt(_tarifTanggal),
      );
      _showSnack('Tarif borongan berhasil diset');
      _tarifPekerjaCtrl.clear();
      _tarifMandorCtrl.clear();
    } on ApiException catch (e) {
      _showSnack('Gagal: ${e.message}');
    } finally {
      if (mounted) setState(() { _tarifLoading = false; });
    }
  }

  Future<void> _submitHistoris() async {
    final bruto = double.tryParse(_brutoCtrl.text);
    final tara = double.tryParse(_taraCtrl.text);
    if (_historisLahan == null || _historisMandor == null) {
      return _showSnack('Pilih lahan dan mandor terlebih dahulu');
    }
    if (bruto == null || tara == null || bruto <= tara) {
      return _showSnack('Berat bruto harus lebih besar dari tara');
    }

    final ancak = _ancakInputs
        .where((a) => a.pekerja != null && (double.tryParse(a.porsiCtrl.text) ?? 0) > 0)
        .map((a) => AncakEntry(
              pekerjaId: a.pekerja!.id,
              pekerjaNama: a.pekerja!.fullName,
              porsiHa: double.parse(a.porsiCtrl.text),
            ).toApiJson())
        .toList();

    setState(() { _historisLoading = true; });
    try {
      await ApiService.submitHistoricalHarvest({
        'lahan_id': _historisLahan!['id'],
        'mandor_id': _historisMandor!['id'],
        'bruto_kg': bruto,
        'tara_kg': tara,
        'session_date': _fmt(_historisTanggal),
        'ancak': ancak,
      });
      _showSnack('Data historis berhasil disimpan');
      _brutoCtrl.clear();
      _taraCtrl.clear();
      for (final a in _ancakInputs) { a.porsiCtrl.dispose(); }
      setState(() { _ancakInputs.clear(); });
    } on ApiException catch (e) {
      _showSnack('Gagal: ${e.message}');
    } finally {
      if (mounted) setState(() { _historisLoading = false; });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _push(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  void dispose() {
    _hargaCtrl.dispose();
    _tarifPekerjaCtrl.dispose();
    _tarifMandorCtrl.dispose();
    _brutoCtrl.dispose();
    _taraCtrl.dispose();
    for (final a in _ancakInputs) { a.porsiCtrl.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text('Admin', style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          actions: [
            IconButton(
              icon: const Icon(Icons.password),
              tooltip: 'Ganti Password',
              onPressed: () => _push(const ChangePasswordScreen()),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await AuthService.logout();
                if (!mounted) return;
                Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => const RoleSelectScreen()));
              },
            ),
          ],
        ),
        body: _loadingLahan
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : Column(
                children: [
                  if (_emailVerified == false)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, AppSpacing.sm, AppSpacing.screenH, 0),
                      child: VerifyEmailBanner(
                        emailVerified: false,
                        onVerified: () => setState(() { _emailVerified = true; }),
                      ),
                    ),
                  Container(
                    margin: const EdgeInsets.all(AppSpacing.screenH),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: TabBar(
                      labelColor: AppColors.primary,
                      unselectedLabelColor: AppColors.textTertiary,
                      indicatorColor: AppColors.primary,
                      labelStyle: AppTextStyles.labelLarge,
                      unselectedLabelStyle: AppTextStyles.labelMedium,
                      tabs: [
                        Tab(text: AppStrings.tabOperasional),
                        Tab(text: AppStrings.tabSertifikat),
                        Tab(text: AppStrings.tabKoperasi),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildOperasionalTab(),
                        _buildSertifikatTab(),
                        _buildKoperasiTab(),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildOperasionalTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, 0, AppSpacing.screenH, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionCard(
            title: 'Set ${AppStrings.labelHargaDasarKoperasi}',
            children: [
              TextField(
                controller: _hargaCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    labelText: AppStrings.labelHargaDasarKoperasi, border: const OutlineInputBorder(), prefixText: 'Rp '),
              ),
              const SizedBox(height: AppSpacing.md),
              _dateRow('Berlaku dari', _hargaTanggal, (d) => setState(() { _hargaTanggal = d; })),
              const SizedBox(height: AppSpacing.md),
              _submitButton('Simpan Harga', _hargaLoading, _submitHarga),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _sectionCard(
            title: 'Set Tarif Borongan/ha',
            children: [
              DropdownButtonFormField<Map<String, dynamic>?>(
                initialValue: _tarifLahan,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Lahan (kosongkan = global/semua lahan)', border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Global (semua lahan)')),
                  ..._lahanList.map((l) => DropdownMenuItem(
                        value: l as Map<String, dynamic>,
                        child: Text('${l['nama']} (${l['pemilik']?['username'] ?? '-'})'),
                      )),
                ],
                onChanged: (v) => setState(() { _tarifLahan = v; }),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _tarifPekerjaCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Tarif Pekerja/ha', border: OutlineInputBorder(), prefixText: 'Rp '),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _tarifMandorCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Tarif Mandor/ha', border: OutlineInputBorder(), prefixText: 'Rp '),
              ),
              const SizedBox(height: AppSpacing.md),
              _dateRow('Berlaku dari', _tarifTanggal, (d) => setState(() { _tarifTanggal = d; })),
              const SizedBox(height: AppSpacing.md),
              _submitButton('Simpan Tarif', _tarifLoading, _submitTarif),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _sectionCard(
            title: 'Input Data Historis (testing)',
            children: [
              DropdownButtonFormField<Map<String, dynamic>>(
                initialValue: _historisLahan,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Lahan', border: OutlineInputBorder()),
                items: _lahanList
                    .map((l) => DropdownMenuItem(
                          value: l as Map<String, dynamic>,
                          child: Text('${l['nama']} (${l['pemilik']?['username'] ?? '-'})'),
                        ))
                    .toList(),
                onChanged: _onHistorisLahanChanged,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<Map<String, dynamic>>(
                initialValue: _historisMandor,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Mandor', border: OutlineInputBorder()),
                items: _mandorList
                    .map((m) => DropdownMenuItem(
                          value: m as Map<String, dynamic>,
                          child: Text(m['full_name'] ?? m['username'] ?? '-'),
                        ))
                    .toList(),
                onChanged: (v) => setState(() { _historisMandor = v; }),
              ),
              const SizedBox(height: AppSpacing.md),
              _dateRow('Tanggal panen', _historisTanggal, (d) => setState(() { _historisTanggal = d; })),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _brutoCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Berat Bruto', border: OutlineInputBorder(), suffixText: 'kg'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _taraCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Berat Tara', border: OutlineInputBorder(), suffixText: 'kg'),
              ),
              const SizedBox(height: AppSpacing.md),
              ..._ancakInputs.asMap().entries.map((entry) {
                final i = entry.key;
                final a = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<Pekerja>(
                          initialValue: a.pekerja,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Pekerja', border: OutlineInputBorder()),
                          items: _pekerjaList
                              .map((p) => DropdownMenuItem(value: p, child: Text(p.fullName)))
                              .toList(),
                          onChanged: (p) => setState(() { a.pekerja = p; }),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: a.porsiCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Porsi', border: OutlineInputBorder(), suffixText: 'ha'),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.remove_circle_outline, color: AppColors.danger),
                        onPressed: () => setState(() {
                          _ancakInputs.removeAt(i).porsiCtrl.dispose();
                        }),
                      ),
                    ],
                  ),
                );
              }),
              OutlinedButton.icon(
                onPressed: _pekerjaList.isEmpty ? null : () => setState(() { _ancakInputs.add(_AncakInput()); }),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Pekerja'),
              ),
              const SizedBox(height: AppSpacing.md),
              _submitButton('Simpan Data Historis', _historisLoading, _submitHistoris),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSertifikatTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, AppSpacing.md, AppSpacing.screenH, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.headingMenuSertifikat, style: AppTextStyles.headingSmall),
          const SizedBox(height: AppSpacing.md),
          NavMenuCard(
            icon: Icons.fact_check,
            title: 'Verifikasi Sertifikat',
            onTap: () => _push(const AdminVerifikasiScreen()),
          ),
          NavMenuCard(
            icon: Icons.warning_amber,
            title: 'Alert Sertifikat',
            onTap: () => _push(const AdminAlertScreen()),
          ),
          NavMenuCard(
            icon: Icons.file_download,
            title: 'Ekspor Program (Kredit Bank/PSR)',
            onTap: () => _push(const AdminEksporScreen()),
          ),
        ],
      ),
    );
  }

  Widget _buildKoperasiTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, AppSpacing.md, AppSpacing.screenH, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.headingMenuKoperasi, style: AppTextStyles.headingSmall),
          const SizedBox(height: AppSpacing.md),
          NavMenuCard(
            icon: Icons.groups,
            title: AppStrings.judulDashboardKoperasi,
            subtitle: AppStrings.subJudulDashboardKoperasi,
            onTap: () => _push(const AdminKoperasiScreen()),
          ),
          NavMenuCard(
            icon: Icons.badge_outlined,
            title: AppStrings.btnKelolaKemitraan,
            subtitle: AppStrings.subJudulKemitraan,
            onTap: () => _push(const AdminKemitraanScreen()),
          ),
          NavMenuCard(
            icon: Icons.receipt_long_outlined,
            title: AppStrings.btnDistribusiPt,
            subtitle: AppStrings.subJudulDistribusiPt,
            onTap: () => _push(const AdminDistribusiScreen()),
          ),
          NavMenuCard(
            icon: Icons.savings_outlined,
            title: AppStrings.btnSimpananAnggota,
            subtitle: AppStrings.subJudulSimpanan,
            onTap: () => _push(const AdminSimpananScreen()),
          ),
          NavMenuCard(
            icon: Icons.pie_chart_outline,
            title: AppStrings.btnShuFinal,
            subtitle: AppStrings.subJudulShu,
            onTap: () => _push(const AdminShuScreen()),
          ),
          NavMenuCard(
            icon: Icons.inventory_2_outlined,
            title: AppStrings.btnGudangSaprotan,
            subtitle: AppStrings.subJudulSaprotan,
            onTap: () => _push(const AdminSaprotanScreen()),
          ),
          NavMenuCard(
            icon: Icons.request_quote_outlined,
            title: AppStrings.btnKelolaPinjaman,
            subtitle: AppStrings.subJudulPinjaman,
            onTap: () => _push(const AdminPinjamanScreen()),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required List<Widget> children}) {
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
          Text(title, style: AppTextStyles.headingSmall),
          const Divider(height: AppSpacing.xl2),
          ...children,
        ],
      ),
    );
  }

  Widget _dateRow(String label, DateTime value, void Function(DateTime) onChanged) {
    return InkWell(
      onTap: () async {
        final picked = await _pickDate(value);
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_fmt(value)),
            const Icon(Icons.calendar_today, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _submitButton(String label, bool loading, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(height: 20, width: 20,
                child: CircularProgressIndicator(color: AppColors.textOnPrimary, strokeWidth: 2))
            : Text(label),
      ),
    );
  }
}
