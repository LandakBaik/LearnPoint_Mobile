import 'dart:async';
import 'package:flutter/material.dart';

import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_question_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/services/quiz_api_service.dart';

/// Controller yang mengelola seluruh state, timer, power-up, dan komunikasi API
/// untuk sesi permainan kuis (`QuizPlayScreen`), sehingga file screen utama tetap ringkas.
class QuizPlaySessionController extends ChangeNotifier {
  static const int maxSecondsPerQuestion = 60;

  final int? quizId;
  final String? arc;
  final int levelNumber;
  final int? arcLevelNum;
  final int? step;

  List<QuizPlayQuestionModel> questions;

  Timer? _countdownTimer;
  Timer? _autoNextTimer;
  bool _disposed = false;

  bool isLoadingApi = false;
  int currentIndex = 0;
  int remainingSeconds = maxSecondsPerQuestion;
  int elapsedSeconds = 0;
  int gemsScore = 0;
  int correctCount = 0;
  int? submittedStars;
  double? submittedNilai;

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
  String? currentHintText;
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
    _safeNotify();
    startQuestionTimer();
  }

  void startQuestionTimer() {
    _countdownTimer?.cancel();
    remainingSeconds = maxSecondsPerQuestion;
    _safeNotify();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) return;
      elapsedSeconds++;
      if (remainingSeconds > 1) {
        remainingSeconds--;
        _safeNotify();
      } else {
        remainingSeconds = 0;
        isAnswerLocked = true;
        _safeNotify();
        timer.cancel();
        _scheduleNextQuestion();
      }
    });
  }

  void selectOption(int optionIndex) {
    if (!isQuizStarted ||
        isAnswerLocked ||
        eliminatedOptions.contains(optionIndex)) {
      return;
    }

    _countdownTimer?.cancel();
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
        currentHintText = null;
        _safeNotify();
        applyQuestionStateForCurrentQuestion();
        startQuestionTimer();
      } else {
        onQuizFinished?.call();
      }
    });
  }

  Future<void> submitFinalAnswers() async {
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
    submittedStars = null;
    submittedNilai = null;
    eliminatedOptions = {};
    isDoublePointsActive = false;
    isPiratesCompassUsedOnQuestion = false;
    currentHintText = null;
    _safeNotify();
    startQuestionTimer();
  }

  void applyQuestionStateForCurrentQuestion() {
    if (questions.isEmpty || currentIndex >= questions.length) return;
    final soalId = currentQuestion.id;
    if (soalId == null) return;
    final state = _questionStates[soalId];
    if (state != null) {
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

    if (newIndices.isNotEmpty) {
      eliminatedOptions = {...eliminatedOptions, ...newIndices};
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

  Future<void> usePower5050() async {
    if (power5050Remaining <= 0 || eliminatedOptions.isNotEmpty) return;

    final currentQ = currentQuestion;
    if (quizId != null && currentQ.id != null) {
      try {
        final effect = await QuizApiService.usePower(
          quizId: quizId!,
          soalId: currentQ.id!,
          powerKode: 'remove_wrong_answer',
        );
        power5050Remaining--;
        applyEffectPayload(effect);
        return;
      } catch (_) {}
    }

    final wrongIndices = List<int>.generate(currentQ.options.length, (i) => i)
        .where((i) => i != currentQ.correctIndex)
        .toList()
      ..shuffle();

    power5050Remaining--;
    eliminatedOptions = wrongIndices.take(2).toSet();
    _safeNotify();
  }

  Future<void> usePowerPiratesCompass() async {
    if (powerPiratesCompassRemaining <= 0 || isPiratesCompassUsedOnQuestion) {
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

  void usePowerExtraTime() {
    if (powerExtraTimeRemaining <= 0) return;

    final currentQ = currentQuestion;
    if (quizId != null && currentQ.id != null) {
      unawaited(
        QuizApiService.usePower(
          quizId: quizId!,
          soalId: currentQ.id!,
          powerKode: 'second_chance',
        ).catchError((_) => <String, dynamic>{}),
      );
    }

    powerExtraTimeRemaining--;
    remainingSeconds += 15;
    _safeNotify();
  }

  Future<void> usePowerDoublePoints() async {
    if (powerDoublePointsRemaining <= 0 || isDoublePointsActive) return;

    final currentQ = currentQuestion;
    if (quizId != null && currentQ.id != null) {
      unawaited(
        QuizApiService.usePower(
          quizId: quizId!,
          soalId: currentQ.id!,
          powerKode: 'two_x_score',
        ).catchError((_) => <String, dynamic>{}),
      );
    }

    powerDoublePointsRemaining--;
    isDoublePointsActive = true;
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    _countdownTimer?.cancel();
    _autoNextTimer?.cancel();
    super.dispose();
  }
}
