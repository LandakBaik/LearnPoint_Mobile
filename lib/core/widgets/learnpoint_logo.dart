import 'package:flutter/material.dart';

/// Widget reusable untuk menampilkan logo resmi LearnPoint di dalam aplikasi
/// dari `assets/images/logo_web_learnpoint_white.png`.
class LearnPointLogo extends StatelessWidget {
  static const String assetPath = 'assets/images/logo_web_learnpoint_white.png';

  final double size;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final List<BoxShadow>? boxShadow;

  const LearnPointLogo({
    super.key,
    this.size = 40,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.2,
    this.padding = EdgeInsets.zero,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.transparent,
        shape: BoxShape.circle,
        border: borderColor != null
            ? Border.all(color: borderColor!, width: borderWidth)
            : null,
        boxShadow: boxShadow,
      ),
      child: ClipOval(
        child: Image.asset(
          assetPath,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.school_rounded,
              size: size * 0.55,
              color: Colors.white,
            );
          },
        ),
      ),
    );
  }
}
