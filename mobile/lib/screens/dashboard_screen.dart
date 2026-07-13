import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../utils/date_helper.dart';
import '../widgets/dashboard_chart_tabs.dart';
import '../widgets/verify_email_banner.dart';
import 'chatbot_screen.dart';
import 'change_password_screen.dart';
import 'kelola_lahan_screen.dart';
import 'role_select_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<dynamic> _sessions = [];
  bool _loading = true;
  String? _error;
  bool? _emailVerified;

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadEmailStatus();
  }

  Future<void> _loadEmailStatus() async {
    try {
      final me = await ApiService.getMe();
      if (mounted) setState(() { _emailVerified = me['email_verified'] == true; });
    } catch (_) {
      // Diamkan saja (mis. sedang offline) — banner cukup tidak ditampilkan.
    }
  }

  Future<void> _loadData() async {
    setState(() { _loading = true; _error = null; });
    try {
      final sessions = await ApiService.getDashboard();
      setState(() {
        _sessions = sessions;
        _loading = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  double get _totalNeto =>
      _sessions.fold(0.0, (s, e) => s + ((e['berat_bersih_kg'] as num?)?.toDouble() ?? 0));
  double get _totalNilaiJual =>
      _sessions.fold(0.0, (s, e) => s + ((e['nilai_jual'] as num?)?.toDouble() ?? 0));
  double get _totalUpahMandor =>
      _sessions.fold(0.0, (s, e) => s + ((e['upah_mandor'] as num?)?.toDouble() ?? 0));
  int get _totalSesi => _sessions.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Pemilik'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.landscape),
            tooltip: 'Kelola Lahan',
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const KelolaLahanScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            tooltip: 'AI Chatbot',
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const ChatbotScreen())),
          ),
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
      body: Column(
        children: [
          if (_emailVerified == false)
            VerifyEmailBanner(
              emailVerified: false,
              onVerified: () => setState(() { _emailVerified = true; }),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
                : _error != null
                    ? Center(child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_error!, style: const TextStyle(color: Colors.red)),
                          const SizedBox(height: 12),
                          ElevatedButton(onPressed: _loadData, child: const Text('Coba Lagi')),
                        ],
                      ))
                    : RefreshIndicator(
                  onRefresh: _loadData,
                  color: const Color(0xFF2E7D32),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          _Card(label: 'Total Neto', value: '${_totalNeto.toStringAsFixed(0)} kg'),
                          const SizedBox(width: 12),
                          _Card(label: 'Total Sesi', value: '$_totalSesi sesi'),
                        ]),
                        const SizedBox(height: 12),
                        Row(children: [
                          _Card(label: 'Nilai Jual', value: 'Rp ${_totalNilaiJual.toStringAsFixed(0)}'),
                          const SizedBox(width: 12),
                          _Card(label: 'Upah Mandor', value: 'Rp ${_totalUpahMandor.toStringAsFixed(0)}'),
                        ]),
                        const SizedBox(height: 20),
                        const Text('Grafik',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const DashboardChartTabs(),
                        const SizedBox(height: 20),
                        const Text('Riwayat Panen',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        if (_sessions.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(32),
                              child: Text('Belum ada data panen', style: TextStyle(color: Colors.grey)),
                            ),
                          )
                        else
                          ..._sessions.map((s) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFF2E7D32),
                                child: Icon(Icons.grass, color: Colors.white, size: 20),
                              ),
                              title: Text(
                                '${s['lahan']?['nama'] ?? '-'} · ${DateHelper.format(s['tanggal_panen'] ?? '')}'),
                              subtitle: Text(
                                'Neto: ${s['berat_bersih_kg']} kg  |  Luas ancak: ${s['total_luas_ha']} ha'),
                              trailing: Text(
                                'Rp ${(s['nilai_jual'] as num?)?.toStringAsFixed(0) ?? '-'}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                              ),
                            ),
                          )),
                      ],
                    ),
                  ),
                ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String label;
  final String value;

  const _Card({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green[50],
        border: Border.all(color: Colors.green[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
    );
    return Expanded(child: card);
  }
}
