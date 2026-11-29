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
      if (mounted) {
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

  Future<void> _showPowerUpSheet() async {
    if (!_session.isQuizStarted || _session.isAnswerLocked) return;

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
    await _session.submitFinalAnswers();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => QuizResultDialogWidget(
        levelNumber: widget.levelNumber,
        correctCount: _session.correctCount,
        totalQuestions: _session.questions.length,
        gemsScore: _session.gemsScore,
        durationSeconds:
            _session.submittedDurationSeconds ?? _session.elapsedSeconds,
        earnedStars: _session.submittedStars,
        finalNilai: _session.submittedNilai,
        onRetry: () {
          Navigator.of(ctx).pop();
          if (widget.quizId != null) {
            Navigator.of(context).pop();
            return;
          }
          _session.resetForLocalRetry();
        },
        onFinish: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        final currentQuestion = _session.currentQuestion;

        return Scaffold(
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
                if (_session.isLoadingApi)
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
                else
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: Column(
                        children: [
                          QuizPlayTopHeaderWidget(
                            currentQuestionNumber: _session.currentIndex + 1,
                            totalQuestions: _session.questions.length,
                            elapsedSeconds: _session.elapsedSeconds,
                            gemsScore: _session.gemsScore,
                            onBackTap: () => Navigator.of(context).pop(),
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
                                isEliminated:
                                    _session.eliminatedOptions.contains(index),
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
        );
      },
    );
  }
}
