import 'package:flutter/material.dart';

import 'package:learnpoint_mobile/features/siswa/quiz/config/quiz_assets.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_level_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_per_mapel_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_play_screen.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_result_review_screen.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/services/quiz_api_service.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_difficulty_locked_dialog_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_level_map_section_widget.dart';

class QuizLevel extends StatefulWidget {
  final QuizPerMapelM? themeItem;
  final QuizScenePreset? scenePreset;
  final String? sceneThemeOverride;

  const QuizLevel({
    super.key,
    this.themeItem,
    this.scenePreset,
    this.sceneThemeOverride,
  });

  @override
  State<QuizLevel> createState() => _QuizLevelState();
}

class _QuizLevelState extends State<QuizLevel> {
  QuizAdventureMapData? _mapData;
  bool _isLoading = true;
  String _selectedDifficulty = 'Mudah';
  bool _hasInitializedDifficulty = false;

  @override
  void initState() {
    super.initState();
    _loadLevelsFromApi();
  }

  Future<void> _loadLevelsFromApi() async {
    final quizId = widget.themeItem?.id;
    if (quizId == null) {
      if (!mounted) return;
      setState(() {
        _mapData = null;
        _isLoading = false;
      });
      return;
    }

    if (_mapData == null && mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final apiMapData = await QuizApiService.fetchQuizAdventureMap(quizId);
      if (!mounted) return;
      final hasAnyQuestion = apiMapData.levelsByDifficulty.values.any(
        (levels) => levels.any((l) => l.hasQuestions),
      );
      setState(() {
        _mapData = hasAnyQuestion ? apiMapData : null;
        if (hasAnyQuestion &&
            (!_hasInitializedDifficulty ||
                !apiMapData.activeDifficulties.contains(_selectedDifficulty))) {
          _selectedDifficulty = apiMapData.currentDifficulty;
          _hasInitializedDifficulty = true;
        }
        _isLoading = false;
      });
    } catch (_) {
      // Tidak fallback ke data dummy: biarkan kosong agar tampil "Quiz belum ada"
      if (!mounted) return;
      setState(() {
        _mapData = null;
        _isLoading = false;
      });
    }
  }

  void _handleSelectDifficulty(String targetDifficulty) {
    final mapData = _mapData;
    if (mapData == null) return;
    if (targetDifficulty.toLowerCase() == _selectedDifficulty.toLowerCase()) {
      return;
    }

    final unlocked = mapData.isDifficultyUnlocked(targetDifficulty);
    if (!unlocked) {
      _showLockedDifficultyModal(targetDifficulty);
      return;
    }

    setState(() {
      _selectedDifficulty = targetDifficulty;
    });
  }

  void _handleNextDifficultyTap() {
    final mapData = _mapData;
    if (mapData == null) return;
    final nextDiff = mapData.nextDifficultyAfter(_selectedDifficulty);
    if (nextDiff == null) return;

    final unlocked = mapData.isDifficultyUnlocked(nextDiff);
    if (!unlocked) {
      _showLockedDifficultyModal(nextDiff);
      return;
    }

    setState(() {
      _selectedDifficulty = nextDiff;
    });
  }

  Future<void> _showLockedDifficultyModal(String targetDifficulty) async {
    final mapData = _mapData;
    if (mapData == null) return;
    final currentLevels = mapData.levelsFor(_selectedDifficulty);
    final availableLevels = currentLevels
        .where((l) => l.hasQuestions)
        .toList();
    final completedCount = availableLevels
        .where((l) => l.isCompleted)
        .length;

    QuizLevelNodeModel? activeNode;
    for (final lvl in availableLevels) {
      if (lvl.isUnlocked && !lvl.isCompleted) {
        activeNode = lvl;
        break;
      }
    }
    activeNode ??= availableLevels.isNotEmpty ? availableLevels.first : null;

    await QuizDifficultyLockedDialogWidget.show(
      context,
      currentDifficulty: _selectedDifficulty,
      targetDifficulty: targetDifficulty,
      completedLevels: completedCount,
      totalAvailableLevels: availableLevels.length,
      activeLevelNode: activeNode,
      onPlayActiveLevel: activeNode != null
          ? () => _openLevelToPlay(activeNode!)
          : null,
    );
  }

