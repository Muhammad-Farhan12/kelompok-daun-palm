import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../core/utils/currency_formatter.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../utils/date_helper.dart';
import '../widgets/dashboard_chart_tabs.dart';
import '../widgets/nav_menu_card.dart';
import '../widgets/status_koperasi_card.dart';
import '../widgets/verify_email_banner.dart';
import 'ajukan_pinjaman_screen.dart';
import 'chatbot_screen.dart';
import 'change_password_screen.dart';
import 'kelola_lahan_screen.dart';
import 'pinjaman_saya_screen.dart';
import 'profil_keanggotaan_screen.dart';
import 'role_select_screen.dart';
import 'shu_saya_screen.dart';
import 'simpanan_saya_screen.dart';

// Dashboard Pemilik — direstrukturisasi jadi 3 tab utama (17 Jul 2026): Ringkasan
// (stat panen + grafik + riwayat), Koperasi (status kontribusi + profil keanggotaan),
// Keuangan (simpanan/SHU/pinjaman) — menggantikan AppBar icon + popup menu yang
// sebelumnya menampung semua fitur Fase 2. Kelola Lahan & Asisten AI tetap ikon
// AppBar karena keduanya alur kerja terpisah (CRUD lahan, percakapan chat), bukan
// konten ringkasan dashboard.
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

  void _push(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text('Dashboard Pemilik',
              style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          actions: [
            IconButton(
              icon: const Icon(Icons.landscape),
              tooltip: 'Kelola Lahan',
              onPressed: () => _push(const KelolaLahanScreen()),
            ),
            IconButton(
              icon: const Icon(Icons.chat_bubble_outline),
              tooltip: 'AI Chatbot',
              onPressed: () => _push(const ChatbotScreen()),
            ),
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
        body: Column(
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
                  Tab(text: AppStrings.tabRingkasan),
                  Tab(text: AppStrings.tabKoperasi),
                  Tab(text: AppStrings.tabKeuangan),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildRingkasanTab(),
                  _buildKoperasiTab(),
                  _buildKeuanganTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRingkasanTab() {
    return _loading
        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
        : _error != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger)),
                    const SizedBox(height: AppSpacing.md),
                    ElevatedButton(onPressed: _loadData, child: Text(AppStrings.btnCobaLagi)),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadData,
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, 0, AppSpacing.screenH, AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        _StatCard(label: 'Total Neto', value: '${_totalNeto.toStringAsFixed(0)} kg'),
                        const SizedBox(width: AppSpacing.sm),
                        _StatCard(label: 'Total Sesi', value: '$_totalSesi sesi'),
                      ]),
                      const SizedBox(height: AppSpacing.sm),
                      Row(children: [
                        _StatCard(label: 'Nilai Jual', value: formatRupiah(_totalNilaiJual)),
                        const SizedBox(width: AppSpacing.sm),
                        _StatCard(label: 'Upah Mandor', value: formatRupiah(_totalUpahMandor)),
                      ]),
                      const SizedBox(height: AppSpacing.lg),
                      Text('Grafik', style: AppTextStyles.headingSmall),
                      const SizedBox(height: AppSpacing.sm),
                      const DashboardChartTabs(),
                      const SizedBox(height: AppSpacing.lg),
                      Text('Riwayat Panen', style: AppTextStyles.headingSmall),
                      const SizedBox(height: AppSpacing.sm),
                      if (_sessions.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl3),
                            child: Text('Belum ada data panen', style: AppTextStyles.bodyMedium),
                          ),
                        )
                      else
                        ..._sessions.map((s) => Card(
                              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                              color: AppColors.surface,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadius.cardSmall),
                                side: BorderSide(color: AppColors.border),
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.primary,
                                  child: const Icon(Icons.grass, color: AppColors.textOnPrimary, size: 20),
                                ),
                                title: Text(
                                    '${s['lahan']?['nama'] ?? '-'} · ${DateHelper.format(s['tanggal_panen'] ?? '')}',
                                    style: AppTextStyles.bodyLarge),
                                subtitle: Text(
                                  'Neto: ${s['berat_bersih_kg']} kg  |  Luas ancak: ${s['total_luas_ha']} ha',
                                  style: AppTextStyles.bodySmall,
                                ),
                                trailing: Text(
                                  formatRupiah(s['nilai_jual']),
                                  style: AppTextStyles.numberSmall.copyWith(color: AppColors.primary),
                                ),
                              ),
                            )),
                    ],
                  ),
                ),
              );
  }

  Widget _buildKoperasiTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, 0, AppSpacing.screenH, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusKoperasiCard(),
          const SizedBox(height: AppSpacing.lg),
          Text(AppStrings.headingMenuKoperasi, style: AppTextStyles.headingSmall),
          const SizedBox(height: AppSpacing.sm),
          NavMenuCard(
            icon: Icons.badge_outlined,
            title: AppStrings.judulProfilKeanggotaan,
            subtitle: AppStrings.subJudulProfilKeanggotaan,
            onTap: () => _push(const ProfilKeanggotaanScreen()),
          ),
        ],
      ),
    );
  }

  Widget _buildKeuanganTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, AppSpacing.md, AppSpacing.screenH, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.headingMenuKeuangan, style: AppTextStyles.headingSmall),
          const SizedBox(height: AppSpacing.sm),
          NavMenuCard(
            icon: Icons.savings_outlined,
            title: AppStrings.judulSimpananSaya,
            subtitle: AppStrings.subJudulSimpananSaya,
            onTap: () => _push(const SimpananSayaScreen()),
          ),
          NavMenuCard(
            icon: Icons.pie_chart_outline,
            title: AppStrings.judulShuSaya,
            subtitle: AppStrings.subJudulShuSaya,
            onTap: () => _push(const ShuSayaScreen()),
          ),
          NavMenuCard(
            icon: Icons.request_quote_outlined,
            title: AppStrings.judulPinjamanSaya,
            subtitle: AppStrings.subJudulPinjamanSaya,
            onTap: () => _push(const PinjamanSayaScreen()),
          ),
          NavMenuCard(
            icon: Icons.add_card_outlined,
            title: AppStrings.btnAjukanPinjaman,
            onTap: () => _push(const AjukanPinjamanScreen()),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;

  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.primarySurface,
          border: Border.all(color: AppColors.primaryBorder),
          borderRadius: BorderRadius.circular(AppRadius.cardSmall),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: AppSpacing.xs),
            Text(value, style: AppTextStyles.numberMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
