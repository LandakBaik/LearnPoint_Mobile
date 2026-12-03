import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'package:learnpoint_mobile/core/utils/dot_lottie_decoder.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/controllers/quiz_play_session_controller.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_question_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_option_card_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_play_action_bar_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_play_colors.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_play_top_header_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_power_up_bottom_sheet_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_progress_indicators_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_question_card_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_ready_dialog_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_result_dialog_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_space_background_painter.dart';

class QuizPlayScreen extends StatefulWidget {
  final int? quizId;
  final String themeTitle;
  final int levelNumber;
  final String? arc;
  final int? arcLevelNum;
  final int? step;
  final Color themeColor;
  final List<QuizPlayQuestionModel>? customQuestions;

  const QuizPlayScreen({
    super.key,
    this.quizId,
    this.themeTitle = 'Geometri',
    this.levelNumber = 1,
    this.arc,
    this.arcLevelNum,
    this.step,
    this.themeColor = const Color(0xFF4338CA),
    this.customQuestions,
  });

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen>
    with SingleTickerProviderStateMixin {
  late final QuizPlaySessionController _session;
  late final AnimationController _floatController;
  bool _isHandlingExit = false;
  bool _isShowingResult = false;

  @override
  void initState() {
    super.initState();
    _session = QuizPlaySessionController(
      quizId: widget.quizId,
      arc: widget.arc,
      levelNumber: widget.levelNumber,
      arcLevelNum: widget.arcLevelNum,
      step: widget.step,
      customQuestions: widget.customQuestions,
      onQuizFinished: _finishAndShowResultModal,
      onShowSnackBar: (msg, {bgColor}) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: bgColor,
            duration: const Duration(seconds: 3),
          ),
        );
      },
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _session.loadQuizData(
        hasCustomQuestions: widget.customQuestions != null,
      );
      if (mounted && _session.hasQuestions) {
        await _showAreYouReadyModal();
      }
    });
  }

  @override
  void dispose() {
    _session.dispose();
    _floatController.dispose();
    super.dispose();
  }

  Future<void> _showAreYouReadyModal() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => QuizReadyDialogWidget(
        themeTitle: widget.themeTitle,
        levelNumber: widget.levelNumber,
        totalQuestions: _session.questions.length,
        secondsPerQuestion: _session.questionTimeLimitSeconds,
        onCancel: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).pop();
        },
        onStart: () {
          Navigator.of(ctx).pop();
          _session.startQuiz();
        },
      ),
    );
  }

  /// Menangani upaya meninggalkan halaman saat kuis belum selesai.
  /// Menampilkan peringatan untuk kembali; jika siswa tetap keluar, permainan
  /// langsung diakhiri dan seluruh sisa soal yang belum terjawab dianggap salah.
  Future<void> _handleAttemptLeaveQuiz() async {
    if (_isHandlingExit || _isShowingResult) return;

    if (!_session.isInProgress) {
      if (mounted) {
        Navigator.of(context).pop();
      }
      return;
    }

    _isHandlingExit = true;
    _session.pauseForDialog();

    final int remainingUnanswered = _session.unansweredCount;
    final bool? shouldLeaveAndEnd = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 26),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: QuizPlayColors.parchmentBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: QuizPlayColors.inkOutline, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF0A0E17),
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFDC2626),
                    border: Border.all(
                      color: QuizPlayColors.inkOutline,
                      width: 2.2,
                    ),
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: QuizPlayColors.parchmentBg,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tinggalkan Kuis?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: QuizPlayColors.darkText,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  remainingUnanswered > 0
                      ? 'Kuis belum selesai! Masih ada $remainingUnanswered soal yang belum terjawab.\n\nKembalilah ke kuis. Jika kamu tetap keluar, permainan langsung berakhir dan semua sisa soal yang belum terjawab akan dianggap salah.'
                      : 'Kuis belum selesai! Jika kamu tetap keluar sekarang, permainan langsung berakhir dan skor dihitung dari jawaban yang sudah masuk.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: QuizPlayColors.darkText.withValues(alpha: 0.82),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          side: const BorderSide(
                            color: Color(0xFFDC2626),
                            width: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Keluar & Akhiri',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: QuizPlayColors.terracotta,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          elevation: 0,
                          side: const BorderSide(
                            color: QuizPlayColors.inkOutline,
                            width: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Kembali',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!mounted) return;

    if (shouldLeaveAndEnd == true) {
      await _session.forfeitAndSubmitQuiz();
      _isHandlingExit = false;
      if (!mounted) return;
      await _showResultDialogOnly();
    } else {
      _isHandlingExit = false;
      _session.resumeAfterDialog();
    }
  }

  Future<void> _showPowerUpSheet() async {
    if (!_session.isInProgress || _session.isAnswerLocked) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => QuizPowerUpBottomSheetWidget(
        power5050Remaining: _session.power5050Remaining,
        powerSecondChanceRemaining: _session.powerSecondChanceRemaining,
        powerDoublePointsRemaining: _session.powerDoublePointsRemaining,
        powerDoubleKnifeRemaining: _session.powerDoubleKnifeRemaining,
        powerPiratesCompassRemaining: _session.powerPiratesCompassRemaining,
        isPowerUsedOnQuestion: _session.isPowerUsedOnCurrentQuestion,
        is5050UsedOnQuestion: _session.eliminatedOptions.isNotEmpty,
        isSecondChanceUsedOnQuestion: _session.isSecondChanceUsedOnQuestion,
        isDoublePointsActive: _session.isDoublePointsActive,
        isDoubleKnifeActive: _session.isDoubleKnifeActive,
        isPiratesCompassUsedOnQuestion: _session.isPiratesCompassUsedOnQuestion,
        onUse5050: () {
          Navigator.of(ctx).pop();
          _session.usePower5050();
        },
        onUseSecondChance: () {
          Navigator.of(ctx).pop();
          _session.usePowerSecondChance();
        },
        onUseDoublePoints: () {
          Navigator.of(ctx).pop();
          _session.usePowerDoublePoints();
        },
        onUseDoubleKnife: () {
          Navigator.of(ctx).pop();
          _session.usePowerDoubleKnife();
        },
        onUsePiratesCompass: () {
          Navigator.of(ctx).pop();
          _session.usePowerPiratesCompass();
        },
      ),
    );
  }

  Future<void> _finishAndShowResultModal() async {
    if (_isShowingResult) return;
    await _session.submitFinalAnswers();
    if (!mounted) return;
    await _showResultDialogOnly();
  }

  Future<void> _showResultDialogOnly() async {
    if (_isShowingResult || !mounted) return;
    _isShowingResult = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: QuizResultDialogWidget(
          levelNumber: widget.levelNumber,
          correctCount: _session.correctCount,
          totalQuestions: _session.questions.length,
          gemsScore: _session.gemsScore,
          durationSeconds:
              _session.submittedDurationSeconds ?? _session.elapsedSeconds,
          earnedStars: _session.submittedStars,
          finalNilai: _session.submittedNilai,
          isForfeited: _session.isForfeited,
          onFinish: () {
            Navigator.of(ctx).pop();
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  Widget _buildEmptyQuizView() {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: QuizPlayColors.parchmentBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: QuizPlayColors.inkOutline, width: 2.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.quiz_outlined,
                  size: 56,
                  color: QuizPlayColors.terracotta,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Quiz belum ada',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: QuizPlayColors.darkText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Soal untuk level ini belum tersedia. Silakan kembali ke halaman sebelumnya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: QuizPlayColors.darkText.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: QuizPlayColors.terracotta,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      elevation: 0,
                      side: const BorderSide(
                        color: QuizPlayColors.inkOutline,
                        width: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Kembali',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        final currentQuestion = _session.currentQuestionOrNull;

        return PopScope(
          canPop: !_session.isInProgress,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _session.isInProgress) {
              _handleAttemptLeaveQuiz();
            }
          },
          child: Scaffold(
            backgroundColor: QuizPlayColors.bgBottom,
            body: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [QuizPlayColors.bgTop, QuizPlayColors.bgBottom],
                ),
              ),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: CustomPaint(painter: QuizSpaceBackgroundPainter()),
                  ),
                  if (_session.isLoadingApi || !_session.hasLoadedApi)
                    Center(
                      child: SizedBox(
                        width: 130,
                        height: 130,
                        child: Lottie.asset(
                          'assets/lottie/loading_bintang.lottie',
                          decoder: decodeDotLottie,
                          repeat: true,
                          fit: BoxFit.contain,
                        ),
                      ),
                    )
                  else if (currentQuestion == null)
                    _buildEmptyQuizView()
                  else
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                        child: Column(
                          children: [
                            QuizPlayTopHeaderWidget(
                              currentQuestionNumber: _session.currentIndex + 1,
                              totalQuestions: _session.questions.length,
                              remainingSeconds:
                                  _session.questionRemainingSeconds,
                              gemsScore: _session.gemsScore,
                              onBackTap: _handleAttemptLeaveQuiz,
                            ),
                            const SizedBox(height: 14),
                            QuizProgressIndicatorsWidget(
                              totalQuestions: _session.questions.length,
                              currentIndex: _session.currentIndex,
                            ),
                            Expanded(
                              child: QuizPlayActionBarWidget(
                                floatAnimation: _floatController,
                                isDoublePointsActive:
                                    _session.isDoublePointsActive,
                                isDoubleKnifeActive:
                                    _session.isDoubleKnifeActive,
                                isSecondChanceArmed:
                                    _session.isSecondChanceArmed,
                                totalPowersRemaining:
                                    _session.totalPowersRemaining,
                                isQuizStarted: _session.isQuizStarted,
                                isAnswerLocked: _session.isAnswerLocked,
                                onPowerTap: _showPowerUpSheet,
                              ),
                            ),
                            const SizedBox(height: 4),
                            QuizQuestionCardWidget(
                              questionIndex: _session.currentIndex,
                              questionText: currentQuestion.question,
                              imageUrl: currentQuestion.imageUrl,
                            ),
                            if (_session.currentHintText != null &&
                                _session.currentHintText!.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              QuizPiratesCompassHintCardWidget(
                                hintText: _session.currentHintText!,
                              ),
                            ],
                            const SizedBox(height: 16),
                            ...List.generate(
                              currentQuestion.options.length,
                              (index) => Padding(
                                padding: const EdgeInsets.only(bottom: 11),
                                child: QuizOptionCardWidget(
                                  index: index,
                                  text: currentQuestion.options[index],
                                  correctIndex: currentQuestion.correctIndex,
                                  selectedOptionIndex:
                                      _session.selectedOptionIndex,
                                  isAnswerLocked: _session.isAnswerLocked,
                                  isEliminated: _session.eliminatedOptions
                                      .contains(index),
                                  onTap: () => _session.selectOption(index),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
