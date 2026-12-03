import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:learnpoint_mobile/features/siswa/quiz/controllers/quiz_play_session_controller.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/models/quiz_question_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_level_screen.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_play_screen.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_per_mapel/quiz_theme_list_section_widget.dart';

List<QuizPlayQuestionModel> _twoSampleQuestions() {
  return const [
    QuizPlayQuestionModel(
      id: 11,
      question: 'Berapa 2 + 2?',
      options: ['3', '4', '5', '6'],
      correctIndex: 1,
      rewardGems: 10,
    ),
    QuizPlayQuestionModel(
      id: 12,
      question: 'Berapa 3 x 3?',
      options: ['6', '8', '9', '12'],
      correctIndex: 2,
      rewardGems: 10,
    ),
  ];
}

void main() {
  group('QuizPlaySessionController countdown & forfeit rules', () {
    test('maps difficulty to countdown seconds: Mudah=45, Sedang=30, Sulit=15',
        () {
      expect(
        QuizPlaySessionController.countdownSecondsForDifficulty('Mudah'),
        45,
      );
      expect(
        QuizPlaySessionController.countdownSecondsForDifficulty('Sedang'),
        30,
      );
      expect(
        QuizPlaySessionController.countdownSecondsForDifficulty('Sulit'),
        15,
      );
      expect(
        QuizPlaySessionController.countdownSecondsForDifficulty(null),
        45,
      );
    });

    test('forfeit marks unanswered questions as wrong and keeps correctCount',
        () async {
      final controller = QuizPlaySessionController(
        quizId: null,
        arc: 'Sedang',
        levelNumber: 1,
        arcLevelNum: 1,
        step: 1,
        customQuestions: _twoSampleQuestions(),
      );

      expect(controller.questionTimeLimitSeconds, 30);
      expect(controller.questionRemainingSeconds, 30);

      controller.startQuiz();
      await controller.selectOption(1); // Soal 1 benar
      expect(controller.correctCount, 1);
      expect(controller.unansweredCount, 1);

      await controller.forfeitAndSubmitQuiz();
      expect(controller.isQuizFinished, isTrue);
      expect(controller.isForfeited, isTrue);
      expect(controller.correctCount, 1);
      expect(controller.submittedAnswers['11'], 'b');
      expect(controller.submittedAnswers['12'], '-');

      controller.dispose();
    });
  });

  group('QuizPlayScreen leave warning, single play & empty states', () {
    testWidgets(
        'shows leave warning while playing, ends quiz on confirm, and has no Ulangi button',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPlayScreen(
            arc: 'Sulit',
            levelNumber: 1,
            customQuestions: _twoSampleQuestions(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Dialog Siap Memulai menampilkan batas waktu 15 Detik untuk Sulit
      expect(find.text('15 Detik'), findsOneWidget);
      await tester.tap(find.text('Mulai!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Timer hitung mundur mulai dari 00:15
      expect(find.text('00:15'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('00:13'), findsOneWidget);

      // Tekan tombol kembali -> muncul peringatan keluar
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tinggalkan Kuis?'), findsOneWidget);

      // Pilih Kembali -> lanjut main
      await tester.tap(find.text('Kembali'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Tinggalkan Kuis?'), findsNothing);

      // Tekan tombol kembali lagi -> pilih Keluar & Akhiri
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Keluar & Akhiri'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Permainan berakhir dengan skor 0 dari 2 benar & tidak ada tombol Ulangi
      expect(find.text('Kuis Diakhiri'), findsOneWidget);
      expect(find.textContaining('0 dari 2 soal'), findsOneWidget);
      expect(find.text('Ulangi'), findsNothing);
      expect(find.text('Selesai'), findsOneWidget);
    });

    testWidgets('empty quiz states show "Quiz belum ada" without dummy data',
        (tester) async {
      // 1. QuizPlayScreen tanpa quizId & customQuestions -> Quiz belum ada
      await tester.pumpWidget(
        const MaterialApp(home: QuizPlayScreen(quizId: null)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Quiz belum ada'), findsOneWidget);

      // 2. QuizLevel tanpa themeItem -> Quiz belum ada
      await tester.pumpWidget(
        const MaterialApp(home: QuizLevel(themeItem: null)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Quiz belum ada'), findsOneWidget);

      // 3. QuizThemeListSectionWidget dengan list kosong -> Quiz belum ada
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: QuizThemeListSectionWidget(
              subjectTitle: 'Matematika',
              themes: [],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Quiz belum ada'), findsOneWidget);
    });
  });
}
