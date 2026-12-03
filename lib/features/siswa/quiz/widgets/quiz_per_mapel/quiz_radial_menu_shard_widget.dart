import 'package:flutter/material.dart';

import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_per_mapel_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_per_mapel/quiz_shard_placeholder_painter.dart';

/// Widget Bilah Menu berbentuk pedang yang mengelilingi planet.
/// Mengarah ke kanan secara default (pangkal ujung pedang di kiri dekat planet, gagang di kanan).
/// Teks nama tema kuis dirender secara terpisah sebagai plakat horizontal (Opsi B)
/// oleh `QuizRadialMenuItemsLayerWidget` agar bilah pedang tampil bersih dan teks tidak pernah bocor.
class QuizRadialMenuShardWidget extends StatelessWidget {
  final QuizPerMapelM item;
  final String? menuImageAssetOverride;
  final int variantIndex;
  final bool isTextFlipped;
  final VoidCallback? onTap;

  const QuizRadialMenuShardWidget({
    super.key,
    required this.item,
    this.menuImageAssetOverride,
    required this.variantIndex,
    this.isTextFlipped = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveMenuImageAsset =
        menuImageAssetOverride ?? item.menuImageAsset;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: effectiveMenuImageAsset == null
              ? QuizShardPlaceholderPainter(
                  variantIndex: variantIndex,
                  baseColor: const Color(0xFF0D9488),
                )
              : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (effectiveMenuImageAsset != null)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF67E8F9).withValues(alpha: 0.16),
                          blurRadius: 12,
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      effectiveMenuImageAsset,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

              // Kilau garis kristal halus di sepanjang bilah pedang
              Positioned(
                left: 18,
                right: 34,
                child: IgnorePointer(
                  child: Container(
                    height: 1.4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          const Color(0xFFA5F3FC).withValues(alpha: 0.55),
                          const Color(0xFFFDE68A).withValues(alpha: 0.45),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.35, 0.75, 1.0],
                      ),
                    ),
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
