import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_floating_island_scene_painter.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_play_colors.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_power_star_button_widget.dart';

/// Bagian tengah QuizPlayScreen yang menampilkan ilustrasi pulau melayang
/// serta baris tombol Power-Up (badge 2x Poin Aktif & tombol Bintang Kuning).
class QuizPlayActionBarWidget extends StatelessWidget {
  final Animation<double> floatAnimation;
  final bool isDoublePointsActive;
  final bool isDoubleKnifeActive;
  final bool isSecondChanceArmed;
  final int totalPowersRemaining;
  final bool isQuizStarted;
  final bool isAnswerLocked;
  final VoidCallback onPowerTap;

  const QuizPlayActionBarWidget({
    super.key,
    required this.floatAnimation,
    required this.isDoublePointsActive,
    this.isDoubleKnifeActive = false,
    this.isSecondChanceArmed = false,
    required this.totalPowersRemaining,
    required this.isQuizStarted,
    required this.isAnswerLocked,
    required this.onPowerTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Ilustrasi Pulau Terbang & Bulan di Tengah
        Expanded(
          child: Center(
            child: AnimatedBuilder(
              animation: floatAnimation,
              builder: (context, child) {
                final curveValue = Curves.easeInOut.transform(
                  floatAnimation.value,
                );
                final dy = -9.0 * curveValue;

                return Transform.translate(
                  offset: Offset(0, dy),
                  child: const SizedBox(
                    width: 290,
                    height: 220,
                    child: CustomPaint(
                      painter: QuizFloatingIslandScenePainter(),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // Baris Power-Up: Badge aktif (kiri jika aktif) & Bintang Kuning Power (kanan)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (isDoublePointsActive || isDoubleKnifeActive || isSecondChanceArmed)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isSecondChanceArmed
                      ? const Color(0xFF0F766E)
                      : QuizPlayColors.terracotta,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: QuizPlayColors.inkOutline,
                    width: 1.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSecondChanceArmed
                          ? Icons.shield_rounded
                          : Icons.bolt_rounded,
                      size: 15,
                      color: QuizPlayColors.creamGold,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isSecondChanceArmed
                          ? 'Second Chance Aktif'
                          : (isDoubleKnifeActive
                              ? 'Pisau Bermata Dua'
                              : '2x Poin Aktif'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              )
            else
              const SizedBox.shrink(),
            QuizPowerStarButtonWidget(
              floatAnimation: floatAnimation,
              totalPowersRemaining: totalPowersRemaining,
              isQuizStarted: isQuizStarted,
              isAnswerLocked: isAnswerLocked,
              onTap: onPowerTap,
            ),
          ],
        ),
      ],
    );
  }
}

/// Kartu petunjuk saat power Pirates Compass digunakan pada soal.
class QuizPiratesCompassHintCardWidget extends StatelessWidget {
  final String hintText;

  const QuizPiratesCompassHintCardWidget({
    super.key,
    required this.hintText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F3D36),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF34D399),
          width: 1.8,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF0A0E17),
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.explore_rounded,
              color: Color(0xFF6EE7B7),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Petunjuk Pirates Compass',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF6EE7B7),
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hintText,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
