import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';

import 'package:learnpoint_mobile/features/siswa/gamification/models/item_model.dart';
import 'package:learnpoint_mobile/features/siswa/materi/models/materi_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/models/leaderboard_entry_model.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_leaderboard/quiz_lobby_leaderboard_stars_widget.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_subject_item_card_widget.dart';

List<LeaderboardEntryModel> _sampleTopThree() {
  const defaultBanner = BannerItemModel(kode: 'default', nama: 'Bawaan');
  return const [
    LeaderboardEntryModel(
      rank: 1,
      siswaId: 1,
      nama: 'Alya Pratama',
      initials: 'AP',
      kelas: 'IX-A',
      totalSkor: 2500,
      skorFormatted: '2.500',
      totalKuis: 12,
      totalDurasi: 320,
      isMe: false,
      activeBanner: defaultBanner,
      avatarColor: Color(0xFF6366F1),
    ),
    LeaderboardEntryModel(
      rank: 2,
      siswaId: 2,
      nama: 'Bima Sakti',
      initials: 'BS',
      kelas: 'IX-B',
      totalSkor: 2200,
      skorFormatted: '2.200',
      totalKuis: 11,
      totalDurasi: 300,
      isMe: false,
      activeBanner: defaultBanner,
      avatarColor: Color(0xFF0EA5E9),
    ),
    LeaderboardEntryModel(
      rank: 3,
      siswaId: 3,
      nama: 'Citra Kirana',
      initials: 'CK',
      kelas: 'IX-A',
      totalSkor: 1900,
      skorFormatted: '1.900',
      totalKuis: 10,
      totalDurasi: 290,
      isMe: false,
      activeBanner: defaultBanner,
      avatarColor: Color(0xFF10B981),
    ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Leaderboard Rank 1-3 Lottie JSON validation', () {
    for (final rank in [1, 2, 3]) {
      test('leaderboard_rank_$rank.json parses cleanly', () async {
        final bytes =
            await File('assets/lottie/leaderboard_rank_$rank.json').readAsBytes();
        final composition = await LottieComposition.fromBytes(bytes);

        expect(composition.bounds.width, 500);
        expect(composition.bounds.height, 580);
        expect(composition.duration.inMilliseconds, greaterThan(0));
      });
    }
  });

  group('generateLobbyStarPositions', () {
    test('always orders y1 < y2 < y3 and avoids dead center across 100 runs', () {
      final rng = math.Random(42);
      bool sawTopCenterRank1 = false;
      bool sawTopRightRank1 = false;

      for (int i = 0; i < 100; i++) {
        final positions = generateLobbyStarPositions(rng);
        expect(positions.length, 3);

        final p1 = positions[0];
        final p2 = positions[1];
        final p3 = positions[2];

        // Ketinggian urut ketat: Rank 1 paling atas -> Rank 2 -> Rank 3
        expect(p1.yFrac, lessThan(p2.yFrac));
        expect(p2.yFrac, lessThan(p3.yFrac));

        if (p1.xFrac >= 0.45 && p1.xFrac <= 0.57) sawTopCenterRank1 = true;
        if (p1.xFrac >= 0.70) sawTopRightRank1 = true;

        // Tidak ada yang tepat di tengah-tengah
        for (final p in positions) {
          final isDeadCenter =
              p.xFrac > 0.34 && p.xFrac < 0.66 && p.yFrac > 0.16;
          expect(isDeadCenter, isFalse);
        }
      }

      expect(sawTopCenterRank1, isTrue);
      expect(sawTopRightRank1, isTrue);
    });
  });

  group('QuizLobbyLeaderboardStarsWidget & QuizSubjectItemCardWidget', () {
    testWidgets('renders Top 3 stars and fires tap callback', (tester) async {
      LeaderboardEntryModel? tapped;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 390,
              height: 336,
              child: QuizLobbyLeaderboardStarsWidget(
                topThree: _sampleTopThree(),
                random: math.Random(7),
                onEntryTap: (entry) => tapped = entry,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1300));

      expect(tester.takeException(), isNull);
      expect(find.text('Alya'), findsOneWidget);
      expect(find.text('Bima'), findsOneWidget);
      expect(find.text('Citra'), findsOneWidget);

      await tester.tap(find.text('Alya'));
      await tester.pump();
      expect(tapped?.rank, 1);
    });

    testWidgets('subject card shows only teacher name as subtitle',
        (tester) async {
      final subject = MateriModel(
        id: 1,
        materi: 'Fisika',
        guru: const ['Pak Budi Santoso'],
        color: const Color(0xFFEAFBF3),
        iconColor: const Color(0xFF218B5B),
        icon: Icons.bolt_outlined,
        description: '5 Materi • Pak Budi Santoso',
        assetIndex: 1,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuizSubjectItemCardWidget(
              subject: subject,
              isCircleOnLeft: true,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Fisika'), findsOneWidget);
      expect(find.text('Pak Budi Santoso'), findsOneWidget);
      expect(find.text('5 Materi • Pak Budi Santoso'), findsNothing);
    });
  });
}
