import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/core/utils/notification_target_pages.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/models/notification_model.dart';
import 'package:learnpoint_mobile/features/siswa/mapel/screens/mapel_screen.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/screens/quiz_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/screens/tugas_screen.dart';
import 'package:learnpoint_mobile/features/siswa/ujian/screens/detail_ujian_screen.dart';

/// Helper terpusat untuk navigasi deep-link dari notifikasi in-app maupun push FCM.
class NotificationNavigator {
  NotificationNavigator._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// Navigasi dari objek [NotificationModel] di halaman inbox.
  static Future<void> openFromModel(
    BuildContext context,
    NotificationModel notification,
  ) async {
    final destination = resolveDestination(
      type: notification.type,
      url: notification.url,
      data: notification.data,
    );
    if (destination != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => destination),
      );
    }
  }

  /// Navigasi dari payload `data` push notification (FCM / local notification).
  static Future<void> openFromPayload(Map<String, dynamic> payload) async {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;

    final type = (payload['tipe'] ?? payload['type'] ?? '').toString();
    final url = payload['url']?.toString();
    final destination = resolveDestination(
      type: type,
      url: url,
      data: payload,
    );

    if (destination != null) {
      await navigator.push(
        MaterialPageRoute<void>(builder: (_) => destination),
      );
    }
  }

  static Widget? resolveDestination({
    required String type,
    String? url,
    required Map<String, dynamic> data,
  }) {
    final source =
        '${url ?? ''} $type ${data['resource_type'] ?? ''}'.toLowerCase();
    final id = extractResourceId(data: data, url: url);

    if (source.contains('tugas')) {
      final tugasId = _parseInt(data['tugas_id']) ?? id;
      if (tugasId != null) {
        return NotificationTugasTargetPage(tugasId: tugasId);
      }
      return const TugasPage();
    } else if (source.contains('materi') || source.contains('mapel')) {
      final materiId = extractMateriId(data: data, url: url);
      final mapelId = extractMapelId(data: data, url: url);
      if (materiId != null || mapelId != null) {
        return NotificationMateriTargetPage(
          mapelId: mapelId,
          materiId: materiId,
        );
      }
      return const MapelScreen();
    } else if (source.contains('kuis') || source.contains('quiz')) {
      return const Quiz();
    } else if (source.contains('ujian') && id != null) {
      return DetailUjianPage(ujianId: id);
    }
    return null;
  }

  static int? extractMateriId({
    required Map<String, dynamic> data,
    String? url,
  }) {
    for (final key in ['materi_id', 'id_grub_materi']) {
      final parsed = _parseInt(data[key]);
      if (parsed != null) return parsed;
    }
    final match = RegExp(r'/materi/(\d+)').firstMatch(url ?? '');
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  static int? extractMapelId({
    required Map<String, dynamic> data,
    String? url,
  }) {
    for (final key in ['mapel_id', 'id_referensi', 'resource_id']) {
      final parsed = _parseInt(data[key]);
      if (parsed != null) return parsed;
    }
    final match = RegExp(r'/mapel/(\d+)').firstMatch(url ?? '');
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString().trim());
  }

  static int? extractResourceId({
    required Map<String, dynamic> data,
    String? url,
  }) {
    const keys = [
      'id_referensi',
      'resource_id',
      'tugas_id',
      'materi_id',
      'quiz_id',
      'ujian_id',
    ];
    for (final key in keys) {
      final value = data[key];
      final parsed =
          value is int ? value : int.tryParse(value?.toString() ?? '');
      if (parsed != null) return parsed;
    }
    final match = RegExp(r'/(?:tugas|materi|kuis|ujian)/(\d+)')
        .firstMatch(url ?? '');
    return match == null ? null : int.tryParse(match.group(1)!);
  }
}
