import 'package:flutter_test/flutter_test.dart';
import 'package:learnpoint_mobile/core/utils/notification_navigator.dart';
import 'package:learnpoint_mobile/features/siswa/mapel/screens/mapel_screen.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/screens/tugas_screen.dart';
import 'package:learnpoint_mobile/features/siswa/ujian/screens/detail_ujian_screen.dart';

void main() {
  group('NotificationNavigator', () {
    test('resolves TugasPage for tugas_baru payload', () {
      final widget = NotificationNavigator.resolveDestination(
        type: 'tugas_baru',
        url: '/siswa/tugas/15',
        data: const {'id_referensi': '15', 'resource_type': 'tugas'},
      );
      expect(widget, isA<TugasPage>());
    });

    test('resolves MapelScreen for materi_baru payload', () {
      final widget = NotificationNavigator.resolveDestination(
        type: 'materi_baru',
        url: '/siswa/mapel/3',
        data: const {'resource_type': 'materi'},
      );
      expect(widget, isA<MapelScreen>());
    });

    test('resolves Quiz for kuis_baru payload', () {
      final widget = NotificationNavigator.resolveDestination(
        type: 'kuis_baru',
        url: '/siswa/kuis/8',
        data: const {'quiz_id': '8'},
      );
      expect(widget, isA<Quiz>());
    });

    test('resolves DetailUjianPage with parsed ujianId from string payload', () {
      final widget = NotificationNavigator.resolveDestination(
        type: 'ujian_baru',
        url: '/siswa/ujian/42',
        data: const {'id_referensi': '42', 'resource_type': 'ujian'},
      );
      expect(widget, isA<DetailUjianPage>());
      expect((widget as DetailUjianPage).ujianId, 42);
    });
  });
}
