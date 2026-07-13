import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _pinStep = false;
  bool _loading = false;
  String? _error;
  String? _info;

  Future<void> _requestPin() async {
    setState(() { _loading = true; _error = null; _info = null; });
    try {
      await ApiService.forgotPasswordRequest(_emailCtrl.text.trim());
      if (!mounted) return;
      setState(() { _pinStep = true; _info = 'Jika email terdaftar, kode telah dikirim'; });
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); });
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  Future<void> _resendPin() async {
    setState(() { _loading = true; _error = null; _info = null; });
    try {
      await ApiService.forgotPasswordRequest(_emailCtrl.text.trim());
      if (mounted) setState(() { _info = 'Kode baru telah dikirim'; });
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); });
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  Future<void> _resetPassword() async {
    setState(() { _loading = true; _error = null; _info = null; });
    try {
      await ApiService.forgotPasswordReset(
        email: _emailCtrl.text.trim(),
        pin: _pinCtrl.text.trim(),
        newPassword: _passCtrl.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password berhasil diganti, silakan login')),
      );
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); });
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pinCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _emailCtrl,
                enabled: !_pinStep,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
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
                  controller: _passCtrl,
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
                onPressed: _loading ? null : (_pinStep ? _resetPassword : _requestPin),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  padding: const EdgeInsets.all(16),
                ),
                child: _loading
                    ? const SizedBox(height: 20, width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(_pinStep ? 'Reset Password' : 'Kirim Kode',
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
