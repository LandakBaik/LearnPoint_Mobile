import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_play_colors.dart';

class QuizPlayTopHeaderWidget extends StatelessWidget {
  final int currentQuestionNumber;
  final int totalQuestions;
  final int remainingSeconds;
  final int gemsScore;
  final VoidCallback onBackTap;

  const QuizPlayTopHeaderWidget({
    super.key,
    required this.currentQuestionNumber,
    required this.totalQuestions,
    required this.remainingSeconds,
    required this.gemsScore,
    required this.onBackTap,
  });

  String _formatCountdown(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final isLowTime = remainingSeconds <= 5;
    final timerColor =
        isLowTime ? const Color(0xFFF87171) : QuizPlayColors.creamGold;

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

        // Kanan: Timer hitung mundur per soal (MM:SS) + Koin Skor
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isLowTime
                    ? const Color(0xFFEF4444).withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: timerColor.withValues(alpha: isLowTime ? 0.85 : 0.35),
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 14,
                    color: timerColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatCountdown(remainingSeconds),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: timerColor,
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
