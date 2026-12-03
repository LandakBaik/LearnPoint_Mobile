import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

import 'package:learnpoint_mobile/features/siswa/quiz/config/quiz_assets.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/models/leaderboard_entry_model.dart';

/// Posisi ternormalisasi (`xFrac` = pusat horizontal 0..1, `yFrac` = offset top 0..1)
/// untuk masing-masing bintang Top 3 di dalam area parallax lobby.
class LobbyStarPosition {
  final int rank;
  final double xFrac;
  final double yFrac;

  const LobbyStarPosition({
    required this.rank,
    required this.xFrac,
    required this.yFrac,
  });
}

/// Menghasilkan 3 posisi acak di dalam area parallax lobby dengan aturan:
/// 1. Ketinggian terurut ketat: Rank 1 paling atas (`y1 < y2 < y3`).
/// 2. Tidak pernah diletakkan tepat di tengah-tengah (area spiral/karakter).
/// 3. Rank 1 boleh berada di tengah atas atau kanan atas (menghindari tombol kiri atas).
/// 4. Rank 2 & Rank 3 tersebar di sisi kiri dan kanan yang berlawanan agar seimbang.
List<LobbyStarPosition> generateLobbyStarPositions([math.Random? random]) {
  final rng = random ?? math.Random();

  // Rank 1: tengah atas (diperbolehkan) atau kanan atas (hindari tombol kiri atas)
  final bool rank1InTopCenter = rng.nextBool();
  final double x1 = rank1InTopCenter
      ? 0.46 + rng.nextDouble() * 0.10 // 0.46 .. 0.56 (tengah atas)
      : 0.72 + rng.nextDouble() * 0.12; // 0.72 .. 0.84 (kanan atas)
  final double y1 = 0.02 + rng.nextDouble() * 0.07; // 0.02 .. 0.09 (paling atas)

  // Rank 2: selalu di sisi luar (kiri/kanan), tidak pernah tepat di tengah-tengah
  final bool rank2OnLeft = rank1InTopCenter ? rng.nextBool() : true;
  final double x2 = rank2OnLeft
      ? 0.16 + rng.nextDouble() * 0.09 // 0.16 .. 0.25 (sisi kiri)
      : 0.75 + rng.nextDouble() * 0.09; // 0.75 .. 0.84 (sisi kanan)
  final double y2 = y1 + 0.16 + rng.nextDouble() * 0.07; // 0.18 .. 0.32

  // Rank 3: di sisi berlawanan dari Rank 2 dan selalu lebih rendah dari Rank 2
  final double x3 = rank2OnLeft
      ? 0.75 + rng.nextDouble() * 0.09 // sisi kanan
      : 0.16 + rng.nextDouble() * 0.09; // sisi kiri
  final double y3 = (y2 + 0.16 + rng.nextDouble() * 0.07).clamp(
    y2 + 0.14,
    0.55,
  );

  return [
    LobbyStarPosition(rank: 1, xFrac: x1, yFrac: y1),
    LobbyStarPosition(rank: 2, xFrac: x2, yFrac: y2),
    LobbyStarPosition(rank: 3, xFrac: x3, yFrac: y3),
  ];
}

/// Widget yang menampilkan 3 lencana bintang animasi Lottie (`leaderboard_rank_1..3.json`,
/// kanvas `500 x 580`, intro pop-in pada frame 0..36 lalu loop mulus frame 36..276)
/// mengambang secara acak di dalam langit parallax halaman Quiz, dengan urutan ketinggian
/// Rank 1 paling atas -> Rank 2 -> Rank 3 serta menghindari area tengah-tengah.
class QuizLobbyLeaderboardStarsWidget extends StatefulWidget {
  final List<LeaderboardEntryModel> topThree;
  final ValueChanged<LeaderboardEntryModel>? onEntryTap;
  final math.Random? random;

  const QuizLobbyLeaderboardStarsWidget({
    super.key,
    required this.topThree,
    this.onEntryTap,
    this.random,
  });

