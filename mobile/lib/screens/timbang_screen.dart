import 'dart:async';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../core/constants/app_strings.dart';
import '../models/lahan.dart';
import '../models/pekerja.dart';
import '../models/price.dart';
import '../models/sesi_panen.dart';
import '../models/tarif_borongan.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/offline_queue_service.dart';
import '../services/sync_service.dart';
import '../utils/calculator.dart';
import '../utils/date_helper.dart';
import '../widgets/offline_banner.dart';
import '../widgets/upah_calc_card.dart';
import '../widgets/verify_email_banner.dart';
import 'change_password_screen.dart';
import 'role_select_screen.dart';

class TimbangScreen extends StatefulWidget {
  const TimbangScreen({super.key});

  @override
  State<TimbangScreen> createState() => _TimbangScreenState();
}

class _AncakInput {
  Pekerja? pekerja;
  final porsiCtrl = TextEditingController();
}

class _TimbangScreenState extends State<TimbangScreen> {
  final _brutoCtrl = TextEditingController();
  final _taraCtrl = TextEditingController();
  final _pekerjaBaruCtrl = TextEditingController();

  List<Lahan> _lahanList = [];
  Lahan? _lahan;
  List<Pekerja> _pekerjaList = [];
  final List<_AncakInput> _ancakInputs = [];

  Price? _price;
  TarifBorongan? _tarif;
  bool _isOnline = true;
  bool _loading = false;
  bool _loadingLahan = true;
  bool _saved = false;
  Timer? _autosaveTimer;
  int _remainingSec = 20 * 60;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool? _emailVerified;

  double get _bruto => double.tryParse(_brutoCtrl.text) ?? 0;
  double get _tara => double.tryParse(_taraCtrl.text) ?? 0;
  double get _neto => Calculator.neto(_bruto, _tara);
  double get _nilaiJual => Calculator.nilaiJual(_neto, _price?.hargaPerKg ?? 0);
  double get _totalLuasHa => _ancakInputs.fold(
      0.0, (s, a) => s + (double.tryParse(a.porsiCtrl.text) ?? 0));
  double get _upahMandor => Calculator.upahMandor(_totalLuasHa, _tarif?.tarifMandorPerHa ?? 0);

  @override
  void initState() {
    super.initState();
    _loadLahan();
    _setupConnectivity();
    _loadEmailStatus();
    for (final c in [_brutoCtrl, _taraCtrl]) {
      c.addListener(_onInput);
    }
  }

  Future<void> _loadEmailStatus() async {
    try {
      final me = await ApiService.getMe();
      if (mounted) setState(() { _emailVerified = me['email_verified'] == true; });
    } catch (_) {
      // Offline atau gagal — biarkan saja, ini hanya reminder, bukan blocker.
    }
  }

  void _onInput() {
    if (!_saved && _autosaveTimer == null &&
        (_brutoCtrl.text.isNotEmpty || _taraCtrl.text.isNotEmpty)) {
      _startTimer();
    }
    setState(() {});
  }

