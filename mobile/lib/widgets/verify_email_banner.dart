import 'package:flutter/material.dart';
import '../screens/verify_email_screen.dart';

class VerifyEmailBanner extends StatelessWidget {
  final bool emailVerified;
  final VoidCallback onVerified;
  const VerifyEmailBanner({super.key, required this.emailVerified, required this.onVerified});

  @override
  Widget build(BuildContext context) {
    if (emailVerified) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      color: Colors.amber[800],
      child: Row(
        children: [
          const Icon(Icons.mark_email_unread_outlined, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Email belum diverifikasi',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: () async {
              final verified = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const VerifyEmailScreen(canSkip: true)),
              );
              if (verified == true) onVerified();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Verifikasi', style: TextStyle(decoration: TextDecoration.underline)),
          ),
        ],
      ),
    );
  }
}
