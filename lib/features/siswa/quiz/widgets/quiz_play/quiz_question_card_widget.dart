import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/core/config/api_config.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_play_colors.dart';

class QuizQuestionCardWidget extends StatelessWidget {
  final int questionIndex;
  final String questionText;
  final String? imageUrl;

  const QuizQuestionCardWidget({
    super.key,
    required this.questionIndex,
    required this.questionText,
    this.imageUrl,
  });

  void _showZoomedImage(BuildContext context, String resolvedUrl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Image.network(
                  resolvedUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.65),
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rawImg = imageUrl?.trim() ?? '';
    final hasImage = rawImg.isNotEmpty;
    final resolvedImgUrl = hasImage ? ApiConfig.resolveUrl(rawImg) : null;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // Kartu Krem Utama
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 15),
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
          decoration: BoxDecoration(
            color: QuizPlayColors.parchmentBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: QuizPlayColors.inkOutline, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0xFF0A0E17),
                offset: Offset(0, 6),
                blurRadius: 0,
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: Column(
              key: ValueKey<int>(questionIndex),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (resolvedImgUrl != null) ...[
                  GestureDetector(
                    onTap: () => _showZoomedImage(context, resolvedImgUrl),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxHeight: 135,
                          maxWidth: double.infinity,
                        ),
                        child: Image.network(
                          resolvedImgUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Text(
                  questionText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: hasImage ? 16.0 : 18.0,
                    fontWeight: FontWeight.w800,
                    color: QuizPlayColors.darkText,
                    height: 1.36,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Pill Badge "SOAL" di Tengah Atas Kartu
        Positioned(
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
            decoration: BoxDecoration(
              color: QuizPlayColors.terracotta,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: QuizPlayColors.inkOutline,
                width: 2.2,
              ),
            ),
            child: const Text(
              'SOAL',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: QuizPlayColors.darkText,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
