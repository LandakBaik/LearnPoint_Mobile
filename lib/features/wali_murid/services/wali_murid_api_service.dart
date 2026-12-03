import 'dart:convert';
import 'package:dio/dio.dart';

import 'package:learnpoint_mobile/core/config/api_config.dart';

class WaliMuridApiService {
  static Future<Map<String, dynamic>> fetchDashboard({int? siswaId}) async {
    try {
      final response = await ApiConfig.dio.get(
        '/wali-murid/dashboard',
        queryParameters: {
          'siswa_id': ?siswaId,
        },
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      return _extractData(response);
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e, 'Gagal memuat ringkasan nilai anak.'));
    }
  }

  static Future<Map<String, dynamic>> fetchStatistik({
    int? siswaId,
    int? academicPeriodId,
  }) async {
    try {
      final response = await ApiConfig.dio.get(
        '/wali-murid/statistik',
        queryParameters: {
          'siswa_id': ?siswaId,
          'academic_period_id': ?academicPeriodId,
        },
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      return _extractData(response);
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e, 'Gagal memuat statistik nilai anak.'));
    }
  }

  static Future<Map<String, dynamic>> fetchNilai({
    int? siswaId,
    int? academicPeriodId,
  }) async {
    try {
      final response = await ApiConfig.dio.get(
        '/wali-murid/nilai',
        queryParameters: {
          'siswa_id': ?siswaId,
          'academic_period_id': ?academicPeriodId,
        },
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      return _extractData(response);
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e, 'Gagal memuat rincian nilai anak.'));
    }
  }

  static Map<String, dynamic> _extractData(Response<dynamic> response) {
    final body = _normalize(response.data);
    if (body['success'] == true && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    throw Exception(body['message']?.toString() ?? 'Respons server tidak valid.');
  }

  static String _extractErrorMessage(DioException e, String fallback) {
    final body = _normalize(e.response?.data);
    final msg = body['message']?.toString().trim();
    if (msg != null && msg.isNotEmpty) return msg;
    if (e.type == DioExceptionType.connectionError) {
      return 'Tidak dapat terhubung ke server.';
    }
    return fallback;
  }

  static Map<String, dynamic> _normalize(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String && data.isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return {};
  }
}
