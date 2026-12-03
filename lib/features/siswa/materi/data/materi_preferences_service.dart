import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LearningActivityType { materi, tugas }

/// Model terpadu untuk aktivitas belajar terakhir yang dikunjungi siswa
/// (dapat berupa Materi ataupun Tugas) pada kartu "LANJUTKAN BELAJAR".
class LastLearningActivity {
  final LearningActivityType type;
  final int? id;
  final String title;
  final String subject;
  final String? guru;
  final String? deskripsi;
  final String? urlYoutube;
  final String? fileMateri;
  final String? fileUrl;
  final int subBabIndex;
  final String? taskType;
  final String? deadline;
  final String? timeRemainingTag;
  final bool isSubmitted;
  final String? score;
  final String? footerNote;
  final DateTime updatedAt;

  const LastLearningActivity({
    required this.type,
    this.id,
    required this.title,
    required this.subject,
    this.guru,
    this.deskripsi,
    this.urlYoutube,
    this.fileMateri,
    this.fileUrl,
    this.subBabIndex = 0,
    this.taskType,
    this.deadline,
    this.timeRemainingTag,
    this.isSubmitted = false,
    this.score,
    this.footerNote,
    required this.updatedAt,
  });

  bool get isTugas => type == LearningActivityType.tugas;
  bool get isMateri => type == LearningActivityType.materi;

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'id': id,
        'title': title,
        'subject': subject,
        'guru': guru,
        'deskripsi': deskripsi,
        'url_youtube': urlYoutube,
        'file_materi': fileMateri,
        'file_url': fileUrl,
        'sub_bab_index': subBabIndex,
        'task_type': taskType,
        'deadline': deadline,
        'time_remaining_tag': timeRemainingTag,
        'is_submitted': isSubmitted,
        'score': score,
        'footer_note': footerNote,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory LastLearningActivity.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? 'materi').toString().toLowerCase().trim();
    final type = rawType == 'tugas'
        ? LearningActivityType.tugas
        : LearningActivityType.materi;

    return LastLearningActivity(
      type: type,
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? ''),
      title: (json['title'] ??
              (type == LearningActivityType.tugas
                  ? 'Tugas Pembelajaran'
                  : 'Materi Pembelajaran'))
          .toString(),
      subject: (json['subject'] ?? 'Mata Pelajaran').toString(),
      guru: json['guru']?.toString(),
      deskripsi: json['deskripsi']?.toString(),
      urlYoutube: json['url_youtube']?.toString(),
      fileMateri: json['file_materi']?.toString(),
      fileUrl: json['file_url']?.toString(),
      subBabIndex: int.tryParse(json['sub_bab_index']?.toString() ?? '0') ?? 0,
      taskType: json['task_type']?.toString(),
      deadline: json['deadline']?.toString(),
      timeRemainingTag: json['time_remaining_tag']?.toString(),
      isSubmitted: json['is_submitted'] == true ||
          json['is_submitted'] == 1 ||
          json['is_submitted']?.toString().toLowerCase() == 'true',
      score: json['score']?.toString(),
      footerNote: json['footer_note']?.toString(),
      updatedAt:
          DateTime.tryParse(json['updated_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  factory LastLearningActivity.fromLastReadMateri(LastReadMateri materi) {
    return LastLearningActivity(
      type: LearningActivityType.materi,
      id: materi.id,
      title: materi.title,
      subject: materi.subject,
      guru: materi.guru,
      deskripsi: materi.deskripsi,
      urlYoutube: materi.urlYoutube,
      fileMateri: materi.fileMateri,
      fileUrl: materi.fileUrl,
      subBabIndex: materi.subBabIndex,
      updatedAt: materi.updatedAt,
    );
  }
}

/// Model sederhana untuk data materi yang terakhir dibaca siswa.
class LastReadMateri {
  final int? id;
  final String title;
  final String subject;
  final String? guru;
  final String? deskripsi;
  final String? urlYoutube;
  final String? fileMateri;
  final String? fileUrl;
  final int subBabIndex;
  final DateTime updatedAt;

  const LastReadMateri({
    this.id,
    required this.title,
    required this.subject,
    this.guru,
    this.deskripsi,
    this.urlYoutube,
    this.fileMateri,
    this.fileUrl,
    this.subBabIndex = 0,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subject': subject,
        'guru': guru,
        'deskripsi': deskripsi,
        'url_youtube': urlYoutube,
        'file_materi': fileMateri,
        'file_url': fileUrl,
        'sub_bab_index': subBabIndex,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory LastReadMateri.fromJson(Map<String, dynamic> json) => LastReadMateri(
        id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? ''),
        title: (json['title'] ?? 'Materi Pembelajaran').toString(),
        subject: (json['subject'] ?? 'Mata Pelajaran').toString(),
        guru: json['guru']?.toString(),
        deskripsi: json['deskripsi']?.toString(),
        urlYoutube: json['url_youtube']?.toString(),
        fileMateri: json['file_materi']?.toString(),
        fileUrl: json['file_url']?.toString(),
        subBabIndex: int.tryParse(json['sub_bab_index']?.toString() ?? '0') ?? 0,
        updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ?? DateTime.now(),
      );
}

class MateriPreferencesService {
  static const String _keyCompletedList = 'materi_completed_list';
  static const String _keyBookmarkedList = 'materi_bookmarked_list';
  static const String _prefixLastSubBab = 'materi_subbab_';
  static const String _keyLastReadData = 'materi_last_read_json';
  static const String _keyLastReadTitle = 'materi_last_read_title';
  static const String _keyLastReadSubject = 'materi_last_read_subject';
  static const String _keyLastActivityData = 'learning_last_activity_json';

