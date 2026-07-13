import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_radius.dart';
import '../core/constants/app_spacing.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/app_text_styles.dart';
import '../services/api_service.dart';

class AdminEksporScreen extends StatefulWidget {
  const AdminEksporScreen({super.key});

  @override
  State<AdminEksporScreen> createState() => _AdminEksporScreenState();
}

class _AdminEksporScreenState extends State<AdminEksporScreen> {
  bool _loading = false;

  Future<void> _ekspor(Future<String> Function() fetcher, String judul) async {
    setState(() => _loading = true);
    try {
      final csv = await fetcher();
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(judul),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(child: SelectableText(csv, style: AppTextStyles.bodySmall)),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csv));
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text(AppStrings.successDisalinKeClipboard)),
                  );
                }
              },
              child: Text(AppStrings.btnSalinKeClipboard),
            ),
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(AppStrings.btnBatal)),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.judulEksporProgram, style: AppTextStyles.headingLarge.copyWith(color: AppColors.textOnPrimary)),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenH),
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _loading ? null : () => _ekspor(ApiService.getEksporKreditBankCsv, AppStrings.btnEksporKreditBank),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                ),
                child: Text(AppStrings.btnEksporKreditBank, style: AppTextStyles.buttonLarge),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _loading ? null : () => _ekspor(ApiService.getEksporPsrCsv, AppStrings.btnEksporPsr),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryMid,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
                ),
                child: Text(AppStrings.btnEksporPsr, style: AppTextStyles.buttonLarge),
              ),
            ),
            if (_loading) ...[
              const SizedBox(height: AppSpacing.lg),
              const CircularProgressIndicator(color: AppColors.primary),
            ],
          ],
        ),
      ),
    );
  }
}
