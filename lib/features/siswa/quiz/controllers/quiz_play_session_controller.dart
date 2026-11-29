import 'dart:async';
import 'package:flutter/material.dart';

import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_question_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/services/quiz_api_service.dart';

/// Controller yang mengelola seluruh state, stopwatch hitung maju, power-up (maks 1 per soal),
/// dan komunikasi API untuk sesi permainan kuis (`QuizPlayScreen`).
class QuizPlaySessionController extends ChangeNotifier {
  final int? quizId;
  final String? arc;
  final int levelNumber;
  final int? arcLevelNum;
  final int? step;

  List<QuizPlayQuestionModel> questions;

  Timer? _elapsedTimer;
  Timer? _autoNextTimer;
  bool _disposed = false;

  bool isLoadingApi = false;
  int currentIndex = 0;

  /// Waktu pengerjaan berjalan maju (detik) dari 00:00 hingga level selesai.
  int elapsedSeconds = 0;

  int gemsScore = 0;
  int correctCount = 0;
  int? submittedStars;
  double? submittedNilai;
  int? submittedDurationSeconds;

  int? selectedOptionIndex;
  bool isAnswerLocked = false;
  bool isQuizStarted = false;

  final Map<String, String> submittedAnswers = {};

  int power5050Remaining = 0;
  int powerExtraTimeRemaining = 0;
  int powerDoublePointsRemaining = 0;
  int powerPiratesCompassRemaining = 0;

  Set<int> eliminatedOptions = {};
  bool isDoublePointsActive = false;
  bool isPiratesCompassUsedOnQuestion = false;
  bool isExtraTimeUsedOnQuestion = false;
  String? currentHintText;

  /// Menyimpan daftar index soal yang sudah pernah memakai 1 power pada sesi ini.
  /// Aturan: Setiap soal hanya boleh menggunakan maksimal 1 power.
  final Set<int> _questionsWithPowerUsed = {};
  Map<int, Map<String, dynamic>> _questionStates = {};

  final VoidCallback? onQuizFinished;
  final void Function(String message, {Color? bgColor})? onShowSnackBar;

  QuizPlaySessionController({
    required this.quizId,
    required this.arc,
    required this.levelNumber,
    required this.arcLevelNum,
    required this.step,
    List<QuizPlayQuestionModel>? customQuestions,
    this.onQuizFinished,
    this.onShowSnackBar,
  }) : questions = (customQuestions != null && customQuestions.isNotEmpty)
            ? customQuestions
            : defaultQuizPlayQuestions;

  QuizPlayQuestionModel get currentQuestion => questions[currentIndex];

  int get totalPowersRemaining =>
      power5050Remaining +
      powerExtraTimeRemaining +
      powerDoublePointsRemaining +
      powerPiratesCompassRemaining;

  /// Bernilai `true` jika soal yang sedang aktif sudah menggunakan 1 power
  /// (baik dari klik di sesi ini maupun dari `question_states` server).
  bool get isPowerUsedOnCurrentQuestion =>
      _questionsWithPowerUsed.contains(currentIndex) ||
      eliminatedOptions.isNotEmpty ||
      isDoublePointsActive ||
      isPiratesCompassUsedOnQuestion ||
      isExtraTimeUsedOnQuestion;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadQuizData({required bool hasCustomQuestions}) async {
    if (quizId == null || hasCustomQuestions) return;

    isLoadingApi = true;
    _safeNotify();

    try {
      final results = await Future.wait([
        QuizApiService.fetchQuestionsForLevel(
          quizId: quizId!,
          arc: arc,
          levelNum: arcLevelNum ?? levelNumber,
          step: step,
        ),
        QuizApiService.fetchQuizPowers(quizId!)
            .then<({
              List<QuizPowerItemModel> powers,
              Map<int, Map<String, dynamic>> questionStates,
            })?>((val) => val)
            .catchError((_) => null),
      ]);

      final fetchedQuestions = results[0] as List<QuizPlayQuestionModel>;
      final powersData = results[1] as ({
        List<QuizPowerItemModel> powers,
        Map<int, Map<String, dynamic>> questionStates,
      })?;

      if (!_disposed && fetchedQuestions.isNotEmpty) {
        questions = fetchedQuestions;
        if (powersData != null) {
          _syncPowersFromApi(powersData.powers);
          _questionStates = powersData.questionStates;
        }
        applyQuestionStateForCurrentQuestion();
      }
    } on QuizApiException catch (e) {
      onShowSnackBar?.call(e.message);
    } catch (_) {
      // Fallback ke defaultQuizPlayQuestions jika gagal memuat
    } finally {
      isLoadingApi = false;
      _safeNotify();
    }
  }

