import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_level_model.dart';

/// Widget tombol node Level pada peta petualangan `QuizLevel`.
/// Menggunakan palet warna fantasy non-neon yang hangat/earthy serta
/// mahkota 3 bintang GeminiStar (`Crown_3_Stars_Rating`) di bagian atasnya.
class QuizLevelNodeItemWidget extends StatelessWidget {
  final QuizLevelNodeModel node;
  final Color accentColor;
  final VoidCallback? onTap;

  const QuizLevelNodeItemWidget({
    super.key,
    required this.node,
    required this.accentColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool unlocked = node.isUnlocked && node.hasQuestions;
    final bool completed = node.isCompleted && node.hasQuestions;
    final int earnedStars = completed ? node.bintang.clamp(0, 3) : 0;

    // Warna non-neon bergaya RPG / Adventure stone & parchment-slate
    final List<Color> gradientColors = completed
        ? const [
            Color(0xFF283A32), // Deep sage-forest slate
            Color(0xFF1B2822),
          ]
        : (unlocked
              ? const [
                  Color(0xFF2D2722), // Warm dark bronze-stone
                  Color(0xFF1E1A17),
                ]
              : [
                  const Color(0xFF1B2028).withValues(alpha: 0.78),
                  const Color(0xFF12161C).withValues(alpha: 0.82),
                ]);

    final Color borderColor = completed
        ? const Color(0xFFC8A95B) // Antique gold
        : (unlocked
              ? const Color(0xFFD8B86A) // Warm brass gold
              : const Color(0xFF64748B).withValues(alpha: 0.48));

    final Color innerAccentColor = completed
        ? const Color(0xFF7FA68A)
        : (unlocked ? const Color(0xFFE5C983) : const Color(0xFF94A3B8));

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Mahkota 3 Bintang GeminiStar (Crown_3_Stars_Rating) - diperbesar agar menonjol jelas
          if (unlocked || completed)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: CustomPaint(
                size: const Size(74, 34),
                painter: GeminiCrownStarsPainter(
                  earnedStars: earnedStars,
                  isCompleted: completed,
                ),
              ),
            ),

          // 2. Pembungkus Utama Label Level (Non-Neon Fantasy Plaque, lebih compact)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: gradientColors,
              ),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: borderColor,
                width: unlocked ? 1.3 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.42),
                  blurRadius: 6,
                  offset: const Offset(0, 2.5),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Emblem kiri (Gembok / Centang / Wajik Aktif)
                Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.28),
                    border: Border.all(
                      color: innerAccentColor.withValues(alpha: 0.65),
                      width: 0.9,
                    ),
                  ),
                  child: Center(
                    child: !unlocked
                        ? Icon(
                            Icons.lock_rounded,
                            size: 9.5,
                            color: Colors.white.withValues(alpha: 0.62),
                          )
                        : (completed
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 10.5,
                                  color: Color(0xFFE6C66E),
                                )
                              : Transform.rotate(
                                  angle: math.pi / 4,
                                  child: Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE5C983),
                                      borderRadius: BorderRadius.circular(1),
                                    ),
                                  ),
                                )),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  node.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.2,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                    color: unlocked
                        ? const Color(0xFFF6EFE0)
                        : Colors.white.withValues(alpha: 0.60),
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.65),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 3. Ornamen Pin Penunjuk Lokasi di Bawah Pembungkus
          CustomPaint(
            size: const Size(10, 5),
            painter: _LevelNodePointerPainter(
              fillColor: gradientColors.last,
              borderColor: borderColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Painter mahkota 3 bintang GeminiStar (4-pointed curved star + crown base arc)
/// yang dirender dari spesifikasi vektor `Crown_3_Stars_Rating`.
class GeminiCrownStarsPainter extends CustomPainter {
  final int earnedStars;
  final bool isCompleted;

  const GeminiCrownStarsPainter({
    required this.earnedStars,
    this.isCompleted = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Koordinat dinormalisasi agar bintang mengisi penuh area CustomPaint dengan ukuran lebih besar
    final scaleX = size.width / 190.0;
    final scaleY = size.height / 118.0;
    final scale = math.min(scaleX, scaleY);

    canvas.save();
    canvas.translate(size.width / 2, size.height * 0.56);
    canvas.scale(scale, scale);

    // 1. Crown_Base_Arc (lengkungan mahkota di bawah 3 bintang)
    final arcPath = Path()
      ..moveTo(-64, 34)
      ..cubicTo(-32, 18, 32, 18, 64, 34);

    final arcPaint = Paint()
      ..color = (earnedStars > 0 || isCompleted)
          ? const Color(0xFFD9A61F)
          : const Color(0xFF94A3B8).withValues(alpha: 0.50)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(arcPath, arcPaint);

    // 2. Bintang Kiri Belakang (Star_Left_Back): rotasi -12°
    _drawGeminiStar(
      canvas: canvas,
      center: const Offset(-55, -3),
      radius: 37.0,
      rotationDeg: -12.0,
      isFilled: earnedStars >= 1,
    );

    // 3. Bintang Kanan Belakang (Star_Right_Back): rotasi +12°
    _drawGeminiStar(
      canvas: canvas,
      center: const Offset(55, -3),
      radius: 37.0,
      rotationDeg: 12.0,
      isFilled: earnedStars >= 3,
    );

    // 4. Bintang Tengah Depan (Star_Center_Front): rotasi 0°
    _drawGeminiStar(
      canvas: canvas,
      center: const Offset(0, -18),
      radius: 46.0,
      rotationDeg: 0.0,
      isFilled: earnedStars >= 2,
    );

    canvas.restore();
  }

  void _drawGeminiStar({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double rotationDeg,
    required bool isFilled,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotationDeg * math.pi / 180.0);

    // Bentuk Gemini Star 4 titik dengan kurva Bezier cekung ke dalam (rasio handle ~0.464 dari radius)
    final c = radius * 0.464;
    final starPath = Path()
      ..moveTo(0, -radius)
      ..cubicTo(0, -radius + c, radius - c, 0, radius, 0)
      ..cubicTo(radius - c, 0, 0, radius - c, 0, radius)
      ..cubicTo(0, radius - c, -radius + c, 0, -radius, 0)
      ..cubicTo(-radius + c, 0, 0, -radius + c, 0, -radius)
      ..close();

    // Isi bintang (kuning emas hangat saat diperoleh, gelap transparan saat belum)
    final fillPaint = Paint()
      ..color = isFilled
          ? const Color(0xFFFFD626)
          : const Color(0xFF1E293B).withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;

    // Garis tepi bintang
    final strokePaint = Paint()
      ..color = isFilled
          ? const Color(0xFFD9A61F)
          : const Color(0xFFCBD5E1).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(starPath, fillPaint);
    canvas.drawPath(starPath, strokePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GeminiCrownStarsPainter oldDelegate) =>
      oldDelegate.earnedStars != earnedStars ||
      oldDelegate.isCompleted != isCompleted;
}

class _LevelNodePointerPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  const _LevelNodePointerPainter({
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );

    final strokePath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);

    canvas.drawPath(
      strokePath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _LevelNodePointerPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}
