import 'dart:async';
import 'package:flutter/material.dart';

import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_question_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/services/quiz_api_service.dart';

/// Controller yang mengelola seluruh state, timer hitung mundur sesuai difficulty
/// (Mudah 45d, Sedang 30d, Sulit 15d), power-up (maks 1 per soal), aturan keluar paksa,
/// dan komunikasi API untuk sesi permainan kuis (`QuizPlayScreen`).
class QuizPlaySessionController extends ChangeNotifier {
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
  bool hasLoadedApi = false;
  int currentIndex = 0;

  /// Total waktu pengerjaan berjalan maju (detik) untuk pelaporan durasi ke server.
  int elapsedSeconds = 0;

  /// Batas waktu hitung mundur per soal berdasarkan difficulty (`arc`):
  /// Mudah = 45 detik, Sedang = 30 detik, Sulit = 15 detik.
  late final int questionTimeLimitSeconds;

  /// Sisa detik hitung mundur pada soal yang sedang aktif.
  late int questionRemainingSeconds;

  /// Sisa waktu jadwal kuis dari server (`quiz.remaining_seconds`), jika kuis memiliki `waktu_selesai`.
  int? remainingDeadlineSeconds;

  int gemsScore = 0;
  int correctCount = 0;
  int? submittedStars;
  double? submittedNilai;
  int? submittedDurationSeconds;

  int? selectedOptionIndex;
  bool isAnswerLocked = false;
  bool isQuizStarted = false;
  bool isQuizFinished = false;
  bool isForfeited = false;
  bool isVerifyingSecondChance = false;

  /// Jumlah soal yang sudah sempat dijawab (atau habis waktu) pada sesi ini.
  int answeredQuestionCount = 0;

  final Map<String, String> submittedAnswers = {};

  int power5050Remaining = 0;
  int powerSecondChanceRemaining = 0;
  int powerDoublePointsRemaining = 0;
  int powerDoubleKnifeRemaining = 0;
  int powerPiratesCompassRemaining = 0;

  Set<int> eliminatedOptions = {};
  bool isDoublePointsActive = false;
  bool isDoubleKnifeActive = false;
  bool isPiratesCompassUsedOnQuestion = false;
  bool isSecondChanceUsedOnQuestion = false;
  bool isSecondChanceArmed = false;
  String? currentHintText;

  /// Menyimpan daftar index soal yang sudah pernah memakai 1 power pada sesi ini.
  /// Aturan: Setiap soal hanya boleh menggunakan maksimal 1 power.
  final Set<int> _questionsWithPowerUsed = {};
  Map<int, Map<String, dynamic>> _questionStates = {};

  final VoidCallback? onQuizFinished;
  final void Function(String message, {Color? bgColor})? onShowSnackBar;

  /// Menentukan batas waktu hitung mundur (detik) per soal sesuai difficulty:
  /// - Mudah: 45 detik
  /// - Sedang: 30 detik
  /// - Sulit: 15 detik
  static int countdownSecondsForDifficulty(String? difficulty) {
    final normalized = (difficulty ?? '').trim().toLowerCase();
    if (normalized.contains('sulit') || normalized.contains('hard')) {
      return 15;
    }
    if (normalized.contains('sedang') || normalized.contains('medium')) {
      return 30;
    }
    return 45;
  }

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
            ? List<QuizPlayQuestionModel>.from(customQuestions)
            : const [] {
    questionTimeLimitSeconds = countdownSecondsForDifficulty(arc);
    questionRemainingSeconds = questionTimeLimitSeconds;
    if (customQuestions != null && customQuestions.isNotEmpty) {
      hasLoadedApi = true;
    }
  }

  bool get hasQuestions => questions.isNotEmpty;

  QuizPlayQuestionModel? get currentQuestionOrNull =>
      (questions.isNotEmpty && currentIndex < questions.length)
          ? questions[currentIndex]
          : null;

  QuizPlayQuestionModel get currentQuestion => questions[currentIndex];

  /// Jumlah soal tersisa yang belum dijawab oleh siswa.
  int get unansweredCount =>
      (questions.length - answeredQuestionCount).clamp(0, questions.length);

  /// Bernilai `true` selama kuis sudah dimulai dan belum selesai (untuk pencegahan keluar).
  bool get isInProgress => isQuizStarted && !isQuizFinished && hasQuestions;

  int get totalPowersRemaining =>
      power5050Remaining +
      powerSecondChanceRemaining +
      powerDoublePointsRemaining +
      powerDoubleKnifeRemaining +
      powerPiratesCompassRemaining;