  void _syncPowersFromApi(List<QuizPowerItemModel> powers) {
    int countFor(String kode) {
      for (final p in powers) {
        if (p.kode == kode && p.isActive) return p.jumlah;
      }
      return 0;
    }

    power5050Remaining = countFor('remove_wrong_answer');
    powerDoublePointsRemaining =
        countFor('two_x_score') + countFor('double_side_knife');
    powerExtraTimeRemaining = countFor('second_chance');
    powerPiratesCompassRemaining = countFor('pirates_compass');
  }

  void startQuiz() {
    isQuizStarted = true;
    elapsedSeconds = 0;
    _safeNotify();
    _resumeElapsedTimer();
  }

  void _resumeElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed || !isQuizStarted) return;
      elapsedSeconds++;
      _safeNotify();
    });
  }

  void _pauseElapsedTimer() {
    _elapsedTimer?.cancel();
  }

  void selectOption(int optionIndex) {
    if (!isQuizStarted ||
        isAnswerLocked ||
        eliminatedOptions.contains(optionIndex)) {
      return;
    }

    _pauseElapsedTimer();
    final currentQ = currentQuestion;
    final selectedKey = currentQ.keyAt(optionIndex);
    if (currentQ.id != null) {
      submittedAnswers[currentQ.id.toString()] = selectedKey;
      if (quizId != null) {
        unawaited(
          QuizApiService.saveDraft(
            quizId: quizId!,
            jawaban: {currentQ.id.toString(): selectedKey},
          ).catchError((_) {}),
        );
      }
    }

    final hasLocalKey = currentQ.correctIndex >= 0;
    final isLocalCorrect =
        hasLocalKey && optionIndex == currentQ.correctIndex;

    selectedOptionIndex = optionIndex;
    isAnswerLocked = true;
    if (isLocalCorrect) {
      final earned = isDoublePointsActive
          ? currentQ.rewardGems * 2
          : currentQ.rewardGems;
      gemsScore += earned;
      correctCount++;
    }
    _safeNotify();

    _scheduleNextQuestion();
  }

  void _scheduleNextQuestion() {
    _autoNextTimer?.cancel();
    _autoNextTimer = Timer(const Duration(milliseconds: 1350), () {
      if (_disposed) return;
      if (currentIndex < questions.length - 1) {
        currentIndex++;
        selectedOptionIndex = null;
        isAnswerLocked = false;
        eliminatedOptions = {};
        isDoublePointsActive = false;
        isPiratesCompassUsedOnQuestion = false;
        isExtraTimeUsedOnQuestion = false;
        currentHintText = null;
        _safeNotify();
        applyQuestionStateForCurrentQuestion();
        _resumeElapsedTimer();
      } else {
        _pauseElapsedTimer();
        onQuizFinished?.call();
      }
    });
  }

  Future<void> submitFinalAnswers() async {
    _pauseElapsedTimer();
    submittedDurationSeconds = elapsedSeconds;
    if (quizId == null || submittedAnswers.isEmpty) return;

    try {
      final submitResult = await QuizApiService.submitQuizLevel(
        quizId: quizId!,
        jawaban: submittedAnswers,
        durasiDetik: elapsedSeconds,
        arc: arc,
        levelNum: arcLevelNum ?? levelNumber,
        step: step,
      );
      if (!_disposed) {
        correctCount = submitResult.jumlahBenar;
        gemsScore = submitResult.koinDidapat;
        submittedStars = submitResult.bintang;
        submittedNilai = submitResult.nilai;
        if (submitResult.durasiDetik > 0) {
          submittedDurationSeconds = submitResult.durasiDetik;
        }
        _safeNotify();
      }
    } on QuizApiException catch (e) {
      onShowSnackBar?.call(e.message);
    } catch (_) {}
  }

  void resetForLocalRetry() {
    currentIndex = 0;
    selectedOptionIndex = null;
    isAnswerLocked = false;
    correctCount = 0;
    gemsScore = 0;
    elapsedSeconds = 0;
    submittedStars = null;
    submittedNilai = null;
    submittedDurationSeconds = null;
    eliminatedOptions = {};
    isDoublePointsActive = false;
    isPiratesCompassUsedOnQuestion = false;
    isExtraTimeUsedOnQuestion = false;
    currentHintText = null;
    _questionsWithPowerUsed.clear();
    _safeNotify();
    _resumeElapsedTimer();
  }

  void applyQuestionStateForCurrentQuestion() {
    if (questions.isEmpty || currentIndex >= questions.length) return;
    final soalId = currentQuestion.id;
    if (soalId == null) return;
    final state = _questionStates[soalId];
    if (state != null && state.isNotEmpty) {
      _questionsWithPowerUsed.add(currentIndex);
      applyEffectPayload(state);
    }
  }

  void applyEffectPayload(
    Map<String, dynamic> rawEffect, {
    bool showCompassToast = false,
  }) {
    if (questions.isEmpty || currentIndex >= questions.length) return;
    final currentQ = currentQuestion;

    final effect = rawEffect['effect'] is Map<String, dynamic>
        ? rawEffect['effect'] as Map<String, dynamic>
        : (rawEffect['pirates_compass'] is Map<String, dynamic>
            ? rawEffect['pirates_compass'] as Map<String, dynamic>
            : rawEffect);

    final rawEliminated = effect['eliminated_options'];
    final newIndices = <int>{};
    final eliminatedKeys = <String>{};
    if (rawEliminated is List) {
      for (final key in rawEliminated) {
        final cleanKey = key.toString().trim().toLowerCase();
        if (cleanKey.isEmpty) continue;
        eliminatedKeys.add(cleanKey);
        final idx = currentQ.indexForKey(cleanKey);
        if (idx >= 0) newIndices.add(idx);
      }
    }

    final rawHint = (effect['hint_text'] ?? '').toString().trim();
    final hasTwoX = rawEffect['two_x_score'] == true ||
        rawEffect['double_side_knife'] == true ||
        effect['score_multiplier'] == 2;

    if (newIndices.isNotEmpty) {
      eliminatedOptions = {...eliminatedOptions, ...newIndices};
      _questionsWithPowerUsed.add(currentIndex);
    }
    if (hasTwoX) {
      isDoublePointsActive = true;
      _questionsWithPowerUsed.add(currentIndex);
    }
    if (selectedOptionIndex != null &&
        eliminatedOptions.contains(selectedOptionIndex)) {
      selectedOptionIndex = null;
      isAnswerLocked = false;
    }
    if (currentQ.id != null) {
      final soalKey = currentQ.id.toString();
      final savedKey = submittedAnswers[soalKey]?.trim().toLowerCase();
      if (savedKey != null && eliminatedKeys.contains(savedKey)) {
        submittedAnswers.remove(soalKey);
      }
    }
    if (rawHint.isNotEmpty) {
      currentHintText = rawHint;
      isPiratesCompassUsedOnQuestion = true;
      _questionsWithPowerUsed.add(currentIndex);
    }
    _safeNotify();

    if (showCompassToast && newIndices.isNotEmpty) {
      final sortedIndices = newIndices.toList()..sort();
      final labels =
          sortedIndices.map((i) => String.fromCharCode(65 + i)).join(', ');
      onShowSnackBar?.call(
        'Kompas menunjuk Pilihan $labels sebagai jawaban yang salah',
        bgColor: const Color(0xFF0F766E),
      );
    }
  }

  bool _guardSinglePowerPerQuestion() {
    if (isPowerUsedOnCurrentQuestion) {
      onShowSnackBar?.call(
        'Hanya boleh menggunakan 1 Power pada setiap soal!',
        bgColor: const Color(0xFFB45309),
      );
      return false;
    }
    return true;
  }

  Future<void> usePower5050() async {
    if (power5050Remaining <= 0 || !_guardSinglePowerPerQuestion()) return;

    final currentQ = currentQuestion;
    if (quizId != null && currentQ.id != null) {
      try {
        final effect = await QuizApiService.usePower(
          quizId: quizId!,
          soalId: currentQ.id!,
          powerKode: 'remove_wrong_answer',
        );
        power5050Remaining--;
        _questionsWithPowerUsed.add(currentIndex);
        applyEffectPayload(effect);
        return;
      } on QuizApiException catch (e) {
        onShowSnackBar?.call(e.message);
        return;
      } catch (_) {}
    }

    final wrongIndices = List<int>.generate(currentQ.options.length, (i) => i)
        .where((i) => i != currentQ.correctIndex)
        .toList()
      ..shuffle();

    power5050Remaining--;
    _questionsWithPowerUsed.add(currentIndex);
    eliminatedOptions = wrongIndices.take(2).toSet();
    _safeNotify();
  }

  Future<void> usePowerPiratesCompass() async {
    if (powerPiratesCompassRemaining <= 0 || !_guardSinglePowerPerQuestion()) {
      return;
    }

    final currentQ = currentQuestion;
    if (quizId != null && currentQ.id != null) {
      try {
        final effect = await QuizApiService.usePower(
          quizId: quizId!,
          soalId: currentQ.id!,
          powerKode: 'pirates_compass',
        );
        powerPiratesCompassRemaining--;
        isPiratesCompassUsedOnQuestion = true;
        _questionsWithPowerUsed.add(currentIndex);
        applyEffectPayload(effect, showCompassToast: true);
        return;
      } on QuizApiException catch (e) {
        onShowSnackBar?.call(e.message);
        return;
      } catch (_) {}
    }

    final wrongIndices = List<int>.generate(currentQ.options.length, (i) => i)
        .where(
          (i) => i != currentQ.correctIndex && !eliminatedOptions.contains(i),
        )
        .toList()
      ..shuffle();

    if (wrongIndices.isEmpty) return;
    final pickedIdx = wrongIndices.first;
    final displayLetter = String.fromCharCode(65 + pickedIdx);
    final wrongText = currentQ.options[pickedIdx];

    powerPiratesCompassRemaining--;
    isPiratesCompassUsedOnQuestion = true;
    _questionsWithPowerUsed.add(currentIndex);
    eliminatedOptions = {...eliminatedOptions, pickedIdx};
    if (selectedOptionIndex == pickedIdx) {
      selectedOptionIndex = null;
      isAnswerLocked = false;
    }
    currentHintText =
        'Kompas Bajak Laut menunjuk 1 jawaban yang salah: "$wrongText".';
    _safeNotify();

    onShowSnackBar?.call(
      'Kompas menunjuk Pilihan $displayLetter sebagai jawaban yang salah',
      bgColor: const Color(0xFF0F766E),
    );
  }

  Future<void> usePowerExtraTime() async {
    if (powerExtraTimeRemaining <= 0 || !_guardSinglePowerPerQuestion()) return;

    final currentQ = currentQuestion;
    if (quizId != null && currentQ.id != null) {
      try {
        await QuizApiService.usePower(
          quizId: quizId!,
          soalId: currentQ.id!,
          powerKode: 'second_chance',
        );
      } on QuizApiException catch (e) {
        onShowSnackBar?.call(e.message);
        return;
      } catch (_) {}
    }

    powerExtraTimeRemaining--;
    isExtraTimeUsedOnQuestion = true;
    _questionsWithPowerUsed.add(currentIndex);
    // Karena waktu hitung maju (durasi pengerjaan), power waktu mengurangi
    // catatan waktu pengerjaan sebesar 15 detik (minimal 0 detik).
    elapsedSeconds = (elapsedSeconds - 15).clamp(0, 999999);
    _safeNotify();
  }

  Future<void> usePowerDoublePoints() async {
    if (powerDoublePointsRemaining <= 0 || !_guardSinglePowerPerQuestion()) {
      return;
    }

    final currentQ = currentQuestion;
    if (quizId != null && currentQ.id != null) {
      try {
        await QuizApiService.usePower(
          quizId: quizId!,
          soalId: currentQ.id!,
          powerKode: 'two_x_score',
        );
      } on QuizApiException catch (e) {
        onShowSnackBar?.call(e.message);
        return;
      } catch (_) {}
    }

    powerDoublePointsRemaining--;
    isDoublePointsActive = true;
    _questionsWithPowerUsed.add(currentIndex);
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    _elapsedTimer?.cancel();
    _autoNextTimer?.cancel();
    super.dispose();
  }
}
