import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:learnpoint_mobile/features/siswa/materi/models/materi_model.dart';

class QuizSubjectItemCardWidget extends StatefulWidget {
  final MateriModel subject;
  final bool isCircleOnLeft;
  final double horizontalMargin;
  final VoidCallback? onTap;

  const QuizSubjectItemCardWidget({
    super.key,
    required this.subject,
    required this.isCircleOnLeft,
    this.horizontalMargin = 20.0,
    this.onTap,
  });

  @override
  State<QuizSubjectItemCardWidget> createState() =>
      _QuizSubjectItemCardWidgetState();
}

class _QuizSubjectItemCardWidgetState extends State<QuizSubjectItemCardWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 128),
    )..repeat();
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subject = widget.subject;
    final planetGroup = subject.planetGroup;

    // Widget Lingkaran Planet (Berputar Pelan) / Polos Warna dengan Hero ke halaman QuizPerMapel
    final circleWidget = Hero(
      tag: 'quiz_planet_${subject.materi}',
      child: subject.planetImageAsset != null
          ? SizedBox(
              width: 158,
              height: 158,
              child: RotationTransition(
                turns: _rotationController,
                child: Image.asset(
                  subject.planetImageAsset!,
                  fit: BoxFit.contain,
                ),
              ),
            )
          : Container(
              width: 158,
              height: 158,
              decoration: BoxDecoration(
                color: subject.iconColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: subject.iconColor.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
    );

    final textAlign = widget.isCircleOnLeft ? TextAlign.left : TextAlign.right;
    final teacherNames = subject.guru
        .map((g) => g.trim())
        .where((g) => g.isNotEmpty)
        .join(', ');

    final textWidget = Expanded(
      child: Column(
        crossAxisAlignment: widget.isCircleOnLeft
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          Text(
            subject.materi,
            textAlign: textAlign,
            style: GoogleFonts.fredoka(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              letterSpacing: 0.3,
              shadows: const [
                Shadow(
                  color: Color(0xE6000000),
                  blurRadius: 6,
                  offset: Offset(0, 1.5),
                ),
                Shadow(
                  color: Color(0x99000000),
                  blurRadius: 12,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
          if (teacherNames.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              teacherNames,
              textAlign: textAlign,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.fredoka(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.92),
                shadows: const [
                  Shadow(
                    color: Color(0xCC000000),
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: widget.horizontalMargin,
        vertical: 8,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Background Banner PNG transparan di belakang planet & judul mapel
            Positioned.fill(
              child: Image.asset(
                planetGroup.bannerAsset,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
              ),
            ),

            // Konten Planet & Judul Mapel
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: widget.isCircleOnLeft
                        ? [
                            circleWidget,
                            const SizedBox(width: 16),
                            textWidget,
                          ]
                        : [
                            textWidget,
                            const SizedBox(width: 16),
                            circleWidget,
                          ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