  /// Notifier reaktif agar kartu "LANJUTKAN BELAJAR" di Dashboard langsung
  /// terupdate otomatis setiap kali siswa membuka materi/tugas baru atau menyelesaikannya.
  static final ValueNotifier<LastReadMateri?> lastReadNotifier =
      ValueNotifier<LastReadMateri?>(null);
  static final ValueNotifier<bool> lastReadCompletedNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<LastLearningActivity?> lastActivityNotifier =
      ValueNotifier<LastLearningActivity?>(null);

  /// Membuat key unik materi.
  /// Prioritas menggunakan ID Materi database agar kebal terhadap perubahan nama/judul.
  /// Jika ID bernilai null (misal offline/fallback), fallback ke subject_title.
  static String resolveKey({int? id, required String subject, required String title}) {
    if (id != null && id > 0) {
      return 'id_$id';
    }
    final cleanSubject = subject.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    final cleanTitle = title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    return '${cleanSubject}_$cleanTitle';
  }

  // =========================================================
  // 1. SUB-BAB TERAKHIR & MATERI TERAKHIR DIBACA
  // =========================================================

  static Future<void> saveLastSubBab({
    int? id,
    required String subject,
    required String title,
    String? guru,
    String? deskripsi,
    String? urlYoutube,
    String? fileMateri,
    String? fileUrl,
    required int subBabIndex,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final itemKey = resolveKey(id: id, subject: subject, title: title);
    await prefs.setInt('$_prefixLastSubBab$itemKey', subBabIndex);

    // Simpan objek LastRead lengkap dalam format JSON
    final lastRead = LastReadMateri(
      id: id,
      title: title,
      subject: subject,
      guru: guru,
      deskripsi: deskripsi,
      urlYoutube: urlYoutube,
      fileMateri: fileMateri,
      fileUrl: fileUrl,
      subBabIndex: subBabIndex,
      updatedAt: DateTime.now(),
    );
    await prefs.setString(_keyLastReadData, jsonEncode(lastRead.toJson()));

    // Tetap simpan string title & subject untuk backward-compatibility
    await prefs.setString(_keyLastReadTitle, title);
    await prefs.setString(_keyLastReadSubject, subject);

    final activity = LastLearningActivity.fromLastReadMateri(lastRead);
    await prefs.setString(_keyLastActivityData, jsonEncode(activity.toJson()));

    final completed = await isCompleted(id: id, subject: subject, title: title);
    lastReadCompletedNotifier.value = completed;
    lastReadNotifier.value = lastRead;
    lastActivityNotifier.value = activity;
  }

  /// Mencatat tugas yang terakhir dikunjungi siswa untuk kartu "LANJUTKAN BELAJAR".
  static Future<void> saveLastTugas({
    int? id,
    required String subject,
    required String title,
    String? deskripsi,
    String? taskType,
    String? deadline,
    String? timeRemainingTag,
    bool isSubmitted = false,
    String? score,
    String? footerNote,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final activity = LastLearningActivity(
      type: LearningActivityType.tugas,
      id: id,
      title: title,
      subject: subject,
      deskripsi: deskripsi,
      taskType: taskType,
      deadline: deadline,
      timeRemainingTag: timeRemainingTag,
      isSubmitted: isSubmitted,
      score: score,
      footerNote: footerNote,
      updatedAt: DateTime.now(),
    );
    await prefs.setString(_keyLastActivityData, jsonEncode(activity.toJson()));
    lastReadCompletedNotifier.value = isSubmitted;
    lastActivityNotifier.value = activity;
  }

  static Future<int> getLastSubBab({
    int? id,
    required String subject,
    required String title,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final itemKey = resolveKey(id: id, subject: subject, title: title);
    final val = prefs.getInt('$_prefixLastSubBab$itemKey');
    if (val != null) return val;

    // Fallback coba cek format kunci lama jika ada data sebelumnya
    final oldKey = resolveKey(subject: subject, title: title);
    return prefs.getInt('$_prefixLastSubBab$oldKey') ?? 0;
  }

  /// Mengambil data materi terakhir yang dibuka siswa (untuk Dashboard Siswa).
  static Future<LastReadMateri?> getLastRead() async {
    final prefs = await SharedPreferences.getInstance();
    LastReadMateri? resolved;
    final rawJson = prefs.getString(_keyLastReadData);
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is Map<String, dynamic>) {
          resolved = LastReadMateri.fromJson(decoded);
        }
      } catch (_) {}
    }

    // Fallback jika hanya ada data title & subject lama
    if (resolved == null) {
      final title = prefs.getString(_keyLastReadTitle);
      final subject = prefs.getString(_keyLastReadSubject);
      if (title != null && title.isNotEmpty) {
        resolved = LastReadMateri(
          title: title,
          subject: subject ?? 'Materi Pembelajaran',
          updatedAt: DateTime.now(),
        );
      }
    }

    if (resolved != null) {
      final completed = await isCompleted(
        id: resolved.id,
        subject: resolved.subject,
        title: resolved.title,
      );
      lastReadCompletedNotifier.value = completed;
    } else {
      lastReadCompletedNotifier.value = false;
    }
    lastReadNotifier.value = resolved;
    return resolved;
  }

