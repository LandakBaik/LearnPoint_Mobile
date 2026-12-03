import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_per_mapel_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_per_mapel/quiz_radial_menu_shard_widget.dart';

/// Widget khusus yang menampilkan hingga 4 pilihan tema di sekeliling atas planet
/// (Formasi 1: Kipas Atas + Opsi B: Plakat teks horizontal di samping/dekat gagang pedang)
/// serta menganimasikan pedang yang dipilih agar menancap ke dalam planet.
class QuizRadialMenuItemsLayerWidget extends StatelessWidget {
  final List<QuizPerMapelM> currentItems;
  final String? menuShardAsset;
  final Offset center;
  final double planetRadius;
  final double shardGap;
  final double shardWidth;
  final double shardHeight;
  final int? stabbingSlotIndex;
  final double stabProgress;
  final void Function(int slotIndex, QuizPerMapelM item)? onSlotTap;

  // Formasi 1 (Kipas/Lengkungan Atas) untuk 4 pilihan per halaman:
  // Sudut matematika standar (0° = Kanan, 90° = Atas, 180° = Kiri).
  // Menghindari sudut 0° & 180° agar pedang dan label tidak terpotong pinggir layar HP,
  // serta mengosongkan area bawah agar hiasan tangan tetap bersih.
  static const List<double> slotAnglesDeg = [
    150.0, // Slot 0: Kiri Diagonal Tengah-Atas
    114.0, // Slot 1: Kiri Puncak Atas
    66.0,  // Slot 2: Kanan Puncak Atas
    30.0,  // Slot 3: Kanan Diagonal Tengah-Atas
  ];

  /// Menghitung titik koordinat (Offset) tempat ujung pedang menancap di permukaan planet
  /// sesuai dengan slot pedang yang dipilih.
  static Offset calculateStabImpactOffset({
    required int slotIndex,
    required Offset center,
    required double planetRadius,
  }) {
    final safeIndex = slotIndex.clamp(0, slotAnglesDeg.length - 1);
    final standardDeg = slotAnglesDeg[safeIndex];
    final screenAngleRad = -(standardDeg * math.pi / 180.0);

    // Titik tumbukan tepat di tepi permukaan bola utama planet (sekitar 0.72 * planetRadius)
    final impactRadius = planetRadius * 0.72;
    return Offset(
      center.dx + impactRadius * math.cos(screenAngleRad),
      center.dy + impactRadius * math.sin(screenAngleRad),
    );
  }

