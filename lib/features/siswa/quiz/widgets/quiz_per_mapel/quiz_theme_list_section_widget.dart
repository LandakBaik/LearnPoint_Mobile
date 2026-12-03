import 'package:flutter/material.dart';

import 'package:learnpoint_mobile/features/siswa/materi/models/materi_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/config/quiz_assets.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_per_mapel_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_level_screen.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_per_mapel/quiz_planet_center_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_per_mapel/quiz_radial_menu_items_layer_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_per_mapel/quiz_radial_pagination_controls_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_per_mapel/quiz_sword_stab_light_overlay_widget.dart';

class QuizThemeListSectionWidget extends StatefulWidget {
  final MateriModel? subject;
  final String subjectTitle;
  final List<QuizPerMapelM> themes;
  final bool isLoading;
  final ValueChanged<QuizPerMapelM>? onThemeTap;

  const QuizThemeListSectionWidget({
    super.key,
    this.subject,
    required this.subjectTitle,
    required this.themes,
    this.isLoading = false,
    this.onThemeTap,
  });

  @override
  State<QuizThemeListSectionWidget> createState() =>
      _QuizThemeListSectionWidgetState();
}

class _QuizThemeListSectionWidgetState extends State<QuizThemeListSectionWidget>
    with SingleTickerProviderStateMixin {
  static const int _itemsPerPage = 4;
  int _currentPage = 0;

  // State untuk animasi pedang menancap & layar gelap loading sebelum pindah halaman
  late final AnimationController _stabTransitionController;
  int? _stabbingSlotIndex;
  String? _stabbingThemeTitle;

  @override
  void initState() {
    super.initState();
    // Durasi 1800ms (1.8 detik) agar animasi menancap dan cahaya membesar terasa dramatis & tidak terlalu cepat
    _stabTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void dispose() {
    _stabTransitionController.dispose();
    super.dispose();
  }

  int get _totalPages =>
      (widget.themes.length / _itemsPerPage).ceil().clamp(1, 999);

  List<QuizPerMapelM> get _currentPageItems {
    final startIndex = _currentPage * _itemsPerPage;
    if (startIndex >= widget.themes.length) return const [];
    final endIndex =
        (startIndex + _itemsPerPage).clamp(0, widget.themes.length);
    return widget.themes.sublist(startIndex, endIndex);
  }

  void _goToPreviousPage() {
    if (_stabbingSlotIndex != null) return;
    if (_currentPage > 0) {
      setState(() {
        _currentPage--;
      });
    }
  }

  void _goToNextPage() {
    if (_stabbingSlotIndex != null) return;
    if (_currentPage < _totalPages - 1) {
      setState(() {
        _currentPage++;
      });
    }
  }

  Future<void> _handleSlotTap(int slotIndex, QuizPerMapelM item) async {
    if (_stabbingSlotIndex != null) return;

    setState(() {
      _stabbingSlotIndex = slotIndex;
      _stabbingThemeTitle = item.title;
    });

    final planetGroup =
        widget.subject?.planetGroup ?? QuizAssets.planetGroupAt(0);
    final scenePreset = item.resolveScenePreset(planetGroup);

    // Jalankan animasi pedang menancap -> layar menjadi gelap & langsung jadi layar loading
    // sambil melakukan precache gambar background QuizLevel
    await Future.wait([
      _stabTransitionController.forward(from: 0.0),
      Future<void>(() async {
        if (!mounted) return;
        try {
          await precacheImage(AssetImage(scenePreset.baseSkyAsset), context);
          for (final layer in scenePreset.layersBackToFront) {
            if (!mounted) return;
            await precacheImage(AssetImage(layer.assetPath), context);
          }
        } catch (_) {}
      }),
    ]);

    if (!mounted) return;

    // Pindah ke halaman QuizLevel tanpa animasi slide (fade halus dari layar loading gelap)
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) =>
            QuizLevel(
              themeItem: item,
              scenePreset: scenePreset,
              sceneThemeOverride: scenePreset.id,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    );

    // Reset posisi pedang & layar gelap saat user menekan tombol Back dari QuizLevel
    if (mounted) {
      _stabTransitionController.reset();
      setState(() {
        _stabbingSlotIndex = null;
        _stabbingThemeTitle = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedSubject = widget.subjectTitle.isNotEmpty
        ? '${widget.subjectTitle[0].toUpperCase()}${widget.subjectTitle.substring(1)}'
        : widget.subjectTitle;

    final planetColor =
        widget.subject?.iconColor ?? const Color(0xFF2DD4BF);
    final planetGroup =
        widget.subject?.planetGroup ?? QuizAssets.planetGroupAt(0);
    final heroTag =
        'quiz_planet_${widget.subject?.materi ?? widget.subjectTitle}';

    return LayoutBuilder(
      builder: (context, constraints) {
        final center = Offset(
          constraints.maxWidth / 2,
          constraints.maxHeight * 0.48,
        );

        // Ukuran planet di tengah dan ukuran bilah menu
        final double planetSize =
            (constraints.maxWidth * 0.40).clamp(145.0, 210.0);
        final double planetRadius = planetSize / 2;
        const double shardGap = 6.0;
        final double shardWidth =
            (constraints.maxWidth * 0.28).clamp(102.0, 142.0);
        const double shardHeight = 56.0;

        return AnimatedBuilder(
          animation: _stabTransitionController,
          builder: (context, _) {
            final stabProgress = _stabTransitionController.value;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                // 1. Layer Pilihan Menu di Sekeliling Planet
                //    Tidak menurunkan opacity planet secara terpisah agar bilah pedang di belakang
                //    planet tidak pernah terlihat tembus; peredupan layar ditangani mulus oleh
                //    `QuizSwordStabLightOverlayWidget` di atas keduanya.
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    child: QuizRadialMenuItemsLayerWidget(
                      key: ValueKey<int>(_currentPage),
                      currentItems: _currentPageItems,
                      menuShardAsset: planetGroup.menuShardAsset,
                      center: center,
                      planetRadius: planetRadius,
                      shardGap: shardGap,
                      shardWidth: shardWidth,
                      shardHeight: shardHeight,
                      stabbingSlotIndex: _stabbingSlotIndex,
                      stabProgress: stabProgress,
                      onSlotTap: _handleSlotTap,
                    ),
                  ),
                ),

                // 2. Lingkaran Tengah (Planet Mapel dari halaman Quiz)
                Positioned(
                  left: center.dx - planetRadius,
                  top: center.dy - planetRadius,
                  width: planetSize,
                  height: planetSize,
                  child: IgnorePointer(
                    child: Hero(
                      tag: heroTag,
                      child: QuizPlanetCenterWidget(
                        title: formattedSubject,
                        baseColor: planetColor,
                        imageAsset: widget.subject?.planetImageAsset,
                      ),
                    ),
                  ),
                ),

                // 3. Pesan kosong jika belum ada quiz untuk mapel ini
                if (!widget.isLoading && widget.themes.isEmpty)
                  Positioned(
                    left: 24,
                    right: 24,
                    top: (center.dy - planetRadius - 82).clamp(16.0, 220.0),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC09131F),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Quiz belum ada',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Belum ada kuis yang tersedia untuk mata pelajaran ini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // 4. Tombol Previous & Next di Bagian Bawah
                if (_totalPages > 1)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 28,
                    child: Opacity(
                      opacity: (1.0 - (stabProgress * 2.5)).clamp(0.0, 1.0),
                      child: Center(
                        child: QuizRadialPaginationControlsWidget(
                          currentPage: _currentPage,
                          totalPages: _totalPages,
                          onPrevious: _goToPreviousPage,
                          onNext: _goToNextPage,
                        ),
                      ),
                    ),
                  ),

                // 5. Overlay Gelap dari Titik Pedang Menancap yang Langsung Menjadi Layar Loading
                if (_stabbingSlotIndex != null)
                  Positioned.fill(
                    child: QuizSwordStabLightOverlayWidget(
                      progress: stabProgress,
                      loadingTitle: _stabbingThemeTitle,
                      center:
                          QuizRadialMenuItemsLayerWidget.calculateStabImpactOffset(
                        slotIndex: _stabbingSlotIndex!,
                        center: center,
                        planetRadius: planetRadius,
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
