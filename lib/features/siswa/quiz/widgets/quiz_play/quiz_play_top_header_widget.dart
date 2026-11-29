import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_play_colors.dart';

class QuizPlayTopHeaderWidget extends StatelessWidget {
  final int currentQuestionNumber;
  final int totalQuestions;
  final int elapsedSeconds;
  final int gemsScore;
  final VoidCallback onBackTap;

  const QuizPlayTopHeaderWidget({
    super.key,
    required this.currentQuestionNumber,
    required this.totalQuestions,
    required this.elapsedSeconds,
    required this.gemsScore,
    required this.onBackTap,
  });

  String _formatElapsed(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Kiri: Tombol kembali halus + "SOAL X/Y"
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: onBackTap,
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.only(right: 8, top: 4, bottom: 4),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: QuizPlayColors.creamGold,
                  size: 18,
                ),
              ),
            ),
            Text(
              'SOAL $currentQuestionNumber/$totalQuestions',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: QuizPlayColors.creamGold,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),

        // Kanan: Stopwatch hitung maju (MM:SS) + Koin Skor
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: QuizPlayColors.creamGold.withValues(alpha: 0.35),
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 14,
                    color: QuizPlayColors.creamGold,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatElapsed(elapsedSeconds),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: QuizPlayColors.creamGold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Ikon Koin Emas
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFF6C85F),
                border: Border.all(
                  color: const Color(0xFFC88A1E),
                  width: 2,
                ),
              ),
              child: const Center(
                child: SizedBox(
                  width: 3,
                  height: 9,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xFFB47814),
                      borderRadius: BorderRadius.all(Radius.circular(2)),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 7),
            Text(
              '$gemsScore',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: QuizPlayColors.creamGold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
