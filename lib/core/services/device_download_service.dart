import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:learnpoint_mobile/core/config/api_config.dart';

class DeviceDownloadException implements Exception {
  const DeviceDownloadException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DeviceDownloadResult {
  const DeviceDownloadResult({
    required this.fileName,
    required this.locationLabel,
    this.contentUri,
    this.filePath,
    this.mimeType,
  });

  final String fileName;
  final String locationLabel;
  final String? contentUri;
  final String? filePath;
  final String? mimeType;

  bool get canOpen =>
      (contentUri != null && contentUri!.isNotEmpty) ||
      (filePath != null && filePath!.isNotEmpty);
}

typedef ImageBytesFetcher = Future<Response<List<int>>> Function(String url);
typedef NativeImageSaver = Future<Map<String, dynamic>> Function({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
});

/// Service terpusat untuk mengunduh gambar langsung ke penyimpanan publik HP.
class DeviceDownloadService {
  static const MethodChannel _channel = MethodChannel(
    'com.learnpoint.mobile/device_download',
  );

  /// Mengunduh gambar dari [imageUrl] dan langsung menyimpannya ke HP
  /// (folder Download pada Android, Photos pada iOS, atau Downloads di desktop).
  static Future<DeviceDownloadResult> downloadImageToDevice({
    required String imageUrl,
    required String baseFileName,
    ImageBytesFetcher? fetchBytes,
    NativeImageSaver? saveNative,
    Future<Directory?> Function()? getDesktopDownloadsDir,
  }) async {
    if (kIsWeb) {
      throw const DeviceDownloadException(
        'Unduh langsung hanya didukung pada aplikasi mobile/desktop.',
      );
    }

    final trimmedUrl = imageUrl.trim();
    final uri = Uri.tryParse(trimmedUrl);
    if (uri == null || !uri.hasScheme) {
      throw const DeviceDownloadException('URL file tidak valid.');
    }

    final Response<List<int>> response;
    try {
      response = await (fetchBytes ?? _defaultFetchBytes)(trimmedUrl);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw const DeviceDownloadException(
          'Koneksi timeout saat mengunduh gambar.',
        );
      }
      if (e.type == DioExceptionType.connectionError) {
        throw const DeviceDownloadException(
          'Tidak dapat terhubung ke server untuk mengunduh gambar.',
        );
      }
      final status = e.response?.statusCode;
      throw DeviceDownloadException(
        status != null
            ? 'Gagal mengunduh gambar dari server (Kode: $status).'
            : 'Gagal mengunduh gambar dari server.',
      );
    } catch (e) {
      if (e is DeviceDownloadException) rethrow;
      throw const DeviceDownloadException(
        'Terjadi kesalahan saat mengunduh gambar.',
      );
    }

    final statusCode = response.statusCode ?? 0;
    final rawData = response.data;
    if (statusCode < 200 ||
        statusCode >= 300 ||
        rawData == null ||
        rawData.isEmpty) {
      throw const DeviceDownloadException(
        'File gambar tidak ditemukan atau kosong.',
      );
    }

    final contentType =
        response.headers.value('content-type')?.toLowerCase() ?? '';
    if (contentType.contains('text/html') ||
        contentType.contains('application/json')) {
      throw const DeviceDownloadException(
        'Respon server bukan file gambar yang valid.',
      );
    }

    final bytes = Uint8List.fromList(rawData);
    final ext = resolveImageExtension(
      url: trimmedUrl,
      contentType: contentType,
      bytes: bytes,
    );
    final mimeType = mimeTypeForExtension(ext);
    final fileName = buildSafeFileName(baseFileName, ext);

    if (saveNative != null) {
      final resultMap = await saveNative(
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
      );
      return DeviceDownloadResult(
        fileName: (resultMap['fileName'] ?? fileName).toString(),
        locationLabel:
            (resultMap['locationLabel'] ?? 'folder Download').toString(),
        contentUri: resultMap['contentUri']?.toString(),
        filePath: resultMap['filePath']?.toString(),
        mimeType: mimeType,
      );
    }