  void _startTimer() {
    _remainingSec = 20 * 60;
    _autosaveTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() { _remainingSec--; });
      if (_remainingSec <= 0) {
        t.cancel();
        _autosaveTimer = null;
        _saveSession();
      }
    });
  }

  Future<void> _loadLahan() async {
    setState(() { _loadingLahan = true; });
    try {
      final list = await ApiService.getLahan();
      final lahanList = list.map((e) => Lahan.fromJson(e)).toList();
      setState(() {
        _lahanList = lahanList;
        _lahan = lahanList.isNotEmpty ? lahanList.first : null;
        _loadingLahan = false;
      });
      if (_lahan != null) await _loadLahanData();
    } catch (_) {
      setState(() { _loadingLahan = false; });
    }
  }

  Future<void> _loadLahanData() async {
    if (_lahan == null) return;
    try {
      final data = await ApiService.getPriceToday();
      if (mounted) setState(() { _price = Price.fromJson(data); });
    } catch (_) {}
    try {
      final data = await ApiService.getTarifAktif(_lahan!.id);
      if (mounted) setState(() { _tarif = TarifBorongan.fromJson(data); });
    } catch (_) {}
    try {
      final list = await ApiService.getPekerja(_lahan!.id);
      if (mounted) setState(() { _pekerjaList = list.map((e) => Pekerja.fromJson(e)).toList(); });
    } catch (_) {}
  }

  void _setupConnectivity() async {
    final results = await Connectivity().checkConnectivity();
    setState(() { _isOnline = !results.contains(ConnectivityResult.none); });

    _connectivitySub = SyncService.connectivityStream.listen((results) async {
      final online = !results.contains(ConnectivityResult.none);
      if (mounted) setState(() { _isOnline = online; });
      if (online) {
        final n = await SyncService.syncPendingQueue();
        if (n > 0 && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$n sesi berhasil disinkronisasi')),
          );
        }
      }
    });
  }

  void _addAncakRow() {
    setState(() { _ancakInputs.add(_AncakInput()); });
  }

  void _removeAncakRow(int index) {
    setState(() { _ancakInputs.removeAt(index).porsiCtrl.dispose(); });
  }

  Future<void> _addPekerjaBaru() async {
    final nama = _pekerjaBaruCtrl.text.trim();
    if (nama.isEmpty || _lahan == null) return;
    try {
      final created = await ApiService.createPekerja(_lahan!.id, nama);
      final pekerja = Pekerja.fromJson(created);
      setState(() {
        _pekerjaList.add(pekerja);
        _pekerjaBaruCtrl.clear();
      });
    } catch (_) {
      _showSnack('Gagal menambah pekerja');
    }
  }

  Future<void> _saveSession() async {
    if (_bruto <= 0 || _tara <= 0 || _lahan == null) return;
    final ancak = _ancakInputs
        .where((a) => a.pekerja != null && (double.tryParse(a.porsiCtrl.text) ?? 0) > 0)
        .map((a) => AncakEntry(
              pekerjaId: a.pekerja!.id,
              pekerjaNama: a.pekerja!.fullName,
              porsiHa: double.parse(a.porsiCtrl.text),
            ))
        .toList();

    setState(() { _loading = true; });

    final session = SesiPanen(
      localId: DateTime.now().millisecondsSinceEpoch.toString(),
      lahanId: _lahan!.id,
      lahanNama: _lahan!.nama,
      brutoKg: _bruto,
      taraKg: _tara,
      ancak: ancak,
      sessionDate: DateHelper.today(),
    );

    var rejected = false;

    if (_isOnline) {
      try {
        await ApiService.submitHarvest(session.toApiJson());
        if (mounted) _showSnack('Data berhasil dikirim ke server');
      } on ApiException catch (e) {
        // Ditolak server (data tidak valid) — retry offline tidak akan membantu,
        // jadi tampilkan pesan aslinya, bukan disimpan offline diam-diam.
        rejected = true;
        if (mounted) _showSnack('Gagal disimpan: ${e.message}');
      } catch (_) {
        await OfflineQueueService.add(session);
        if (mounted) _showSnack('Gagal kirim, disimpan offline');
      }
    } else {
      await OfflineQueueService.add(session);
      if (mounted) _showSnack('Disimpan offline, akan sync saat online');
    }

    if (mounted) setState(() { _saved = !rejected; _loading = false; });
  }

  void _showSnack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  void _reset() {
    _autosaveTimer?.cancel();
    _autosaveTimer = null;
    _brutoCtrl.clear();
    _taraCtrl.clear();
    for (final a in _ancakInputs) { a.porsiCtrl.dispose(); }
    _ancakInputs.clear();
    setState(() { _saved = false; _remainingSec = 20 * 60; });
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _connectivitySub?.cancel();
    _brutoCtrl.dispose();
    _taraCtrl.dispose();
    _pekerjaBaruCtrl.dispose();
    for (final a in _ancakInputs) { a.porsiCtrl.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Timbangan TPS'),
        backgroundColor: const Color(0xFF2E7D32),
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
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
          : _lahanList.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Anda belum ditugaskan ke lahan manapun. Hubungi Pemilik Kebun Anda.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      OfflineBanner(isOnline: _isOnline),
                      if (_emailVerified == false)
                        VerifyEmailBanner(
                          emailVerified: false,
                          onVerified: () => setState(() { _emailVerified = true; }),
                        ),
                      if (_autosaveTimer != null && !_saved) ...[
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: _remainingSec / (20 * 60),
                          backgroundColor: Colors.grey[200],
                          color: Colors.orange,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Autosave dalam ${_remainingSec ~/ 60}:${(_remainingSec % 60).toString().padLeft(2, '0')}',
                          style: const TextStyle(fontSize: 12, color: Colors.orange),
                        ),
                      ],
                      const SizedBox(height: 16),
                      DropdownButtonFormField<Lahan>(
                        initialValue: _lahan,
                        decoration: const InputDecoration(
                            labelText: 'Lahan', border: OutlineInputBorder()),
                        items: _lahanList
                            .map((l) => DropdownMenuItem(value: l, child: Text(l.nama)))
                            .toList(),
                        onChanged: _saved ? null : (l) async {
                          setState(() { _lahan = l; _pekerjaList = []; });
                          await _loadLahanData();
                        },
                      ),
                      const SizedBox(height: 12),
                      if (_price != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.price_change, color: Color(0xFF2E7D32)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${AppStrings.labelHargaDasarKoperasi}: Rp ${_price!.hargaPerKg.toStringAsFixed(0)}/kg',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.info_outline, size: 18, color: Color(0xFF2E7D32)),
                                tooltip: AppStrings.tooltipHargaDasarKoperasi,
                                onPressed: () => showDialog(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: Text(AppStrings.labelHargaDasarKoperasi),
                                    content: Text(AppStrings.tooltipHargaDasarKoperasi),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(dialogContext),
                                        child: Text(AppStrings.btnBatal),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      TextField(
                        controller: _brutoCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Berat Kotor / Bruto',
                            border: OutlineInputBorder(),
                            suffixText: 'kg'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _taraCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Berat Truk Kosong / Tara',
                            border: OutlineInputBorder(),
                            suffixText: 'kg'),
                      ),
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Pekerja & Porsi Ancak (ha)',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[800])),
                      ),
                      const SizedBox(height: 8),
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
                                  decoration: const InputDecoration(
                                      labelText: 'Pekerja', border: OutlineInputBorder()),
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
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                onPressed: () => _removeAncakRow(i),
                              ),
                            ],
                          ),
                        );
                      }),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _pekerjaList.isEmpty ? null : _addAncakRow,
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah Pekerja ke Sesi'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _pekerjaBaruCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Nama pekerja baru', border: OutlineInputBorder()),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _addPekerjaBaru,
                            child: const Text('Daftarkan'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      UpahCalcCard(
                        netoKg: _neto,
                        hargaPerKg: _price?.hargaPerKg ?? 0,
                        nilaiJual: _nilaiJual,
                        totalLuasHa: _totalLuasHa,
                        tarifMandorPerHa: _tarif?.tarifMandorPerHa ?? 0,
                        upahMandor: _upahMandor,
                        ancak: _ancakInputs
                            .where((a) => a.pekerja != null && (double.tryParse(a.porsiCtrl.text) ?? 0) > 0)
                            .map((a) => AncakEntry(
                                  pekerjaId: a.pekerja!.id,
                                  pekerjaNama: a.pekerja!.fullName,
                                  porsiHa: double.parse(a.porsiCtrl.text),
                                ))
                            .toList(),
                        tarifPekerjaPerHa: _tarif?.tarifPekerjaPerHa ?? 0,
                      ),
                      const SizedBox(height: 24),
                      if (_saved) ...[
                        const Icon(Icons.check_circle_outline, color: Colors.green, size: 56),
                        const SizedBox(height: 8),
                        const Text('Data tersimpan!',
                            style: TextStyle(color: Colors.green, fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _reset,
                          icon: const Icon(Icons.add),
                          label: const Text('Input Sesi Baru'),
                        ),
                      ] else ...[
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _loading ? null : _saveSession,
                            icon: _loading
                                ? const SizedBox(height: 20, width: 20,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.save, color: Colors.white),
                            label: Text(_loading ? 'Menyimpan...' : 'Simpan & Kirim',
                                style: const TextStyle(color: Colors.white, fontSize: 16)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2E7D32),
                              padding: const EdgeInsets.all(16),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
