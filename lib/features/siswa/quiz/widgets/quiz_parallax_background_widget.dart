import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/config/quiz_assets.dart';

class QuizParallaxBackgroundWidget extends StatefulWidget {
  final double topBgHeight;

  const QuizParallaxBackgroundWidget({
    super.key,
    required this.topBgHeight,
  });

  @override
  State<QuizParallaxBackgroundWidget> createState() =>
      _QuizParallaxBackgroundWidgetState();
}

class _QuizParallaxBackgroundWidgetState
    extends State<QuizParallaxBackgroundWidget>
    with TickerProviderStateMixin {
  late final AnimationController _moveRightController;
  late final AnimationController _twinkleWaveController;
  late final AnimationController _fallenLightWaveController;
  late final Animation<double> _twinkleSweepAnimation;

  @override
  void initState() {
    super.initState();

    // Controller untuk menggeser stars2 pelan ke kanan lalu loop kembali dari kiri
    _moveRightController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 80),
    )..repeat();

    // Controller untuk gelombang kedipan bintang berurutan dari KIRI ke KANAN
    _twinkleWaveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _twinkleSweepAnimation = Tween<double>(
      begin: -2.0,
      end: 2.0,
    ).animate(_twinkleWaveController);

    // Controller untuk efek bergelombang pada cahaya fallenstar (fallenstar_light)
    _fallenLightWaveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _moveRightController.dispose();
    _twinkleWaveController.dispose();
    _fallenLightWaveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final int targetCacheWidth =
        (screenWidth * dpr).round().clamp(360, 1440);
    final int characterCacheWidth = (82 * dpr).round().clamp(82, 320);
    final bool isTickerEnabled = TickerMode.valuesOf(context).enabled;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: widget.topBgHeight,
      child: RepaintBoundary(
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Background Utama (Langit malam + tanah)
              Image.asset(
                QuizAssets.lobbyMainBg,
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                cacheWidth: targetCacheWidth,
                filterQuality: FilterQuality.medium,
              ),

              // 2. Layer Spiral Angin (Efek gelombang opacity mengalir seperti kedip bintang)
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _twinkleSweepAnimation,
                  builder: (context, spiralChild) {
                    return ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (rect) {
                        return LinearGradient(
                          begin: Alignment(
                            _twinkleSweepAnimation.value - 1.0,
                            -0.2,
                          ),
                          end: Alignment(
                            _twinkleSweepAnimation.value + 1.0,
                            0.2,
                          ),
                          tileMode: TileMode.repeated,
                          colors: [
                            Colors.white.withValues(alpha: 0.28),
                            Colors.white,
                            Colors.white.withValues(alpha: 0.40),
                            Colors.white,
                            Colors.white.withValues(alpha: 0.28),
                          ],
                          stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
                        ).createShader(rect);
                      },
                      child: spiralChild,
                    );
                  },
                  child: Image.asset(
                    QuizAssets.lobbySpiral,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    cacheWidth: targetCacheWidth,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),

              // 3. Layer 3 Bintang Kuning Besar
              Image.asset(
                QuizAssets.lobbyBigStars,
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                cacheWidth: targetCacheWidth,
                filterQuality: FilterQuality.medium,
              ),

              // 4. Layer stars2 (Bintang kecil geser pelan ke kanan & kedip berurutan dari kiri ke kanan)
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _moveRightController,
                    _twinkleSweepAnimation,
                  ]),
                  builder: (context, starChild) {
                    final dx = _moveRightController.value * screenWidth;

                    return ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (rect) {
                        // Gelombang opacity bergerak dari kiri ke kanan secara berurutan
                        return LinearGradient(
                          begin: Alignment(
                            _twinkleSweepAnimation.value - 1.0,
                            0,
                          ),
                          end: Alignment(
                            _twinkleSweepAnimation.value + 1.0,
                            0,
                          ),
                          tileMode: TileMode.repeated,
                          colors: [
                            Colors.white.withValues(alpha: 0.15),
                            Colors.white,
                            Colors.white.withValues(alpha: 0.25),
                            Colors.white,
                            Colors.white.withValues(alpha: 0.15),
                          ],
                          stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
                        ).createShader(rect);
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Gambar utama bergeser dari 0 ke kanan (screenWidth)
                          Transform.translate(
                            offset: Offset(dx, 0),
                            child: starChild,
                          ),
                          // Gambar kedua menyambung masuk dari sebelah kiri (-screenWidth menuju 0)
                          Transform.translate(
                            offset: Offset(dx - screenWidth, 0),
                            child: starChild,
                          ),
                        ],
                      ),
                    );
                  },
                  child: Image.asset(
                    QuizAssets.lobbyStars2,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    cacheWidth: targetCacheWidth,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),

              // 5. Layer Fog / Kabut Bawah (Di bawah fallenstar)
              Image.asset(
                QuizAssets.lobbyMist,
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                cacheWidth: targetCacheWidth,
                filterQuality: FilterQuality.medium,
              ),

              // 6. Layer Cahaya Fallenstar (fallenstar_light) dibuat bergelombang tanpa 10x ClipRect
              RepaintBoundary(
                child: _buildWavyFallenStarLight(targetCacheWidth),
              ),

              // 7. Layer Fallenstar (Bintang jatuh di tanah, berada di ATAS fog)
              Image.asset(
                QuizAssets.lobbyGroundStars,
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                cacheWidth: targetCacheWidth,
                filterQuality: FilterQuality.medium,
              ),

              // 8. Layer Character (Hanya dirender saat tab aktif supaya GIF tidak terus jalan di background)
              if (isTickerEnabled)
                Align(
                  alignment: const Alignment(0.0, 0.77),
                  child: RepaintBoundary(
                    child: SizedBox(
                      width: 82,
                      height: 82,
                      child: Image.asset(
                        QuizAssets.lobbyCharacter,
                        fit: BoxFit.contain,
                        alignment: Alignment.bottomCenter,
                        cacheWidth: characterCacheWidth,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Membuat efek gambar `fallenstar_light.png` bergelombang secara halus
  /// sekaligus berkilau mengalir sepanjang bintang-bintang di tanah dalam 1 layer tunggal.
  Widget _buildWavyFallenStarLight(int targetCacheWidth) {
    return AnimatedBuilder(
      animation: _fallenLightWaveController,
      builder: (context, lightImageChild) {
        final phase = _fallenLightWaveController.value * 2 * math.pi;
        final waveDx = math.sin(phase) * 2.5;
        final waveDy = math.cos(phase) * 1.2;

        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) {
            final waveShift = math.sin(phase) * 0.6;
            return LinearGradient(
              begin: Alignment(-1.2 + waveShift, 0),
              end: Alignment(1.2 + waveShift, 0),
              tileMode: TileMode.mirror,
              colors: [
                Colors.white.withValues(alpha: 0.45),
                Colors.white,
                Colors.white.withValues(alpha: 0.55),
                Colors.white,
              ],
              stops: const [0.0, 0.35, 0.7, 1.0],
            ).createShader(rect);
          },
          child: Transform.translate(
            offset: Offset(waveDx, waveDy),
            child: lightImageChild,
          ),
        );
      },
      child: Image.asset(
        QuizAssets.lobbyFallenStarLight,
        fit: BoxFit.cover,
        alignment: Alignment.bottomCenter,
        cacheWidth: targetCacheWidth,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
