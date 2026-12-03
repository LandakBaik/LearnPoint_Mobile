import 'package:flutter_test/flutter_test.dart';
import 'package:learnpoint_mobile/features/siswa/statistik/models/student_statistics_model.dart';

void main() {
  group('StudentStatisticsResponse', () {
    test('parses list_nilai_mapel from /api/siswa/statistik payload', () {
      final response = StudentStatisticsResponse.fromJson({
        'academic_period': {
          'id': 1,
          'tahun_ajaran': '2026/2027',
          'semester': 'Ganjil',
        },
        'available_periods': [
          {
            'id': 1,
            'tahun_ajaran': '2026/2027',
            'semester': 'Ganjil',
          },
        ],
        'evaluasi': {
          'has_real_data': true,
          'rata_rata_semua': 85.5,
          'kategori_nilai': 'Sangat Baik',
          'rata_rata_tugas': 88,
          'rata_rata_quiz': 84,
          'rata_rata_ujian': 84.5,
          'tugas_dinilai': 3,
          'tugas_total': 3,
          'kuis_dinilai': 2,
          'kuis_total': 2,
          'ujian_dinilai': 1,
          'ujian_total': 1,
          'list_nilai_mapel': [
            {
              'id': 1,
              'mapel_id': 1,
              'nama': 'Matematika',
              'kkm': 75,
              'nilai': 88.5,
              'tuntas': true,
            },
            {
              'id': 2,
              'mapel_id': 2,
              'nama': 'IPA',
              'kkm': 75,
              'nilai': null,
              'tuntas': null,
            },
          ],
          'perkembangan_nilai': {'monthly_summary': []},
        },
      });

      expect(response.statistics.subjects, hasLength(2));
      expect(response.statistics.subjects[0].name, 'Matematika');
      expect(response.statistics.subjects[0].kkm, 75);
      expect(response.statistics.subjects[0].score, 88.5);
      expect(response.statistics.subjects[0].isCompleted, isTrue);

      expect(response.statistics.subjects[1].name, 'IPA');
      expect(response.statistics.subjects[1].score, isNull);
      expect(response.statistics.subjects[1].isCompleted, isNull);
    });
  });
}
