import 'package:flutter/material.dart';

class WaliColors {
  WaliColors._();

  static const Color bg = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFEAECF0);

  // Dashboard / AppTheme Indigo & Blue tokens
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryDark = Color(0xFF1E3A8A);
  static const Color primaryBlue = Color(0xFF1D4ED8);
  static const Color primarySoft = Color(0xFFEEF2FF);
  static const Color primaryBorder = Color(0xFFC7D2FE);

  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF667085);
  static const Color textMuted = Color(0xFF98A2B3);

  // Category accents (matching StatisticsScreen)
  static const Color tugasAccent = Color(0xFF2563EB);
  static const Color tugasBg = Color(0xFFEFF6FF);
  static const Color kuisAccent = Color(0xFFF59E0B);
  static const Color kuisBg = Color(0xFFFFFBEB);
  static const Color ujianAccent = Color(0xFF8B5CF6);
  static const Color ujianBg = Color(0xFFF5F3FF);

  static const Color success = Color(0xFF059669);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);
}

double? parseWaliScore(dynamic raw) {
  if (raw == null) return null;
  final num? parsed = raw is num ? raw : num.tryParse(raw.toString());
  return parsed?.toDouble();
}

String formatWaliScore(dynamic raw) {
  final parsed = parseWaliScore(raw);
  if (parsed == null) return '-';
  if (parsed == parsed.roundToDouble()) return parsed.toInt().toString();
  return parsed.toStringAsFixed(1);
}

Color waliScoreColor(double? score) {
  if (score == null) return WaliColors.textMuted;
  if (score >= 75) return WaliColors.success;
  if (score >= 60) return WaliColors.warning;
  return WaliColors.danger;
}

Color waliScoreSoftBg(double? score) {
  if (score == null) return WaliColors.surfaceMuted;
  if (score >= 75) return WaliColors.successSoft;
  if (score >= 60) return WaliColors.warningSoft;
  return WaliColors.dangerSoft;
}

String waliScoreCategory(double? score) {
  if (score == null || score == 0) return 'Belum Ada Nilai';
  if (score >= 85) return 'Sangat Baik';
  if (score >= 75) return 'Baik';
  if (score >= 60) return 'Cukup';
  return 'Perlu Bimbingan';
}

String waliInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.isEmpty) return 'S';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}

class WaliCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double radius;

  const WaliCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? WaliColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? WaliColors.border),
      ),
      child: child,
    );
  }
}

class WaliEmptyBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const WaliEmptyBox({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return WaliCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: WaliColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: WaliColors.primary),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: WaliColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: WaliColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
