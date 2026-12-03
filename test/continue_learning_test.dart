import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:learnpoint_mobile/features/siswa/dashboard/widgets/hero_banner_widget.dart';
import 'package:learnpoint_mobile/features/siswa/materi/data/materi_preferences_service.dart';
import 'package:learnpoint_mobile/features/siswa/profile/models/student_profile_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MateriPreferencesService.lastReadNotifier.value = null;
    MateriPreferencesService.lastReadCompletedNotifier.value = false;
    MateriPreferencesService.lastActivityNotifier.value = null;
  });

  group('LastLearningActivity (Materi & Tugas)', () {
    test('Aktivitas terakhir mengikuti materi atau tugas yang paling terakhir dikunjungi', () async {
      await MateriPreferencesService.saveLastSubBab(
        id: 10,
        subject: 'Matematika',
        title: 'Persamaan Linear',
        subBabIndex: 0,
      );

      var activity = await MateriPreferencesService.getLastActivity();
      expect(activity, isNotNull);
      expect(activity!.type, LearningActivityType.materi);
      expect(activity.subject, 'Matematika');
      expect(activity.title, 'Persamaan Linear');

      await MateriPreferencesService.saveLastTugas(
        id: 25,
        subject: 'Bahasa Indonesia',
        title: 'Tugas Ringkasan Cerpen',
        taskType: 'upload',
        isSubmitted: false,
      );

      activity = await MateriPreferencesService.getLastActivity();
      expect(activity, isNotNull);
      expect(activity!.type, LearningActivityType.tugas);
      expect(activity.id, 25);
      expect(activity.subject, 'Bahasa Indonesia');
      expect(activity.title, 'Tugas Ringkasan Cerpen');
      expect(activity.taskType, 'upload');

      await MateriPreferencesService.saveLastSubBab(
        id: 12,
        subject: 'IPA',
        title: 'Ekosistem',
        subBabIndex: 0,
      );

      activity = await MateriPreferencesService.getLastActivity();
      expect(activity, isNotNull);
      expect(activity!.type, LearningActivityType.materi);
      expect(activity.id, 12);
      expect(activity.subject, 'IPA');
    });

    test('Fallback ke data materi_last_read_json lama bila aktivitas terpadu belum tersimpan', () async {
      SharedPreferences.setMockInitialValues({
        'materi_last_read_json': jsonEncode({
          'id': 7,
          'title': 'Aljabar Dasar',
          'subject': 'Matematika',
          'sub_bab_index': 0,
          'updated_at': DateTime.now().toIso8601String(),
        }),
      });

      final activity = await MateriPreferencesService.getLastActivity();
      expect(activity, isNotNull);
      expect(activity!.type, LearningActivityType.materi);
      expect(activity.id, 7);
      expect(activity.title, 'Aljabar Dasar');
    });
  });

  group('HeroBannerWidget Continue Card & Button', () {
    testWidgets('Menampilkan tipe aktivitas terakhir dan tombol Lanjut dapat diklik', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: HeroBannerWidget(
                profile: const StudentProfileModel.empty(),
                continueSubject: 'Matematika',
                continueTitle: 'Tugas Aljabar',
                continueTypeLabel: 'TUGAS',
                continueProgress: 0.5,
                onContinueTap: () {
                  tapped = true;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('LANJUTKAN BELAJAR'), findsOneWidget);
      expect(find.text('TUGAS'), findsOneWidget);
      expect(find.text('Matematika · Tugas Aljabar'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Lanjut'));
      await tester.pump();
      expect(tapped, isTrue);
    });
  });
}
