import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';

import 'package:learnpoint_mobile/shared/models/user_model.dart';
import 'package:learnpoint_mobile/core/config/api_config.dart';
import 'package:learnpoint_mobile/core/services/push_notification_service.dart';
import 'package:learnpoint_mobile/core/services/storage_service.dart';

class AuthResult {
  final bool success;
  final String message;
  final UserModel? user;
  final String? token;
  final Map<String, dynamic>? errors;

  AuthResult({
    required this.success,
    required this.message,
    this.user,
    this.token,
    this.errors,
  });
}

class SessionRestoreResult {
  final bool authenticated;
  final UserModel? user;
  final bool isOfflineFallback;
  final String? message;

  const SessionRestoreResult({
    required this.authenticated,
    this.user,
    this.isOfflineFallback = false,
    this.message,
  });
}

class PasswordResetResult {
  final bool success;
  final String message;
  final bool contactAdmin;
  final String? reason;
  final String? destination;
  final String? nis;
  final int resendAfterSeconds;

  const PasswordResetResult({
    required this.success,
    required this.message,
    this.contactAdmin = false,
    this.reason,
    this.destination,
    this.nis,
    this.resendAfterSeconds = 60,
  });
}

class AuthService {
  /// Melakukan login ke API Laravel (/api/login) menggunakan Dio
  static Future<AuthResult> login({
    required String login,
    required String password,
    String? deviceName,
  }) async {
    try {
      final response = await ApiConfig.dio.post(
        '/login',
        data: {
          'login': login.trim(),
          'password': password,
          'device_name': deviceName ?? 'LearnPoint Mobile',
        },
      );

      final Map<String, dynamic> responseData = _normalizeData(response.data);

      if (response.statusCode == 200) {
        final authResponse = AuthResponse.fromJson(responseData);

        if (authResponse.token != null && authResponse.user != null) {
          // Simpan token & user ke Secure Storage
          await StorageService.saveToken(authResponse.token!);
          await StorageService.saveUser(authResponse.user!);

          // Daftarkan FCM token perangkat untuk push notification (fokus siswa)
          if (authResponse.user!.isSiswa) {
            unawaited(
              PushNotificationService.instance.registerDeviceToken(
                deviceName: deviceName,
              ),
            );
          }

          return AuthResult(
            success: true,
            message: authResponse.message.isNotEmpty
                ? authResponse.message
                : 'Login berhasil.',
            user: authResponse.user,
            token: authResponse.token,
          );
        } else {
          return AuthResult(
            success: false,
            message: 'Format data respon login tidak sesuai.',
          );
        }
      }

      return AuthResult(
        success: false,
        message: responseData['message']?.toString() ??
            'Terjadi kesalahan (Kode: ${response.statusCode}).',
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return AuthResult(
          success: false,
          message: 'Koneksi ke server timeout (waktu habis). Cek koneksi Anda.',
        );
      }

      if (e.type == DioExceptionType.connectionError) {
        return AuthResult(
          success: false,
          message:
              'Tidak dapat terhubung ke server.\nPastikan backend Laravel berjalan di:\n${ApiConfig.baseUrl}',
        );
      }

      final statusCode = e.response?.statusCode;
      final Map<String, dynamic> responseData =
          _normalizeData(e.response?.data);

      if (statusCode == 422) {
        // Validasi input gagal dari Laravel
        String errorMsg =
            responseData['message']?.toString() ?? 'Validasi input gagal.';
        if (responseData['errors'] is Map<String, dynamic>) {
          final errorsMap = responseData['errors'] as Map<String, dynamic>;
          if (errorsMap.isNotEmpty) {
            final firstError = errorsMap.values.first;
            if (firstError is List && firstError.isNotEmpty) {
              errorMsg = firstError.first.toString();
            }
          }
        }
        return AuthResult(
          success: false,
          message: errorMsg,
          errors: responseData['errors'] is Map<String, dynamic>
              ? responseData['errors'] as Map<String, dynamic>
              : null,
        );
      } else if (statusCode == 401 || statusCode == 403) {
        // Kredensial salah atau akun dinonaktifkan
        final msg = responseData['message']?.toString() ??
            'Username/password salah atau akun tidak memiliki akses.';
        return AuthResult(
          success: false,
          message: msg,
        );
      } else if (statusCode != null) {
        return AuthResult(
          success: false,
          message: responseData['message']?.toString() ??
              'Terjadi kesalahan (Kode: $statusCode).',
        );
      }

      return AuthResult(
        success: false,
        message:
            'Tidak dapat terhubung ke server.\nPastikan backend Laravel berjalan di:\n${ApiConfig.baseUrl}',
      );
    } on FormatException catch (_) {
      return AuthResult(
        success: false,
        message: 'Format balasan server bukan JSON yang valid.',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Gagal melakukan login: ${e.toString()}',
      );
    }
  }