  /// Bernilai `true` jika soal yang sedang aktif sudah menggunakan 1 power
  /// (baik dari klik di sesi ini maupun dari `question_states` server).
  bool get isPowerUsedOnCurrentQuestion =>
      _questionsWithPowerUsed.contains(currentIndex) ||
      eliminatedOptions.isNotEmpty ||
      isDoublePointsActive ||
      isDoubleKnifeActive ||
      isPiratesCompassUsedOnQuestion ||
      isSecondChanceUsedOnQuestion;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadQuizData({required bool hasCustomQuestions}) async {
    if (hasCustomQuestions) {
      hasLoadedApi = true;
      _safeNotify();
      return;
    }
    if (quizId == null) {
      questions = const [];
      hasLoadedApi = true;
      _safeNotify();
      return;
    }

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

      final fetchedData = results[0] as QuizLevelQuestionsData;
      final fetchedQuestions = fetchedData.questions;
      final powersData = results[1] as ({
        List<QuizPowerItemModel> powers,
        Map<int, Map<String, dynamic>> questionStates,
      })?;

      if (!_disposed) {
        questions = fetchedQuestions;
        remainingDeadlineSeconds = fetchedData.remainingSeconds;
        for (final q in fetchedQuestions) {
          if (q.id != null &&
              q.savedAnswerKey != null &&
              q.savedAnswerKey!.isNotEmpty &&
              q.savedAnswerKey != '-') {
            submittedAnswers[q.id.toString()] = q.savedAnswerKey!;
          }
        }
        if (powersData != null) {
          _syncPowersFromApi(powersData.powers);
          _questionStates = powersData.questionStates;
        }
        if (questions.isNotEmpty) {
          applyQuestionStateForCurrentQuestion();
        }
      }
    } on QuizApiException catch (e) {
      if (!_disposed) {
        questions = const [];
      }
      onShowSnackBar?.call(e.message);
    } catch (_) {
      // Tidak fallback ke data dummy: biarkan kosong agar tampil status "Quiz belum ada"
      if (!_disposed) {
        questions = const [];
      }
    } finally {
      isLoadingApi = false;
      hasLoadedApi = true;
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
    powerDoublePointsRemaining = countFor('two_x_score');
    powerDoubleKnifeRemaining = countFor('double_side_knife');
    powerSecondChanceRemaining = countFor('second_chance');
    powerPiratesCompassRemaining = countFor('pirates_compass');
  }

  void startQuiz() {
    if (questions.isEmpty) return;
    isQuizStarted = true;
    isQuizFinished = false;
    isForfeited = false;
    elapsedSeconds = 0;
    questionRemainingSeconds = questionTimeLimitSeconds;
    _safeNotify();
    _resumeCountdownTimer();
  }

  /// Menjeda timer hitung mundur sementara (mis. saat dialog peringatan keluar terbuka).
  void pauseForDialog() {
    _pauseCountdownTimer();
  }

  /// Melanjutkan kembali timer hitung mundur setelah siswa memilih kembali ke kuis.
  void resumeAfterDialog() {
    if (isInProgress && !isAnswerLocked && !isVerifyingSecondChance) {
      _resumeCountdownTimer();
    }
  }

