import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:learnpoint_mobile/core/config/api_config.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/models/schedule_model.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/services/jadwal_service.dart';

void main() {
  tearDown(() {
    ApiConfig.customBaseUrl = null;
  });

  group('StudentScheduleModel', () {
    test('rewrites localhost jadwal_url to active ApiConfig host', () {
      ApiConfig.customBaseUrl = 'http://192.168.100.46:8000/api';

      final model = StudentScheduleModel.fromJson({
        'kelas': {
          'id': 3,
          'nama_kelas': 'VIII-B',
          'tingkatan': '8',
          'wali_kelas': 'Ibu Sari',
        },
        'akademik': {
          'tahun_ajaran': '2026/2027',
          'semester': 'Genap',
        },
        'jadwal_url': 'http://127.0.0.1:8000/storage/jadwal/kelas-8b.png',
        'jadwal_file': 'jadwal/kelas-8b.png',
        'mata_pelajaran': [
          {
            'pengampu_kelas_id': 11,
            'mapel_id': 2,
            'mapel': 'Matematika',
            'guru': 'Pak Budi',
          },
        ],
      });

      expect(model.namaKelas, 'VIII-B');
      expect(model.academicPeriodLabel, 'Sem. Genap 2026/2027');
      expect(
        model.resolvedJadwalUrl,
        'http://192.168.100.46:8000/storage/jadwal/kelas-8b.png',
      );
      expect(model.hasScheduleImage, isTrue);
      expect(model.mataPelajaran.length, 1);
      expect(model.mataPelajaran.first.mapel, 'Matematika');
    });

    test('falls back to jadwal_file when jadwal_url is null', () {
      ApiConfig.customBaseUrl = 'http://192.168.100.46:8000/api';

      final model = StudentScheduleModel.fromJson({
        'kelas': {'nama_kelas': 'VII-A'},
        'akademik': {'tahun_ajaran': '2026/2027', 'semester': 'Ganjil'},
        'jadwal_url': null,
        'jadwal_file': 'jadwal/kelas-7a.jpg',
      });

      expect(
        model.resolvedJadwalUrl,
        'http://192.168.100.46:8000/storage/jadwal/kelas-7a.jpg',
      );
    });

    test('returns null resolvedJadwalUrl when no schedule uploaded', () {
      final model = StudentScheduleModel.fromJson({
        'kelas': {'nama_kelas': 'IX-C'},
        'akademik': {'tahun_ajaran': '2026/2027', 'semester': 'Ganjil'},
        'jadwal_url': null,
        'jadwal_file': null,
      });

      expect(model.resolvedJadwalUrl, isNull);
      expect(model.hasScheduleImage, isFalse);
    });
  });

  group('JadwalService.fetchStudentSchedule', () {
    test('parses successful /siswa/jadwal response', () async {
      final result = await JadwalService.fetchStudentSchedule(
        request: () async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/siswa/jadwal'),
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'kelas': {'id': 1, 'nama_kelas': 'VIII-A'},
              'akademik': {'tahun_ajaran': '2026/2027', 'semester': 'Ganjil'},
              'jadwal_url': 'http://127.0.0.1:8000/storage/jadwal/8a.png',
              'jadwal_file': 'jadwal/8a.png',
              'mata_pelajaran': [],
            },
          },
        ),
      );

      expect(result.namaKelas, 'VIII-A');
      expect(result.hasScheduleImage, isTrue);
    });

    test('throws JadwalException on Dio connection error', () async {
      await expectLater(
        JadwalService.fetchStudentSchedule(
          request: () async => throw DioException(
            requestOptions: RequestOptions(path: '/siswa/jadwal'),
            type: DioExceptionType.connectionError,
          ),
        ),
        throwsA(isA<JadwalException>()),
      );
    });
  });
}
