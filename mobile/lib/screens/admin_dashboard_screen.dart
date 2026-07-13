import 'package:flutter/material.dart';
import '../models/pekerja.dart';
import '../models/sesi_panen.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../widgets/verify_email_banner.dart';
import 'admin_alert_screen.dart';
import 'admin_ekspor_screen.dart';
import 'admin_verifikasi_screen.dart';
import 'change_password_screen.dart';
import 'role_select_screen.dart';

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
    if (harga == null || harga <= 0) return _showSnack('Isi harga TBS/kg yang valid');
    setState(() { _hargaLoading = true; });
    try {
      await ApiService.setHargaTbs(hargaPerKg: harga, berlakuDari: _fmt(_hargaTanggal));
      _showSnack('Harga TBS berhasil diset');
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
    const accent = Color(0xFF37474F);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin / PT'),
        backgroundColor: accent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.password),
            tooltip: 'Ganti Password',
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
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
          ? const Center(child: CircularProgressIndicator(color: accent))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_emailVerified == false)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: VerifyEmailBanner(
                        emailVerified: false,
                        onVerified: () => setState(() { _emailVerified = true; }),
                      ),
                    ),
                  _sectionCard(
                    title: 'Set Harga TBS/kg',
                    children: [
                      TextField(
                        controller: _hargaCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Harga per kg', border: OutlineInputBorder(), prefixText: 'Rp '),
                      ),
                      const SizedBox(height: 12),
                      _dateRow('Berlaku dari', _hargaTanggal, (d) => setState(() { _hargaTanggal = d; })),
                      const SizedBox(height: 12),
                      _submitButton('Simpan Harga', _hargaLoading, _submitHarga, accent),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _sectionCard(
                    title: 'Sertifikat Tanah',
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => const AdminVerifikasiScreen())),
                        icon: const Icon(Icons.fact_check),
                        label: const Text('Verifikasi Sertifikat'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => const AdminAlertScreen())),
                        icon: const Icon(Icons.warning_amber),
                        label: const Text('Alert Sertifikat'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => const AdminEksporScreen())),
                        icon: const Icon(Icons.file_download),
                        label: const Text('Ekspor Program (Kredit Bank/PSR)'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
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
                      const SizedBox(height: 12),
                      TextField(
                        controller: _tarifPekerjaCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Tarif Pekerja/ha', border: OutlineInputBorder(), prefixText: 'Rp '),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _tarifMandorCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Tarif Mandor/ha', border: OutlineInputBorder(), prefixText: 'Rp '),
                      ),
                      const SizedBox(height: 12),
                      _dateRow('Berlaku dari', _tarifTanggal, (d) => setState(() { _tarifTanggal = d; })),
                      const SizedBox(height: 12),
                      _submitButton('Simpan Tarif', _tarifLoading, _submitTarif, accent),
                    ],
                  ),
                  const SizedBox(height: 20),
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
                      const SizedBox(height: 12),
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
                      const SizedBox(height: 12),
                      _dateRow('Tanggal panen', _historisTanggal, (d) => setState(() { _historisTanggal = d; })),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _brutoCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Berat Bruto', border: OutlineInputBorder(), suffixText: 'kg'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _taraCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Berat Tara', border: OutlineInputBorder(), suffixText: 'kg'),
                      ),
                      const SizedBox(height: 12),
                      ..._ancakInputs.asMap().entries.map((entry) {
                        final i = entry.key;
                        final a = entry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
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
                              const SizedBox(width: 8),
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
                                icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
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
                      const SizedBox(height: 12),
                      _submitButton('Simpan Data Historis', _historisLoading, _submitHistoris, accent),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _sectionCard({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const Divider(),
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

  Widget _submitButton(String label, bool loading, VoidCallback onPressed, Color color) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.all(14)),
        child: loading
            ? const SizedBox(height: 20, width: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Text(label, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}