  /// Mengambil profil user terbaru dari server (/api/me) menggunakan Dio
  static Future<UserModel?> fetchCurrentUser() async {
    final token = await StorageService.getToken();
    if (token == null || token.isEmpty) return null;

    try {
      final response = await ApiConfig.dio.get(
        '/me',
        options: Options(
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = _normalizeData(response.data);
        final data = responseData['data'];
        if (data is Map<String, dynamic> && data['user'] is Map<String, dynamic>) {
          final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
          await StorageService.saveUser(user);
          if (user.isSiswa) {
            unawaited(PushNotificationService.instance.registerDeviceToken());
          }
          return user;
        }
      }
    } catch (_) {
      // Jika offline atau gagal, fallback ke user di storage
    }
    return await StorageService.getUser();
  }

  /// Memvalidasi sesi tersimpan saat aplikasi dibuka kembali.
  /// - Jika server merespons 200 OK -> perbarui data user & lanjutkan sesi.
  /// - Jika server merespons 401/403 -> hapus sesi lokal dan minta login ulang.
  /// - Jika offline/timeout -> fallback ke data user cache lokal bila tersedia.
  static Future<SessionRestoreResult> restoreSession({
    Future<String?> Function()? getToken,
    Future<UserModel?> Function()? getCachedUser,
    Future<void> Function(UserModel user)? saveUser,
    Future<void> Function()? clearAuth,
    Future<Response<dynamic>> Function()? fetchMe,
    Future<void> Function()? registerDeviceToken,
  }) async {
    final tokenReader = getToken ?? StorageService.getToken;
    final cachedUserReader = getCachedUser ?? StorageService.getUser;
    final userSaver = saveUser ?? StorageService.saveUser;
    final authClearer = clearAuth ?? StorageService.clearAuth;
    final meFetcher = fetchMe ??
        () => ApiConfig.dio.get(
              '/me',
              options: Options(
                receiveTimeout: const Duration(seconds: 10),
                extra: const {'skipUnauthorizedHandler': true},
              ),
            );
    final fcmRegistrar =
        registerDeviceToken ?? PushNotificationService.instance.registerDeviceToken;

    final token = await tokenReader();
    if (token == null || token.isEmpty) {
      return const SessionRestoreResult(authenticated: false);
    }

    try {
      final response = await meFetcher();
      if (response.statusCode == 200) {
        final responseData = _normalizeData(response.data);
        final data = responseData['data'];
        if (data is Map<String, dynamic> &&
            data['user'] is Map<String, dynamic>) {
          final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
          await userSaver(user);
          if (user.isSiswa) {
            unawaited(fcmRegistrar());
          }
          return SessionRestoreResult(authenticated: true, user: user);
        }
      }
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        await authClearer();
        final responseData = _normalizeData(e.response?.data);
        final msg = responseData['message']?.toString().trim();
        return SessionRestoreResult(
          authenticated: false,
          message: (msg != null && msg.isNotEmpty)
              ? msg
              : 'Sesi Anda telah berakhir, silakan masuk kembali.',
        );
      }
    } catch (_) {
      // Fallback ke data user cache di bawah saat offline / error tak terduga.
    }

    final cachedUser = await cachedUserReader();
    if (cachedUser != null) {
      return SessionRestoreResult(
        authenticated: true,
        user: cachedUser,
        isOfflineFallback: true,
      );
    }

    return const SessionRestoreResult(authenticated: false);
  }

  /// Melakukan logout dan mencabut token di server (/api/logout) menggunakan Dio
  static Future<void> logout() async {
    final token = await StorageService.getToken();
    if (token != null && token.isNotEmpty) {
      await PushNotificationService.instance.unregisterDeviceToken();
      try {
        await ApiConfig.dio.post(
          '/logout',
          options: Options(
            sendTimeout: const Duration(seconds: 5),
            receiveTimeout: const Duration(seconds: 5),
          ),
        );
      } catch (_) {
        // Abaikan error jaringan saat logout, yang penting storage lokal dihapus
      }
    }
    await StorageService.clearAuth();
  }