  const QuizRadialMenuItemsLayerWidget({
    super.key,
    required this.currentItems,
    this.menuShardAsset,
    required this.center,
    required this.planetRadius,
    required this.shardGap,
    required this.shardWidth,
    required this.shardHeight,
    this.stabbingSlotIndex,
    this.stabProgress = 0.0,
    this.onSlotTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            // 1. Layer Pedang Miring Mengarah ke Planet
            //    Dipotong dengan masker lingkaran dalam planet (`PathFillType.evenOdd`)
            //    agar bilah pedang yang menancap TIDAK PERNAH tembus atau muncul di bawah planet.
            Positioned.fill(
              child: ClipPath(
                clipper: _PlanetInnerOcclusionClipper(
                  center: center,
                  occlusionRadius: planetRadius * 0.78,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (int i = 0;
                        i < currentItems.length && i < slotAnglesDeg.length;
                        i++)
                      _buildShardAtSlot(
                        slotIndex: i,
                        item: currentItems[i],
                      ),
                  ],
                ),
              ),
            ),

            // 2. Layer Plakat Judul Horizontal (Opsi B) di dekat gagang/atas pedang
            for (int i = 0;
                i < currentItems.length && i < slotAnglesDeg.length;
                i++)
              _buildPlaqueAtSlot(
                slotIndex: i,
                item: currentItems[i],
                viewportWidth: maxW,
              ),
          ],
        );
      },
    );
  }

  double _currentShardDistance(int slotIndex) {
    final bool isThisStabbing = stabbingSlotIndex == slotIndex;
    final double baseDistance = planetRadius + shardGap + (shardWidth / 2);

    if (!isThisStabbing) return baseDistance;

    // Fase 1 (0.0 -> 0.16): Pedang mundur sedikit mengambil ancang-ancang (+16px)
    // Fase 2 (0.16 -> 0.42): Pedang menghujam masuk secukupnya hingga ujungnya menancap di kulit luar planet
    //                        (tidak menembus terlalu dalam ke tengah planet).
    if (stabProgress < 0.16) {
      final windUpT = Curves.easeOut.transform(stabProgress / 0.16);
      return baseDistance + (16.0 * windUpT);
    } else {
      final lungeT = Curves.easeInCubic.transform(
        ((stabProgress - 0.16) / 0.26).clamp(0.0, 1.0),
      );
    final double startDist = baseDistance + 16.0;
      // Ujung pedang berhenti tepat tertancap di tepi kulit planet (~18% radius)
      // dan dijamin tidak pernah menembus melewati pusat/sisi bawah planet.
      final double minSafeCenterDist = (planetRadius * 0.80) + (shardWidth / 2);
      final double targetDist = math.max(
        minSafeCenterDist,
        baseDistance - (planetRadius * 0.20) - shardGap,
      );
      return startDist + (targetDist - startDist) * lungeT;
    }
  }

  Widget _buildShardAtSlot({
    required int slotIndex,
    required QuizPerMapelM item,
  }) {
    final double standardDeg = slotAnglesDeg[slotIndex];
    final double screenAngleRad = -(standardDeg * math.pi / 180.0);

    final bool isAnotherStabbing =
        stabbingSlotIndex != null && stabbingSlotIndex != slotIndex;
    final double currentDistance = _currentShardDistance(slotIndex);

    final double itemOpacity = isAnotherStabbing
        ? (1.0 - (stabProgress * 2.2)).clamp(0.0, 1.0)
        : 1.0;

    final double itemCenterX =
        center.dx + currentDistance * math.cos(screenAngleRad);
    final double itemCenterY =
        center.dy + currentDistance * math.sin(screenAngleRad);

    final bool isLeftHalf = slotIndex < 2;

    return Positioned(
      left: itemCenterX - (shardWidth / 2),
      top: itemCenterY - (shardHeight / 2),
      width: shardWidth,
      height: shardHeight,
      child: Opacity(
        opacity: itemOpacity,
        child: Transform.rotate(
          angle: screenAngleRad,
          alignment: Alignment.center,
          child: QuizRadialMenuShardWidget(
            item: item,
            menuImageAssetOverride: menuShardAsset,
            variantIndex: slotIndex % 3,
            isTextFlipped: isLeftHalf,
            onTap: stabbingSlotIndex == null
                ? () => onSlotTap?.call(slotIndex, item)
                : null,
          ),
        ),
      ),
    );
  }

  Widget _buildPlaqueAtSlot({
    required int slotIndex,
    required QuizPerMapelM item,
    required double viewportWidth,
  }) {
    final double standardDeg = slotAnglesDeg[slotIndex];
    final double screenAngleRad = -(standardDeg * math.pi / 180.0);

    // Saat animasi tusukan dimulai, plakat nama cepat memudar agar fokus ke pedang yang menancap
    final double plaqueOpacity = stabbingSlotIndex != null
        ? (1.0 - (stabProgress * 3.0)).clamp(0.0, 1.0)
        : 1.0;

    if (plaqueOpacity <= 0.01) {
      return const SizedBox.shrink();
    }

    // Titik jangkar plakat ditempatkan di dekat gagang/crossguard pedang (sekitar 68% panjang pedang)
    final double anchorDistance =
        planetRadius + shardGap + (shardWidth * 0.68);
    final double anchorX =
        center.dx + anchorDistance * math.cos(screenAngleRad);
    final double anchorY =
        center.dy + anchorDistance * math.sin(screenAngleRad);

    final bool isLeftHalf = slotIndex < 2;
    final bool isTopInnerSlot = slotIndex == 1 || slotIndex == 2;

    const double maxPlaqueWidth = 128.0;
    const double safeMargin = 10.0;

    final double rawLeft = isLeftHalf
        ? (isTopInnerSlot
            ? anchorX - maxPlaqueWidth * 0.70
            : anchorX - maxPlaqueWidth * 0.52)
        : (isTopInnerSlot
            ? anchorX - maxPlaqueWidth * 0.30
            : anchorX - maxPlaqueWidth * 0.48);
    final double clampedLeft = rawLeft.clamp(
      safeMargin,
      math.max(safeMargin, viewportWidth - maxPlaqueWidth - safeMargin),
    );

    // Diturunkan lebih dekat ke bilah/gagang pedang agar tidak terlalu melayang ke atas
    final double topOffset = isTopInnerSlot ? anchorY - 22.0 : anchorY - 18.0;

    return Positioned(
      left: clampedLeft,
      top: topOffset,
      width: maxPlaqueWidth,
      child: Opacity(
        opacity: plaqueOpacity,
        child: Align(
          alignment: isLeftHalf ? Alignment.centerRight : Alignment.centerLeft,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: stabbingSlotIndex == null
                ? () => onSlotTap?.call(slotIndex, item)
                : null,
            child: _ShardFloatingNameplate(
              item: item,
              isLeftHalf: isLeftHalf,
            ),
          ),
        ),
      ),
    );
  }
}

