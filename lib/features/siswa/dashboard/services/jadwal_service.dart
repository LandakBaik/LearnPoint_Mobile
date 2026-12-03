import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:learnpoint_mobile/core/config/api_config.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/models/schedule_model.dart';

class JadwalException implements Exception {
  const JadwalException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class JadwalService {
  static Future<StudentScheduleModel> fetchStudentSchedule({
    Future<Response<dynamic>> Function()? request,
  }) async {
    try {
      final response = await (request ??
          () => ApiConfig.dio.get(
                '/siswa/jadwal',
                options: Options(receiveTimeout: const Duration(seconds: 15)),
              ))();

      final body = _asMap(response.data);
      if (response.statusCode == 200 && body['success'] == true) {
        final data = _asMap(body['data']);
        return StudentScheduleModel.fromJson(data);
      }

      throw JadwalException(
        (body['message'] ?? 'Gagal memuat jadwal pelajaran.').toString(),
        statusCode: response.statusCode,
      );
    } on JadwalException {
      rethrow;
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        throw const JadwalException(
          'Koneksi timeout saat memuat jadwal pelajaran.',
        );
      }
      if (error.type == DioExceptionType.connectionError) {
        throw const JadwalException(
          'Tidak dapat terhubung ke server untuk memuat jadwal.',
        );
      }

      final body = _asMap(error.response?.data);
      throw JadwalException(
        (body['message'] ?? 'Gagal memuat jadwal pelajaran.').toString(),
        statusCode: error.response?.statusCode,
      );
    } catch (_) {
      throw const JadwalException('Terjadi kesalahan saat memuat jadwal.');
    }
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is String && value.isNotEmpty) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {
        return const {};
      }
    }
    return const {};
  }
}
