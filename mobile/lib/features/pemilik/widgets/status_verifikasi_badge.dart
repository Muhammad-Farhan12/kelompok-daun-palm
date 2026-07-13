import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_radius.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';

class StatusVerifikasiBadge extends StatelessWidget {
  final String status;
  const StatusVerifikasiBadge({super.key, required this.status});

  (String, Color, Color) _style() {
    switch (status) {
      case 'verified':
        return (AppStrings.badgeStatusVerified, AppColors.success, AppColors.successSurface);
      case 'ditolak':
        return (AppStrings.badgeStatusDitolak, AppColors.danger, AppColors.dangerSurface);
      case 'perlu_perbaikan':
        return (AppStrings.badgeStatusPerluPerbaikan, AppColors.warning, AppColors.warningSurface);
      default:
        return (AppStrings.badgeStatusPending, AppColors.info, AppColors.infoSurface);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = _style();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.badge)),
      child: Text(label, style: AppTextStyles.labelSmall.copyWith(color: fg)),
    );
  }
}
