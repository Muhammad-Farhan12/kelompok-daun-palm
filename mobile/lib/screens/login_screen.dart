import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'admin_dashboard_screen.dart';
import 'complete_email_screen.dart';
import 'dashboard_screen.dart';
import 'forgot_password_screen.dart';
import 'timbang_screen.dart';
import 'register_screen.dart';
import 'register_mandor_screen.dart';

enum LoginRole { pemilik, mandor, admin }

extension on LoginRole {
  String get backendRole {
    switch (this) {
      case LoginRole.pemilik: return 'owner';
      case LoginRole.mandor: return 'mandor';
      case LoginRole.admin: return 'admin';
    }
  }

  String get title {
    switch (this) {
      case LoginRole.pemilik: return 'Login Pemilik Kebun';
      case LoginRole.mandor: return 'Login Mandor';
      case LoginRole.admin: return 'Login Admin / PT';
    }
  }

  Color get accent {
    switch (this) {
      case LoginRole.pemilik: return const Color(0xFF2E7D32);
      case LoginRole.mandor: return const Color(0xFF633806);
      case LoginRole.admin: return const Color(0xFF37474F);
    }
  }

  String get mismatchMessage {
    switch (this) {
      case LoginRole.pemilik: return 'Akun ini bukan akun Pemilik Kebun';
      case LoginRole.mandor: return 'Akun ini bukan akun Mandor';
      case LoginRole.admin: return 'Akun ini bukan akun Admin';
    }
  }
}

class LoginScreen extends StatefulWidget {
  final LoginRole role;
  const LoginScreen({super.key, required this.role});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await ApiService.login(
        _usernameCtrl.text.trim(),
        _passwordCtrl.text,
      );
      if (res['token'] == null) throw Exception(res['error'] ?? 'Login gagal');
      if (res['role'] != widget.role.backendRole) {
        throw Exception(widget.role.mismatchMessage);
      }

      await AuthService.saveAuth(res['token'], res['role']);
      if (!mounted) return;

      final Widget normalDest = switch (widget.role) {
        LoginRole.mandor => const TimbangScreen(),
        LoginRole.admin => const AdminDashboardScreen(),
        LoginRole.pemilik => const DashboardScreen(),
      };

      // Akun lama (dibuat sebelum kolom email ada) dipaksa melengkapi email dulu.
      // Kalau offline, biarkan langsung masuk (fail-open) — jangan sampai melanggar
      // aturan offline-first untuk Mandor.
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
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); });
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.role.accent;
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, foregroundColor: Colors.black87),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/icon/PALM.png', height: 80),
              const SizedBox(height: 12),
              Text(widget.role.title, style: TextStyle(color: Colors.grey[700], fontSize: 15)),
              const SizedBox(height: 48),
              TextField(
                controller: _usernameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock),
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _login(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    padding: const EdgeInsets.all(16),
                  ),
                  child: _loading
                      ? const SizedBox(height: 20, width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Masuk', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
                ),
                child: const Text('Lupa Password?'),
              ),
              if (widget.role != LoginRole.admin) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => widget.role == LoginRole.pemilik
                          ? const RegisterScreen()
                          : const RegisterMandorScreen(),
                    ),
                  ),
                  child: Text(widget.role == LoginRole.pemilik
                      ? 'Daftar sebagai Pemilik Kebun'
                      : 'Daftar sebagai Mandor'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