  void _resumeCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed || !isQuizStarted || isQuizFinished || isAnswerLocked) {
        return;
      }
      elapsedSeconds++;

      if (remainingDeadlineSeconds != null) {
        remainingDeadlineSeconds =
            (remainingDeadlineSeconds! - 1).clamp(0, 9999999);
        if (remainingDeadlineSeconds == 0) {
          _pauseCountdownTimer();
          isQuizFinished = true;
          _safeNotify();
          onShowSnackBar?.call(
            'Waktu pengerjaan kuis telah berakhir! Jawabanmu dikumpulkan otomatis.',
            bgColor: const Color(0xFFB45309),
          );
          onQuizFinished?.call();
          return;
        }
      }

      if (questionRemainingSeconds > 0) {
        questionRemainingSeconds--;
      }

      if (questionRemainingSeconds <= 0) {
        _handleQuestionTimeUp();
        return;
      }

      _safeNotify();
    });
  }

  void _pauseCountdownTimer() {
    _countdownTimer?.cancel();
  }

  /// Dipanggil saat waktu hitung mundur satu soal mencapai 00:00.
  /// Soal tersebut dianggap salah (tidak terjawab) lalu otomatis lanjut ke soal berikutnya.
  void _handleQuestionTimeUp() {
    _pauseCountdownTimer();
    if (!isQuizStarted || isQuizFinished || isAnswerLocked) return;

    final currentQ = currentQuestion;
    if (currentQ.id != null) {
      submittedAnswers.putIfAbsent(currentQ.id.toString(), () => '-');
    }

    selectedOptionIndex = null;
    isAnswerLocked = true;
    isSecondChanceArmed = false;
    answeredQuestionCount++;
    _safeNotify();

    onShowSnackBar?.call(
      'Waktu habis! Soal ini dianggap salah.',
      bgColor: const Color(0xFFB91C1C),
    );
    _scheduleNextQuestion();
  }

  Future<void> selectOption(int optionIndex) async {
    if (!isQuizStarted ||
        isQuizFinished ||
        isAnswerLocked ||
        isVerifyingSecondChance ||
        eliminatedOptions.contains(optionIndex)) {
      return;
    }

    _pauseCountdownTimer();
    final currentQ = currentQuestion;
    final selectedKey = currentQ.keyAt(optionIndex);

    // Jika Second Chance aktif pada soal ini, verifikasi pilihan pertama terlebih dahulu
    if (isSecondChanceArmed) {
      if (quizId != null && currentQ.id != null) {
        isVerifyingSecondChance = true;
        _safeNotify();
        try {
          final verifyResult = await QuizApiService.verifySecondChance(
            quizId: quizId!,
            soalId: currentQ.id!,
            jawaban: selectedKey,
          );
          if (_disposed) return;
          isVerifyingSecondChance = false;
          isSecondChanceArmed = false;
          if (verifyResult.triggered && !verifyResult.isCorrect) {
            eliminatedOptions = {...eliminatedOptions, optionIndex};
            _safeNotify();
            _resumeCountdownTimer();
            onShowSnackBar?.call(
              verifyResult.message.isNotEmpty
                  ? verifyResult.message
                  : 'Pilihan kurang tepat! Perisai Second Chance menahan kesalahanmu—silakan pilih jawaban lain!',
              bgColor: const Color(0xFF0F766E),
            );
            return;
          }
        } on QuizApiException catch (e) {
          if (_disposed) return;
          isVerifyingSecondChance = false;
          isSecondChanceArmed = false;
          onShowSnackBar?.call(e.message);
        } catch (_) {
          if (_disposed) return;
          isVerifyingSecondChance = false;
          isSecondChanceArmed = false;
        }
      } else {
        isSecondChanceArmed = false;
        if (currentQ.correctIndex >= 0 && optionIndex != currentQ.correctIndex) {
          eliminatedOptions = {...eliminatedOptions, optionIndex};
          _safeNotify();
          _resumeCountdownTimer();
          onShowSnackBar?.call(
            'Pilihan ${selectedKey.toUpperCase()} kurang tepat! Perisai Second Chance menahan kesalahanmu—silakan pilih jawaban lain!',
            bgColor: const Color(0xFF0F766E),
          );
          return;
        }
      }
    }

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
    answeredQuestionCount++;
    if (isLocalCorrect) {
      final earned = (isDoublePointsActive || isDoubleKnifeActive)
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
      if (_disposed || isQuizFinished) return;
      if (currentIndex < questions.length - 1) {
        currentIndex++;
        selectedOptionIndex = null;
        isAnswerLocked = false;
        isVerifyingSecondChance = false;
        eliminatedOptions = {};
        isDoublePointsActive = false;
        isDoubleKnifeActive = false;
        isPiratesCompassUsedOnQuestion = false;
        isSecondChanceUsedOnQuestion = false;
        isSecondChanceArmed = false;
        currentHintText = null;
        questionRemainingSeconds = questionTimeLimitSeconds;
        _safeNotify();
        applyQuestionStateForCurrentQuestion();
        _resumeCountdownTimer();
      } else {
        _pauseCountdownTimer();
        isQuizFinished = true;
        _safeNotify();
        onQuizFinished?.call();
      }
    });
  }

  /// Mengakhiri kuis secara paksa ketika siswa memilih keluar sebelum selesai.
  /// Seluruh soal yang belum terjawab ditandai salah (`'-'`), skor langsung dihitung
  /// dari jumlah soal yang sudah dijawab benar, dan dikumpulkan ke server.
  Future<void> forfeitAndSubmitQuiz() async {
    _pauseCountdownTimer();
    _autoNextTimer?.cancel();
    isAnswerLocked = true;
    isForfeited = true;
    isQuizFinished = true;

    for (final q in questions) {
      if (q.id != null) {
        submittedAnswers.putIfAbsent(q.id.toString(), () => '-');
      }
    }

    _safeNotify();
    await submitFinalAnswers(forceSubmitEvenIfEmpty: true);
  }

  Future<void> submitFinalAnswers({bool forceSubmitEvenIfEmpty = false}) async {
    _pauseCountdownTimer();
    _autoNextTimer?.cancel();
    isQuizFinished = true;
    submittedDurationSeconds = elapsedSeconds;

    // Pastikan soal yang belum terjawab ditandai '-' agar server menganggapnya salah
    for (final q in questions) {
      if (q.id != null) {
        submittedAnswers.putIfAbsent(q.id.toString(), () => '-');
      }
    }

    if (quizId == null ||
        (!forceSubmitEvenIfEmpty && submittedAnswers.isEmpty)) {
      _safeNotify();
      return;
    }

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
    final multiplierType =
        (effect['multiplier_type'] ?? '').toString().trim().toLowerCase();
    final hasTwoX = rawEffect['two_x_score'] == true ||
        multiplierType == 'two_x_score' ||
        (effect['score_multiplier'] == 2 && multiplierType != 'double_side_knife');
    final hasDoubleKnife = rawEffect['double_side_knife'] == true ||
        multiplierType == 'double_side_knife';
    final hasSecondChanceArmed = effect['second_chance_armed'] == true ||
        rawEffect['second_chance_armed'] == true;
    final secondChanceBlocked =
        (effect['second_chance_blocked'] ?? rawEffect['second_chance_blocked'] ?? '')
            .toString()
            .trim()
            .toLowerCase();

    if (newIndices.isNotEmpty) {
      eliminatedOptions = {...eliminatedOptions, ...newIndices};
      _questionsWithPowerUsed.add(currentIndex);
    }
    if (hasDoubleKnife) {
      isDoubleKnifeActive = true;
      _questionsWithPowerUsed.add(currentIndex);
    } else if (hasTwoX) {
      isDoublePointsActive = true;
      _questionsWithPowerUsed.add(currentIndex);
    }
    if (hasSecondChanceArmed) {
      isSecondChanceArmed = true;
      isSecondChanceUsedOnQuestion = true;
      _questionsWithPowerUsed.add(currentIndex);
    }
    if (secondChanceBlocked.isNotEmpty) {
      final blockedIdx = currentQ.indexForKey(secondChanceBlocked);
      if (blockedIdx >= 0) {
        eliminatedOptions = {...eliminatedOptions, blockedIdx};
        eliminatedKeys.add(secondChanceBlocked);
      }
      isSecondChanceArmed = false;
      isSecondChanceUsedOnQuestion = true;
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

  Future<void> usePowerSecondChance() async {
    if (powerSecondChanceRemaining <= 0 || !_guardSinglePowerPerQuestion()) {
      return;
    }

    final currentQ = currentQuestion;
    if (quizId != null && currentQ.id != null) {
      try {
        final effect = await QuizApiService.usePower(
          quizId: quizId!,
          soalId: currentQ.id!,
          powerKode: 'second_chance',
        );
        powerSecondChanceRemaining--;
        isSecondChanceUsedOnQuestion = true;
        isSecondChanceArmed = true;
        _questionsWithPowerUsed.add(currentIndex);
        applyEffectPayload(effect);
        onShowSnackBar?.call(
          'Perisai Second Chance aktif! Jika pilihan pertamamu salah, kamu dapat kesempatan memilih ulang.',
          bgColor: const Color(0xFF0F766E),
        );
        return;
      } on QuizApiException catch (e) {
        onShowSnackBar?.call(e.message);
        return;
      } catch (_) {}
    }

    powerSecondChanceRemaining--;
    isSecondChanceUsedOnQuestion = true;
    isSecondChanceArmed = true;
    _questionsWithPowerUsed.add(currentIndex);
    _safeNotify();
    onShowSnackBar?.call(
      'Perisai Second Chance aktif! Jika pilihan pertamamu salah, kamu dapat kesempatan memilih ulang.',
      bgColor: const Color(0xFF0F766E),
    );
  }

  Future<void> usePowerDoublePoints() async {
    if (powerDoublePointsRemaining <= 0 || !_guardSinglePowerPerQuestion()) {
      return;
    }

    final currentQ = currentQuestion;
    if (quizId != null && currentQ.id != null) {
      try {
        final effect = await QuizApiService.usePower(
          quizId: quizId!,
          soalId: currentQ.id!,
          powerKode: 'two_x_score',
        );
        powerDoublePointsRemaining--;
        isDoublePointsActive = true;
        _questionsWithPowerUsed.add(currentIndex);
        applyEffectPayload(effect);
        return;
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

  Future<void> usePowerDoubleKnife() async {
    if (powerDoubleKnifeRemaining <= 0 || !_guardSinglePowerPerQuestion()) {
      return;
    }

    final currentQ = currentQuestion;
    if (quizId != null && currentQ.id != null) {
      try {
        final effect = await QuizApiService.usePower(
          quizId: quizId!,
          soalId: currentQ.id!,
          powerKode: 'double_side_knife',
        );
        powerDoubleKnifeRemaining--;
        isDoubleKnifeActive = true;
        _questionsWithPowerUsed.add(currentIndex);
        applyEffectPayload(effect);
        return;
      } on QuizApiException catch (e) {
        onShowSnackBar?.call(e.message);
        return;
      } catch (_) {}
    }

    powerDoubleKnifeRemaining--;
    isDoubleKnifeActive = true;
    _questionsWithPowerUsed.add(currentIndex);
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
