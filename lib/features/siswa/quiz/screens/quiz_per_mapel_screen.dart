import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'package:learnpoint_mobile/features/siswa/materi/models/materi_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/config/quiz_assets.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_per_mapel_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_level_screen.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_per_mapel_loading_screen.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/services/quiz_api_service.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_back_header_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_per_mapel/quiz_evaporating_hand_decoration_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_per_mapel/quiz_per_mapel_background_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_per_mapel/quiz_theme_list_section_widget.dart';

class QuizPerMapel extends StatefulWidget {
  final MateriModel? subject;

  /// Daftar kuis yang sudah dimuat sebelumnya (oleh QuizPerMapelLoadingScreen).
  /// Jika diisi, halaman tidak perlu memanggil API lagi.
  final List<QuizPerMapelM>? initialThemes;

  const QuizPerMapel({super.key, this.subject, this.initialThemes});

  @override
  State<QuizPerMapel> createState() => _QuizPerMapelState();
}

class _QuizPerMapelState extends State<QuizPerMapel>
    with WidgetsBindingObserver {
  static const double _defaultBgmVolume = 0.4;
  late final AudioPlayer _bgmPlayer;
  bool _isMuted = false;
  bool _isReturning = false;

  List<QuizPerMapelM> _themes = const [];
  bool _isLoadingThemes = false;

  Future<void> _handleBackToQuiz() async {
    if (_isReturning) return;
    _isReturning = true;

    try {
      await _bgmPlayer.stop();
    } catch (_) {}

    if (!mounted) return;
    final currentSubject = widget.subject ?? subjek.first;

    await Navigator.of(context).pushReplacement(
      quizSlideRoute<void>(
        QuizPerMapelLoadingScreen(
          subject: currentSubject,
          isReturning: true,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bgmPlayer = AudioPlayer();
    _initBgm();
    final preloaded = widget.initialThemes;
    if (preloaded != null) {
      _themes = preloaded;
    } else {
      _loadQuizzesFromApi();
    }
  }

  Future<void> _loadQuizzesFromApi() async {
    setState(() {
      _isLoadingThemes = true;
    });
    try {
      final quizzes = await QuizApiService.fetchQuizzes(
        mapelId: widget.subject?.id,
      );
      if (!mounted) return;
      setState(() {
        _themes = quizzes;
        _isLoadingThemes = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _themes = const [];
        _isLoadingThemes = false;
      });
    }
  }

  Future<void> _initBgm() async {
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(_defaultBgmVolume);
      await _bgmPlayer.play(AssetSource('audio/bgm/The_Last_Threshold.mp3'));
    } catch (e) {
      debugPrint('Gagal memutar BGM: $e');
    }
  }

  Future<void> _toggleMute() async {
    setState(() {
      _isMuted = !_isMuted;
    });
    if (_isMuted) {
      await _bgmPlayer.setVolume(0.0);
      await _bgmPlayer.pause();
    } else {
      await _bgmPlayer.setVolume(_defaultBgmVolume);
      await _bgmPlayer.resume();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _bgmPlayer.pause();
    } else if (state == AppLifecycleState.resumed && !_isMuted) {
      _bgmPlayer.resume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bgmPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rawTitle = widget.subject?.materi ?? 'Matematika';
    final subjectTitle = rawTitle.isNotEmpty
        ? '${rawTitle[0].toUpperCase()}${rawTitle.substring(1)}'
        : rawTitle;
    final planetGroup =
        widget.subject?.planetGroup ?? QuizAssets.planetGroupAt(0);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackToQuiz();
        }
      },
      child: Scaffold(
        backgroundColor: planetGroup.radialBgColor,
        body: Stack(
          children: [
            // 1. Layer Background: Satu warna sesuai planetGroup.radialBgColor
            //    + efek kabut gelap bergelombang di atas dan bawah layar
            Positioned.fill(
              child: QuizPerMapelBackgroundWidget(
                baseColor: planetGroup.radialBgColor,
              ),
            ),

            // 2. Layer Hiasan handDecorAsset sesuai planetGroup
            Positioned.fill(
              child: QuizEvaporatingHandDecorationWidget(
                imageAsset: planetGroup.handDecorAsset,
              ),
            ),

            // 3. Layer Konten Utama
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Atas: Tombol Back, Judul Mapel & Tombol Musik
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4),
                    child: QuizBackHeaderWidget(
                      title: subjectTitle,
                      onBackTap: _handleBackToQuiz,
                      trailing: InkWell(
                        onTap: _toggleMute,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isMuted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Area Radial Menu (Planet + Pilihan Tema)
                  Expanded(
                    child: QuizThemeListSectionWidget(
                      subject: widget.subject,
                      subjectTitle: subjectTitle,
                      themes: _themes,
                      isLoading: _isLoadingThemes,
                      onThemeTap: (item) async {
                        await _bgmPlayer.pause();
                        if (!context.mounted) return;
                        final scenePreset = item.resolveScenePreset(planetGroup);
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => QuizLevel(
                              themeItem: item,
                              scenePreset: scenePreset,
                              sceneThemeOverride: scenePreset.id,
                            ),
                          ),
                        );
                        if (mounted && !_isMuted) {
                          await _bgmPlayer.resume();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
