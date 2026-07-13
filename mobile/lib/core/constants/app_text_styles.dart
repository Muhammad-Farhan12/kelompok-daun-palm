import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  // ── DISPLAY ── Angka besar, judul hero ────────────────────────────
  static TextStyle displayLarge = GoogleFonts.inter(
    fontSize: 32, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary, height: 1.2,
    letterSpacing: -0.5,
  );

  static TextStyle displaySmall = GoogleFonts.inter(
    fontSize: 24, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.3,
    letterSpacing: -0.3,
  );

  // ── HEADING ── Judul section, judul card ──────────────────────────
  static TextStyle headingLarge = GoogleFonts.inter(
    fontSize: 20, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.4,
  );

  static TextStyle headingMedium = GoogleFonts.inter(
    fontSize: 17, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.4,
  );

  static TextStyle headingSmall = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.5,
  );

  // ── BODY ── Konten utama, deskripsi, label ────────────────────────
  static TextStyle bodyLarge = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w400,
    color: AppColors.textPrimary, height: 1.6,
  );

  static TextStyle bodyMedium = GoogleFonts.inter(
    fontSize: 13, fontWeight: FontWeight.w400,
    color: AppColors.textSecondary, height: 1.6,
  );

  static TextStyle bodySmall = GoogleFonts.inter(
    fontSize: 12, fontWeight: FontWeight.w400,
    color: AppColors.textTertiary, height: 1.5,
  );

  // ── LABEL ── Label form, chip, badge, tab ─────────────────────────
  static TextStyle labelLarge = GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.w500,
    color: AppColors.textPrimary, height: 1.4,
    letterSpacing: 0.1,
  );

  static TextStyle labelMedium = GoogleFonts.inter(
    fontSize: 12, fontWeight: FontWeight.w500,
    color: AppColors.textSecondary, height: 1.4,
    letterSpacing: 0.1,
  );

  static TextStyle labelSmall = GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w500,
    color: AppColors.textTertiary, height: 1.4,
    letterSpacing: 0.5,
  );

  // ── CAPTION ── Timestamp, metadata, keterangan kecil ─────────────
  static TextStyle caption = GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w400,
    color: AppColors.textTertiary, height: 1.4,
  );

  // ── NUMBER ── Angka penting: berat, harga, upah ───────────────────
  static TextStyle numberLarge = GoogleFonts.inter(
    fontSize: 28, fontWeight: FontWeight.w700,
    color: AppColors.textPrimary, height: 1.1,
    letterSpacing: -0.5,
    fontFeatures: [const FontFeature.tabularFigures()],
  );

  static TextStyle numberMedium = GoogleFonts.inter(
    fontSize: 20, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.2,
    fontFeatures: [const FontFeature.tabularFigures()],
  );

  static TextStyle numberSmall = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w600,
    color: AppColors.textPrimary, height: 1.3,
    fontFeatures: [const FontFeature.tabularFigures()],
  );

  // ── BUTTON ── Teks di dalam tombol ───────────────────────────────
  static TextStyle buttonLarge = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w600,
    color: AppColors.textOnPrimary, height: 1.0,
    letterSpacing: 0.2,
  );

  static TextStyle buttonMedium = GoogleFonts.inter(
    fontSize: 13, fontWeight: FontWeight.w600,
    color: AppColors.textOnPrimary, height: 1.0,
    letterSpacing: 0.2,
  );

  // ── OVERLINE ── Label kategori di atas heading ────────────────────
  static TextStyle overline = GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w600,
    color: AppColors.textTertiary, height: 1.4,
    letterSpacing: 1.0,
  );
}
