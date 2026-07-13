import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _currentPassCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  bool _pinStep = false;
  bool _loading = false;
  String? _error;
  String? _info;

  Future<void> _requestPin() async {
    setState(() { _loading = true; _error = null; _info = null; });
    try {
      await ApiService.requestChangePasswordPin(_currentPassCtrl.text);
      if (!mounted) return;
      setState(() { _pinStep = true; _info = 'Kode telah dikirim ke email Anda'; });
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); });
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  Future<void> _resendPin() async {
    setState(() { _loading = true; _error = null; _info = null; });
    try {
      await ApiService.requestChangePasswordPin(_currentPassCtrl.text);
      if (mounted) setState(() { _info = 'Kode baru telah dikirim'; });
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); });
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  Future<void> _confirm() async {
    setState(() { _loading = true; _error = null; _info = null; });
    try {
      await ApiService.confirmChangePassword(
        pin: _pinCtrl.text.trim(),
        newPassword: _newPassCtrl.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password berhasil diganti')),
      );
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); });
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  @override
  void dispose() {
    _currentPassCtrl.dispose();
    _pinCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ganti Password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _currentPassCtrl,
                enabled: !_pinStep,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password Saat Ini', border: OutlineInputBorder()),
              ),
              if (_pinStep) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _pinCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, letterSpacing: 8),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                      labelText: 'Kode PIN', counterText: '', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _newPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password Baru', border: OutlineInputBorder()),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              if (_info != null) ...[
                const SizedBox(height: 12),
                Text(_info!, style: const TextStyle(color: Colors.green)),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loading ? null : (_pinStep ? _confirm : _requestPin),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  padding: const EdgeInsets.all(16),
                ),
                child: _loading
                    ? const SizedBox(height: 20, width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(_pinStep ? 'Simpan Password Baru' : 'Kirim Kode Verifikasi',
                        style: const TextStyle(color: Colors.white, fontSize: 16)),
              ),
              if (_pinStep) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _loading ? null : _resendPin,
                  child: const Text('Kirim Ulang Kode'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