  @override
  State<QuizLobbyLeaderboardStarsWidget> createState() =>
      _QuizLobbyLeaderboardStarsWidgetState();
}

class _QuizLobbyLeaderboardStarsWidgetState
    extends State<QuizLobbyLeaderboardStarsWidget>
    with TickerProviderStateMixin {
  static const double _lottieWidth = 500.0;
  static const double _lottieHeight = 580.0;
  static const double _totalFrames = 276.0;
  static const double _introEndFrame = 36.0;
  static const double _loopMinValue = _introEndFrame / _totalFrames;
  static const Duration _fullDuration = Duration(milliseconds: 9200);
  static const Duration _loopDuration = Duration(milliseconds: 8000);

  late final List<LobbyStarPosition> _positions;
  late final AnimationController _lottieController;
  late final AnimationController _floatController;
  bool _hasEnteredLoop = false;

  @override
  void initState() {
    super.initState();
    _positions = generateLobbyStarPositions(widget.random);

    _lottieController = AnimationController(
      vsync: this,
      duration: _fullDuration,
    );
    _lottieController.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_hasEnteredLoop && mounted) {
        _hasEnteredLoop = true;
        _lottieController.repeat(
          min: _loopMinValue,
          max: 1.0,
          period: _loopDuration,
        );
      }
    });
    _lottieController.forward();

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _lottieController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  String _lottieAssetForRank(int rank) {
    switch (rank) {
      case 1:
        return QuizAssets.leaderboardRank1Lottie;
      case 2:
        return QuizAssets.leaderboardRank2Lottie;
      case 3:
      default:
        return QuizAssets.leaderboardRank3Lottie;
    }
  }

  double _badgeWidthForRank(int rank, double viewportWidth) {
    final scale = (viewportWidth / 390.0).clamp(0.86, 1.12);
    switch (rank) {
      case 1:
        return 98.0 * scale;
      case 2:
        return 88.0 * scale;
      case 3:
      default:
        return 82.0 * scale;
    }
  }

  Color _accentColorForRank(int rank) {
    switch (rank) {
      case 1:
        return const Color(0xFFFFD21F);
      case 2:
        return const Color(0xFFDCE4F0);
      case 3:
      default:
        return const Color(0xFFE8A877);
    }
  }

  /// Menyelaraskan posisi Y & skala avatar dengan layer `pop_intro` di dalam Lottie
  /// (frame 0..36: y 510 -> 308 -> 324 -> 320, scale 0.01 -> 1.10 -> 0.97 -> 1.00).
  ({double offsetYCanvas, double scale, double labelOpacity}) _popIntroState() {
    final double frame = _lottieController.value * _totalFrames;
    if (frame >= _introEndFrame) {
      return (offsetYCanvas: 0.0, scale: 1.0, labelOpacity: 1.0);
    }

    double yCanvas;
    double scale;
    if (frame <= 20.0) {
      final t = Curves.easeInOut.transform((frame / 20.0).clamp(0.0, 1.0));
      yCanvas = lerpDouble(510.0, 308.0, t)!;
      scale = lerpDouble(0.01, 1.10, t)!;
    } else if (frame <= 28.0) {
      final t =
          Curves.easeInOut.transform(((frame - 20.0) / 8.0).clamp(0.0, 1.0));
      yCanvas = lerpDouble(308.0, 324.0, t)!;
      scale = lerpDouble(1.10, 0.97, t)!;
    } else {
      final t =
          Curves.easeInOut.transform(((frame - 28.0) / 8.0).clamp(0.0, 1.0));
      yCanvas = lerpDouble(324.0, 320.0, t)!;
      scale = lerpDouble(0.97, 1.00, t)!;
    }

    final labelOpacity = ((frame - 16.0) / 18.0).clamp(0.0, 1.0);
    return (
      offsetYCanvas: yCanvas - 320.0,
      scale: scale,
      labelOpacity: labelOpacity,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.topThree.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final double height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 336.0;

        final int count = math.min(widget.topThree.length, _positions.length);

        return AnimatedBuilder(
          animation: Listenable.merge([_lottieController, _floatController]),
          builder: (context, _) {
            final double basePhase = _floatController.value * 2 * math.pi;
            final intro = _popIntroState();

            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (int i = 0; i < count; i++)
                  _buildStarNode(
                    entry: widget.topThree[i],
                    position: _positions[i],
                    viewportWidth: width,
                    viewportHeight: height,
                    phaseOffset: i * 2.1,
                    basePhase: basePhase,
                    intro: intro,
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildStarNode({
    required LeaderboardEntryModel entry,
    required LobbyStarPosition position,
    required double viewportWidth,
    required double viewportHeight,
    required double phaseOffset,
    required double basePhase,
    required ({double offsetYCanvas, double scale, double labelOpacity}) intro,
  }) {
    final int rank = position.rank;
    final double badgeWidth = _badgeWidthForRank(rank, viewportWidth);
    final double badgeHeight = badgeWidth * (_lottieHeight / _lottieWidth);
    final double slotWidth = math.max(badgeWidth, 94.0);
    final double totalEstimatedHeight = badgeHeight + 22.0;

    final double rawLeft = (viewportWidth * position.xFrac) - (slotWidth / 2);
    final double clampedLeft = rawLeft.clamp(
      6.0,
      math.max(6.0, viewportWidth - slotWidth - 6.0),
    );
    final double rawTop = viewportHeight * position.yFrac;
    final double clampedTop = rawTop.clamp(
      4.0,
      math.max(4.0, viewportHeight - totalEstimatedHeight - 4.0),
    );

    final double bobOffsetY = math.sin(basePhase + phaseOffset) * 3.5;

    // Posisi & ukuran slot foto di dalam canvas Lottie baru (500 x 580):
    // `cincin_foto` berpusat di (250, 320), diameter dalam ~257px
    final double avatarDiameter = badgeWidth * (252.0 / _lottieWidth);
    final double introShiftY =
        intro.offsetYCanvas * (badgeHeight / _lottieHeight);
    final double avatarTop =
        (badgeHeight * (320.0 / _lottieHeight)) -
        (avatarDiameter / 2) +
        introShiftY;
    final double avatarLeft = (badgeWidth - avatarDiameter) / 2;

    final String firstName = entry.nama.trim().isEmpty
        ? 'Siswa'
        : entry.nama.trim().split(RegExp(r'\s+')).first;
    final Color accentColor = _accentColorForRank(rank);

    return Positioned(
      left: clampedLeft,
      top: clampedTop + bobOffsetY,
      width: slotWidth,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onEntryTap?.call(entry),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: badgeWidth,
              height: badgeHeight,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  // Lottie bintang + cincin foto + orbit + mahkota (rank 1) + lencana angka
                  Positioned.fill(
                    child: Lottie.asset(
                      _lottieAssetForRank(rank),
                      controller: _lottieController,
                      fit: BoxFit.contain,
                    ),
                  ),

                  // Avatar inisial siswa selaras dengan `cincin_foto` & animasi `pop_intro`
                  Positioned(
                    left: avatarLeft,
                    top: avatarTop,
                    width: avatarDiameter,
                    height: avatarDiameter,
                    child: Transform.scale(
                      scale: intro.scale,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: entry.avatarColor,
                        ),
                        child: Center(
                          child: Text(
                            entry.initials,
                            style: GoogleFonts.fredoka(
                              color: Colors.white,
                              fontSize: avatarDiameter * 0.42,
                              fontWeight: FontWeight.w600,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Label nama singkat tepat di bawah lencana angka
            Opacity(
              opacity: intro.labelOpacity,
              child: Transform.translate(
                offset: const Offset(0, -4),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xBF07041A),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.72),
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    firstName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.fredoka(
                      color: Colors.white,
                      fontSize: rank == 1 ? 11.0 : 10.0,
                      fontWeight: FontWeight.w600,
                      height: 1.1,
                    ),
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