  /// Tahap 1 Lupa Password: cek NIS & kirim kode OTP ke email Google tertaut (/api/password/otp).
  static Future<PasswordResetResult> requestPasswordResetOtp({
    required String nis,
  }) async {
    final trimmedNis = nis.trim();
    try {
      final response = await ApiConfig.dio.post(
        '/password/otp',
        data: {'nis': trimmedNis},
        options: Options(receiveTimeout: const Duration(seconds: 25)),
      );

      final body = _normalizeData(response.data);
      final data = body['data'] is Map
          ? Map<String, dynamic>.from(body['data'] as Map)
          : <String, dynamic>{};

      if (body['success'] == true) {
        return PasswordResetResult(
          success: true,
          message:
              (body['message'] ?? 'Kode OTP telah dikirim ke email Google Anda.')
                  .toString(),
          destination: data['destination']?.toString(),
          nis: (data['nis'] ?? trimmedNis).toString(),
          resendAfterSeconds: int.tryParse(
                (data['resend_after_seconds'] ?? '60').toString(),
              ) ??
              60,
        );
      }

      return PasswordResetResult(
        success: false,
        message: (body['message'] ?? 'Gagal mengirim kode OTP.').toString(),
        contactAdmin: data['contact_admin'] == true,
        reason: data['reason']?.toString(),
      );
    } on DioException catch (e) {
      return _mapPasswordResetDioError(
        e,
        fallbackMessage: 'Gagal mengirim kode OTP.',
      );
    } catch (e) {
      return PasswordResetResult(
        success: false,
        message: 'Terjadi kesalahan: $e',
      );
    }
  }

  /// Tahap 2 Lupa Password: verifikasi kode OTP 6 digit (/api/password/verify-otp).
  static Future<PasswordResetResult> verifyPasswordResetOtp({
    required String nis,
    required String otp,
  }) async {
    try {
      final response = await ApiConfig.dio.post(
        '/password/verify-otp',
        data: {
          'nis': nis.trim(),
          'otp': otp.trim(),
        },
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );

      final body = _normalizeData(response.data);
      if (body['success'] == true) {
        return PasswordResetResult(
          success: true,
          message: (body['message'] ??
                  'Kode OTP valid. Silakan buat kata sandi baru.')
              .toString(),
          nis: nis.trim(),
        );
      }

      return PasswordResetResult(
        success: false,
        message: (body['message'] ?? 'Kode OTP tidak valid.').toString(),
      );
    } on DioException catch (e) {
      return _mapPasswordResetDioError(
        e,
        fallbackMessage: 'Kode OTP tidak valid atau sudah kedaluwarsa.',
      );
    } catch (e) {
      return PasswordResetResult(
        success: false,
        message: 'Terjadi kesalahan: $e',
      );
    }
  }

  /// Tahap 3 Lupa Password: simpan kata sandi baru (/api/password/reset).
  static Future<PasswordResetResult> resetPasswordWithOtp({
    required String nis,
    required String otp,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final response = await ApiConfig.dio.post(
        '/password/reset',
        data: {
          'nis': nis.trim(),
          'otp': otp.trim(),
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );

      final body = _normalizeData(response.data);
      if (body['success'] == true) {
        return PasswordResetResult(
          success: true,
          message: (body['message'] ??
                  'Kata sandi berhasil diubah. Silakan masuk kembali.')
              .toString(),
          nis: nis.trim(),
        );
      }

      return PasswordResetResult(
        success: false,
        message:
            (body['message'] ?? 'Gagal mengubah kata sandi.').toString(),
      );
    } on DioException catch (e) {
      return _mapPasswordResetDioError(
        e,
        fallbackMessage: 'Gagal mengubah kata sandi.',
      );
    } catch (e) {
      return PasswordResetResult(
        success: false,
        message: 'Terjadi kesalahan: $e',
      );
    }
  }

  static PasswordResetResult _mapPasswordResetDioError(
    DioException e, {
    required String fallbackMessage,
  }) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const PasswordResetResult(
        success: false,
        message: 'Koneksi ke server timeout. Periksa koneksi internet Anda.',
      );
    }

    if (e.type == DioExceptionType.connectionError) {
      return PasswordResetResult(
        success: false,
        message:
            'Tidak dapat terhubung ke server (${ApiConfig.baseUrl}). Pastikan backend Laravel berjalan.',
      );
    }

    final body = _normalizeData(e.response?.data);
    final data = body['data'] is Map
        ? Map<String, dynamic>.from(body['data'] as Map)
        : <String, dynamic>{};

    String errorMsg = body['message']?.toString() ?? fallbackMessage;
    if (body['errors'] is Map) {
      final errorsMap = Map<String, dynamic>.from(body['errors'] as Map);
      if (errorsMap.isNotEmpty) {
        final firstError = errorsMap.values.first;
        if (firstError is List && firstError.isNotEmpty) {
          errorMsg = firstError.first.toString();
        } else if (firstError != null) {
          errorMsg = firstError.toString();
        }
      }
    }

    return PasswordResetResult(
      success: false,
      message: errorMsg,
      contactAdmin: data['contact_admin'] == true,
      reason: data['reason']?.toString(),
    );
  }

  static Map<String, dynamic> _normalizeData(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is String && data.isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (_) {
        return {};
      }
    }
    return {};
  }
}