    if (Platform.isAndroid || Platform.isIOS) {
      try {
        final rawResult = await _channel.invokeMapMethod<String, dynamic>(
          'saveImageToDownloads',
          <String, dynamic>{
            'bytes': bytes,
            'fileName': fileName,
            'mimeType': mimeType,
          },
        );
        final map = rawResult ?? const <String, dynamic>{};
        return DeviceDownloadResult(
          fileName: (map['fileName'] ?? fileName).toString(),
          locationLabel: (map['locationLabel'] ??
                  (Platform.isIOS ? 'Galeri Photos' : 'folder Download'))
              .toString(),
          contentUri: map['contentUri']?.toString(),
          filePath: map['filePath']?.toString(),
          mimeType: mimeType,
        );
      } on PlatformException catch (e) {
        throw DeviceDownloadException(
          e.message?.trim().isNotEmpty == true
              ? e.message!.trim()
              : 'Gagal menyimpan gambar ke perangkat.',
        );
      }
    }

    final dir =
        await (getDesktopDownloadsDir ?? getDownloadsDirectory)() ??
            await getApplicationDocumentsDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final targetPath = await _uniqueDesktopFilePath(dir.path, fileName);
    await File(targetPath).writeAsBytes(bytes, flush: true);

    return DeviceDownloadResult(
      fileName: p.basename(targetPath),
      locationLabel: 'folder Downloads',
      filePath: targetPath,
      mimeType: mimeType,
    );
  }

  /// Membuka berkas yang baru saja diunduh menggunakan aplikasi bawaan HP.
  static Future<bool> openSavedFile(DeviceDownloadResult result) async {
    if (kIsWeb) return false;
    if (Platform.isAndroid) {
      try {
        final opened = await _channel.invokeMethod<bool>(
          'openSavedUri',
          <String, dynamic>{
            'contentUri': result.contentUri,
            'filePath': result.filePath,
            'mimeType': result.mimeType ?? 'image/*',
          },
        );
        return opened == true;
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  static Future<Response<List<int>>> _defaultFetchBytes(String url) {
    return ApiConfig.dio.get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 30),
        headers: const {'Accept': 'image/*,*/*;q=0.8'},
        extra: const {'skipUnauthorizedHandler': true},
      ),
    );
  }

  static String resolveImageExtension({
    required String url,
    required String contentType,
    required Uint8List bytes,
  }) {
    final uri = Uri.tryParse(url);
    final path = uri?.path.toLowerCase() ?? '';
    for (final candidate in const ['png', 'jpg', 'jpeg', 'webp']) {
      if (path.endsWith('.$candidate')) {
        return candidate;
      }
    }

    if (contentType.contains('image/png')) return 'png';
    if (contentType.contains('image/webp')) return 'webp';
    if (contentType.contains('image/jpeg') ||
        contentType.contains('image/jpg')) {
      return 'jpg';
    }

    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'jpg';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'webp';
    }

    return 'png';
  }

  static String mimeTypeForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'webp':
        return 'image/webp';
      case 'png':
      default:
        return 'image/png';
    }
  }

  static String buildSafeFileName(String baseFileName, String extension) {
    final cleaned = baseFileName
        .trim()
        .replaceAll(RegExp(r'[^\w\-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final stem = cleaned.isEmpty ? 'Jadwal_Pelajaran' : cleaned;
    final cleanExt = extension.toLowerCase().replaceFirst('.', '');
    return '$stem.$cleanExt';
  }

  static Future<String> _uniqueDesktopFilePath(
    String dirPath,
    String fileName,
  ) async {
    final baseName = p.basenameWithoutExtension(fileName);
    final ext = p.extension(fileName);
    var candidate = p.join(dirPath, fileName);
    var index = 1;
    while (await File(candidate).exists()) {
      candidate = p.join(dirPath, '${baseName}_($index)$ext');
      index++;
    }
    return candidate;
  }
}