  Future<void> _openLevelToPlay(QuizLevelNodeModel levelNode) async {
    final themeTitle = widget.themeItem?.title ?? 'Geometri';
    final themeColor = widget.themeItem?.color ?? const Color(0xFF4338CA);
    final quizId = widget.themeItem?.id;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizPlayScreen(
          quizId: quizId,
          themeTitle: '$themeTitle ($_selectedDifficulty)',
          levelNumber: levelNode.arcLevelNum,
          arc: levelNode.arc ?? _selectedDifficulty,
          arcLevelNum: levelNode.arcLevelNum,
          step: levelNode.step,
          themeColor: themeColor,
        ),
      ),
    );

    if (mounted && quizId != null) {
      await _loadLevelsFromApi();
    }
  }

  QuizScenePreset get _resolvedPreset {
    if (widget.scenePreset != null) {
      return widget.scenePreset!;
    }
    final sceneId =
        widget.sceneThemeOverride ?? widget.themeItem?.levelSceneTheme ?? 'chess';
    return QuizAssets.resolveScenePreset(sceneId: sceneId);
  }

  @override
  Widget build(BuildContext context) {
    final themeTitle = widget.themeItem?.title ?? 'Geometri';
    final themeColor = widget.themeItem?.color ?? const Color(0xFF4338CA);
    final activePreset = _resolvedPreset;
    final quizId = widget.themeItem?.id;

    final mapData = _mapData;
    if (_isLoading) {
      return Scaffold(
        backgroundColor: activePreset.fallbackBgColor,
        body: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    if (mapData == null) {
      return Scaffold(
        backgroundColor: activePreset.fallbackBgColor,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xCC09131F),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1.4,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.quiz_outlined,
                      size: 52,
                      color: Colors.white70,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Quiz belum ada',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Belum ada level atau soal kuis yang tersedia untuk tema ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Kembali'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0F172A),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final currentLevels = mapData.levelsFor(_selectedDifficulty);
    final nextDifficulty = mapData.nextDifficultyAfter(_selectedDifficulty);
    final isNextUnlocked = nextDifficulty != null &&
        mapData.isDifficultyUnlocked(nextDifficulty);

    return Scaffold(
      backgroundColor: activePreset.fallbackBgColor,
      body: QuizLevelMapSectionWidget(
        themeTitle: themeTitle,
        themeColor: themeColor,
        scenePreset: activePreset,
        sceneTheme: activePreset.id,
        levels: currentLevels,
        currentDifficulty: _selectedDifficulty,
        activeDifficulties: mapData.activeDifficulties,
        nextDifficulty: nextDifficulty,
        isNextDifficultyUnlocked: isNextUnlocked,
        onSelectDifficulty: _handleSelectDifficulty,
        onNextDifficultyTap: _handleNextDifficultyTap,
        onLevelTap: (levelNode) async {
          // 1. Jika level pada difficulty ini belum diinput soal oleh guru -> terkunci
          if (!levelNode.hasQuestions) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${levelNode.title} ($_selectedDifficulty) terkunci karena belum diinput soal oleh guru.',
                ),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
              ),
            );
            return;
          }

          // 2. Jika level sudah ada soal tapi belum terbuka karena level sebelumnya belum selesai
          if (!levelNode.isUnlocked) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${levelNode.title} ($_selectedDifficulty) masih terkunci! Selesaikan level sebelumnya dulu.',
                ),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
              ),
            );
            return;
          }

          // 3. Jika level sudah selesai dikerjakan -> buka halaman hasil & pembahasan level
          if (quizId != null && levelNode.isCompleted) {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QuizResultReviewScreen(
                  quizId: quizId,
                  arc: levelNode.arc ?? _selectedDifficulty,
                  levelNum: levelNode.arcLevelNum,
                  step: levelNode.step,
                  title: '${levelNode.title} ($_selectedDifficulty)',
                ),
              ),
            );
            return;
          }

          await _openLevelToPlay(levelNode);
        },
      ),
    );
  }
}
