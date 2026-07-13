import 'package:flutter/material.dart';
import 'login_screen.dart';

class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/icon/PALM.png', height: 96),
              const SizedBox(height: 12),
              const Text('Palm Agro Ledger & Management',
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 12),
              const Text('Masuk sebagai:', style: TextStyle(fontSize: 16, color: Colors.black54)),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen(role: LoginRole.pemilik)),
                  ),
                  icon: const Icon(Icons.eco, color: Colors.white),
                  label: const Text('Pemilik Kebun', style: TextStyle(color: Colors.white, fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen(role: LoginRole.mandor)),
                  ),
                  icon: const Icon(Icons.agriculture, color: Colors.white),
                  label: const Text('Mandor', style: TextStyle(color: Colors.white, fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF633806),
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen(role: LoginRole.admin)),
                  ),
                  icon: const Icon(Icons.admin_panel_settings, color: Color(0xFF37474F)),
                  label: const Text('Admin / PT', style: TextStyle(color: Color(0xFF37474F), fontSize: 16)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF37474F)),
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
