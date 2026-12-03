import 'package:flutter_test/flutter_test.dart';
import 'package:learnpoint_mobile/core/utils/notification_navigator.dart';
import 'package:learnpoint_mobile/core/utils/notification_target_pages.dart';
import 'package:learnpoint_mobile/features/siswa/mapel/screens/mapel_screen.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/screens/tugas_screen.dart';
import 'package:learnpoint_mobile/features/siswa/ujian/screens/detail_ujian_screen.dart';

void main() {
  group('NotificationNavigator', () {
    test('resolves NotificationTugasTargetPage for tugas_baru payload with ID', () {
      final widget = NotificationNavigator.resolveDestination(
        type: 'tugas_baru',
        url: '/siswa/tugas/15',
        data: const {'id_referensi': '15', 'resource_type': 'tugas'},
      );
      expect(widget, isA<NotificationTugasTargetPage>());
      expect((widget as NotificationTugasTargetPage).tugasId, 15);
    });

    test('falls back to TugasPage when tugas payload has no ID', () {
      final widget = NotificationNavigator.resolveDestination(
        type: 'tugas_baru',
        url: '/siswa/tugas',
        data: const {'resource_type': 'tugas'},
      );
      expect(widget, isA<TugasPage>());
    });

    test('resolves NotificationMateriTargetPage for materi_baru payload with mapel_id and id_grub_materi', () {
      final widget = NotificationNavigator.resolveDestination(
        type: 'materi_baru',
        url: '/siswa/mapel/3',
        data: const {
          'resource_type': 'materi',
          'mapel_id': 3,
          'id_grub_materi': '27',
        },
      );
      expect(widget, isA<NotificationMateriTargetPage>());
      final target = widget as NotificationMateriTargetPage;
      expect(target.mapelId, 3);
      expect(target.materiId, 27);
    });

    test('falls back to MapelScreen when materi payload has no ID', () {
      final widget = NotificationNavigator.resolveDestination(
        type: 'materi_baru',
        url: '/siswa/mapel',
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