  /// Mengambil aktivitas belajar terakhir yang dikunjungi siswa (materi atau tugas).
  static Future<LastLearningActivity?> getLastActivity() async {
    final prefs = await SharedPreferences.getInstance();
    LastLearningActivity? resolved;

    final rawActivity = prefs.getString(_keyLastActivityData);
    if (rawActivity != null && rawActivity.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawActivity);
        if (decoded is Map<String, dynamic>) {
          resolved = LastLearningActivity.fromJson(decoded);
        }
      } catch (_) {}
    }

    if (resolved == null) {
      final fallbackMateri = await getLastRead();
      if (fallbackMateri != null) {
        resolved = LastLearningActivity.fromLastReadMateri(fallbackMateri);
      }
    }

    if (resolved != null) {
      if (resolved.isTugas) {
        lastReadCompletedNotifier.value = resolved.isSubmitted;
      } else {
        lastReadCompletedNotifier.value = await isCompleted(
          id: resolved.id,
          subject: resolved.subject,
          title: resolved.title,
        );
      }
    } else {
      lastReadCompletedNotifier.value = false;
    }

    lastActivityNotifier.value = resolved;
    return resolved;
  }

  // =========================================================
  // 2. STATUS SELESAI (isCompleted)
  // =========================================================

  static Future<bool> isCompleted({
    int? id,
    required String subject,
    required String title,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final completedList = prefs.getStringList(_keyCompletedList) ?? <String>[];
    final itemKey = resolveKey(id: id, subject: subject, title: title);
    if (completedList.contains(itemKey)) return true;

    // Fallback cek kunci lama
    final oldKey = resolveKey(subject: subject, title: title);
    return completedList.contains(oldKey);
  }

  static Future<bool> toggleCompleted({
    int? id,
    required String subject,
    required String title,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final completedList =
        List<String>.from(prefs.getStringList(_keyCompletedList) ?? <String>[]);
    final itemKey = resolveKey(id: id, subject: subject, title: title);
    final oldKey = resolveKey(subject: subject, title: title);

    final bool newState;
    if (completedList.contains(itemKey) || completedList.contains(oldKey)) {
      completedList.remove(itemKey);
      completedList.remove(oldKey);
      newState = false;
    } else {
      completedList.add(itemKey);
      newState = true;
    }

    await prefs.setStringList(_keyCompletedList, completedList);
    final currentActivity = lastActivityNotifier.value;
    if (currentActivity != null && currentActivity.isMateri) {
      final lastKey = resolveKey(
        id: currentActivity.id,
        subject: currentActivity.subject,
        title: currentActivity.title,
      );
      if (lastKey == itemKey || lastKey == oldKey) {
        lastReadCompletedNotifier.value = newState;
      }
    }
    return newState;
  }

  static Future<List<String>> getCompletedKeys() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyCompletedList) ?? <String>[];
  }

  // =========================================================
  // 3. STATUS BOOKMARK (isBookmarked)
  // =========================================================

  static Future<bool> isBookmarked({
    int? id,
    required String subject,
    required String title,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final bookmarkedList =
        prefs.getStringList(_keyBookmarkedList) ?? <String>[];
    final itemKey = resolveKey(id: id, subject: subject, title: title);
    if (bookmarkedList.contains(itemKey)) return true;

    // Fallback cek kunci lama
    final oldKey = resolveKey(subject: subject, title: title);
    return bookmarkedList.contains(oldKey);
  }

  static Future<bool> toggleBookmark({
    int? id,
    required String subject,
    required String title,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final bookmarkedList = List<String>.from(
      prefs.getStringList(_keyBookmarkedList) ?? <String>[],
    );
    final itemKey = resolveKey(id: id, subject: subject, title: title);
    final oldKey = resolveKey(subject: subject, title: title);

    final bool newState;
    if (bookmarkedList.contains(itemKey) || bookmarkedList.contains(oldKey)) {
      bookmarkedList.remove(itemKey);
      bookmarkedList.remove(oldKey);
      newState = false;
    } else {
      bookmarkedList.add(itemKey);
      newState = true;
    }

    await prefs.setStringList(_keyBookmarkedList, bookmarkedList);
    return newState;
  }

  static Future<List<String>> getBookmarkedKeys() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyBookmarkedList) ?? <String>[];
  }

  /// Helper untuk mencocokkan key baik berbasis ID maupun title
  static String getMateriKey(String subject, String title, {int? id}) =>
      resolveKey(id: id, subject: subject, title: title);
}
