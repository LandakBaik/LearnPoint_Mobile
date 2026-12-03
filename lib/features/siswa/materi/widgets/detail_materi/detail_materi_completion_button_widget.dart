import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/features/siswa/materi/widgets/detail_materi/detail_materi_colors.dart';

class DetailMateriCompletionButtonWidget extends StatelessWidget {
  final bool isCompleted;
  final bool isBusy;
  final VoidCallback onPressed;

  const DetailMateriCompletionButtonWidget({
    super.key,
    required this.isCompleted,
    this.isBusy = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isCompleted
        ? DetailMateriColors.successGreen
        : DetailMateriColors.primaryPurple;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: bgColor.withValues(alpha: 0.22),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: isBusy ? null : onPressed,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Row(
                    key: ValueKey<bool>(isCompleted),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isBusy)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      else
                        Icon(
                          isCompleted
                              ? Icons.check_circle_rounded
                              : Icons.task_alt_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        isCompleted
                            ? 'Materi Selesai Dipelajari'
                            : 'Tandai Selesai Dipelajari',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (isCompleted) ...[
          const SizedBox(height: 6),
          const Text(
            'Progres tersimpan • Ketuk tombol lagi untuk membatalkan',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: DetailMateriColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}
