import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'screens/complete_email_screen.dart';
import 'screens/role_select_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/timbang_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    if (kSupabaseUrl.isNotEmpty && kSupabaseAnonKey.isNotEmpty) {
      await Supabase.initialize(
        url: kSupabaseUrl,
        anonKey: kSupabaseAnonKey,
      );
    }
  } catch (e, st) {
    debugPrint('[main] Supabase initialize error: $e\n$st');
  }

  runApp(const PalmApp());
}

class PalmApp extends StatelessWidget {
  const PalmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PALM',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      home: const _SplashRouter(),
    );
  }
}

class _SplashRouter extends StatefulWidget {
  const _SplashRouter();

  @override
  State<_SplashRouter> createState() => _SplashRouterState();
}

class _SplashRouterState extends State<_SplashRouter> {
  @override
  void initState() {
    super.initState();
    _route();
  }

  Future<void> _route() async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    if (!await AuthService.isLoggedIn()) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const RoleSelectScreen()));
      return;
    }

    final role = await AuthService.getRole();
    final normalDest = role == 'mandor' ? const TimbangScreen() : const DashboardScreen();

    // Sama seperti di login_screen.dart: paksa lengkapi email untuk akun lama,
    // tapi fail-open kalau offline supaya Mandor tetap bisa kerja offline-first.
    Widget dest = normalDest;
    try {
      final me = await ApiService.getMe();
      if (me['email'] == null) {
        dest = CompleteEmailScreen(destination: normalDest);
      }
    } catch (_) {
      dest = normalDest;
    }

    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => dest));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('PALM',
                style: TextStyle(
                    fontSize: 48, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
            SizedBox(height: 8),
            Text('Palm Agro Ledger & Management',
                style: TextStyle(color: Colors.grey)),
            SizedBox(height: 40),
            CircularProgressIndicator(color: Color(0xFF2E7D32)),
          ],
        ),
      ),
    );
  }
}
