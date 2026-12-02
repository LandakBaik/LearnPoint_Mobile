import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:learnpoint_mobile/core/services/device_download_service.dart';

void main() {
  group('DeviceDownloadService helpers', () {
    test('resolves image extension from URL, content-type, or magic bytes', () {
      expect(
        DeviceDownloadService.resolveImageExtension(
          url: 'http://192.168.100.46:8000/storage/jadwal/kelas-8a.jpg',
          contentType: '',
          bytes: Uint8List(0),
        ),
        'jpg',
      );

      expect(
        DeviceDownloadService.resolveImageExtension(
          url: 'http://192.168.100.46:8000/download?id=1',
          contentType: 'image/webp',
          bytes: Uint8List(0),
        ),
        'webp',
      );

      expect(
        DeviceDownloadService.resolveImageExtension(
          url: 'http://192.168.100.46:8000/download',
          contentType: 'application/octet-stream',
          bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]),
        ),
        'png',
      );

      expect(
        DeviceDownloadService.resolveImageExtension(
          url: 'http://192.168.100.46:8000/download',
          contentType: 'application/octet-stream',
          bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
        ),
        'jpg',
      );
    });

    test('sanitizes filename safely', () {
      expect(
        DeviceDownloadService.buildSafeFileName('Jadwal_Kelas VIII-A / 1', 'png'),
        'Jadwal_Kelas_VIII-A_1.png',
      );
      expect(
        DeviceDownloadService.buildSafeFileName('   ', '.JPEG'),
        'Jadwal_Pelajaran.jpeg',
      );
    });
  });

  group('DeviceDownloadService.downloadImageToDevice', () {
    test('downloads bytes and saves via native saver', () async {
      String? savedName;
      String? savedMime;
      Uint8List? savedBytes;

      final pngBytes = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

      final result = await DeviceDownloadService.downloadImageToDevice(
        imageUrl: 'http://192.168.100.46:8000/storage/jadwal/kelas/8a.png',
        baseFileName: 'Jadwal_Kelas VIII-A',
        fetchBytes: (url) async => Response<List<int>>(
          requestOptions: RequestOptions(path: url),
          statusCode: 200,
          headers: Headers.fromMap({
            'content-type': ['image/png'],
          }),
          data: pngBytes,
        ),
        saveNative: ({
          required Uint8List bytes,
          required String fileName,
          required String mimeType,
        }) async {
          savedBytes = bytes;
          savedName = fileName;
          savedMime = mimeType;
          return {
            'fileName': fileName,
            'locationLabel': 'folder Download',
            'contentUri': 'content://media/external/downloads/123',
          };
        },
      );

      expect(savedBytes, equals(Uint8List.fromList(pngBytes)));
      expect(savedName, 'Jadwal_Kelas_VIII-A.png');
      expect(savedMime, 'image/png');
      expect(result.fileName, 'Jadwal_Kelas_VIII-A.png');
      expect(result.locationLabel, 'folder Download');
      expect(result.canOpen, isTrue);
    });

    test('throws DeviceDownloadException when server returns HTML', () async {
      await expectLater(
        DeviceDownloadService.downloadImageToDevice(
          imageUrl: 'http://192.168.100.46:8000/storage/jadwal/8a.png',
          baseFileName: 'Jadwal_Kelas VIII-A',
          fetchBytes: (url) async => Response<List<int>>(
            requestOptions: RequestOptions(path: url),
            statusCode: 200,
            headers: Headers.fromMap({
              'content-type': ['text/html; charset=utf-8'],
            }),
            data: [60, 104, 116, 109, 108, 62],
          ),
        ),
        throwsA(isA<DeviceDownloadException>()),
      );
    });

    test('throws DeviceDownloadException on invalid URL', () async {
      await expectLater(
        DeviceDownloadService.downloadImageToDevice(
          imageUrl: 'not-a-url',
          baseFileName: 'Jadwal',
        ),
        throwsA(isA<DeviceDownloadException>()),
      );
    });
  });
}