/// Plakat judul tema kuis yang selalu horizontal (Opsi B),
/// ditempatkan di dekat gagang pedang dengan ornamen wajik & indikator selesai.
class _ShardFloatingNameplate extends StatelessWidget {
  final QuizPerMapelM item;
  final bool isLeftHalf;

  const _ShardFloatingNameplate({
    required this.item,
    required this.isLeftHalf,
  });

  @override
  Widget build(BuildContext context) {
    final bool completed = item.isCompleted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(
            minWidth: 84,
            maxWidth: 132,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: completed
                  ? [
                      const Color(0xFF133832).withValues(alpha: 0.92),
                      const Color(0xFF0A2220).withValues(alpha: 0.94),
                    ]
                  : [
                      const Color(0xFF112A36).withValues(alpha: 0.92),
                      const Color(0xFF091922).withValues(alpha: 0.95),
                    ],
            ),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: completed
                  ? const Color(0xFFD4AF37).withValues(alpha: 0.80)
                  : const Color(0xFF7DD3FC).withValues(alpha: 0.55),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Ornamen berlian / centang kecil
              if (completed)
                const Padding(
                  padding: EdgeInsets.only(right: 5),
                  child: Icon(
                    Icons.verified_rounded,
                    size: 13,
                    color: Color(0xFFFBBF24),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: Transform.rotate(
                    angle: math.pi / 4,
                    child: Container(
                      width: 5.5,
                      height: 5.5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDE68A),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                ),
              Flexible(
                child: Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFF8FAFC),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    height: 1.18,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Pin penunjuk kecil ke arah gagang pedang di bawahnya
        CustomPaint(
          size: const Size(12, 6),
          painter: _PlaquePointerPainter(
            fillColor: const Color(0xFF091922).withValues(alpha: 0.95),
            borderColor: completed
                ? const Color(0xFFD4AF37).withValues(alpha: 0.80)
                : const Color(0xFF7DD3FC).withValues(alpha: 0.55),
          ),
        ),
      ],
    );
  }
}

class _PlaquePointerPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  const _PlaquePointerPainter({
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

    final borderPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);

    canvas.drawPath(
      borderPath,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PlaquePointerPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}

/// Clipper berbentuk lubang lingkaran (`PathFillType.evenOdd`) seukuran bagian dalam planet.
/// Memastikan bilah pedang yang menancap ke permukaan planet tidak pernah terlihat menembus
/// atau muncul keluar di bawah/sisi seberang planet.
class _PlanetInnerOcclusionClipper extends CustomClipper<Path> {
  final Offset center;
  final double occlusionRadius;

  const _PlanetInnerOcclusionClipper({
    required this.center,
    required this.occlusionRadius,
  });

  @override
  Path getClip(Size size) {
    final outerRect = Rect.fromLTWH(
      -size.width,
      -size.height,
      size.width * 3,
      size.height * 3,
    );
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(outerRect)
      ..addOval(Rect.fromCircle(center: center, radius: occlusionRadius));
  }

  @override
  bool shouldReclip(covariant _PlanetInnerOcclusionClipper oldClipper) {
    return oldClipper.center != center ||
        oldClipper.occlusionRadius != occlusionRadius;
  }
}
