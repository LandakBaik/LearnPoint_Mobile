import 'package:learnpoint_mobile/core/config/api_config.dart';

class ScheduleItemModel {
  final String day;
  final String time;
  final String duration;
  final String subject;
  final String room;
  final String teacher;
  final bool isToday;

  const ScheduleItemModel({
    required this.day,
    required this.time,
    required this.duration,
    required this.subject,
    required this.room,
    required this.teacher,
    this.isToday = false,
  });
}

class ScheduleSubjectModel {
  final int pengampuKelasId;
  final int? mapelId;
  final String mapel;
  final String? tipeMapel;
  final String guru;
  final String? nip;

  const ScheduleSubjectModel({
    required this.pengampuKelasId,
    this.mapelId,
    required this.mapel,
    this.tipeMapel,
    required this.guru,
    this.nip,
  });

  factory ScheduleSubjectModel.fromJson(Map<String, dynamic> json) {
    return ScheduleSubjectModel(
      pengampuKelasId: _parseInt(json['pengampu_kelas_id']),
      mapelId: json['mapel_id'] == null ? null : _parseInt(json['mapel_id']),
      mapel: (json['mapel'] ?? '-').toString(),
      tipeMapel: json['tipe_mapel']?.toString(),
      guru: (json['guru'] ?? '-').toString(),
      nip: json['nip']?.toString(),
    );
  }
}

class StudentScheduleModel {
  final int? kelasId;
  final String namaKelas;
  final String? tingkatan;
  final String? waliKelas;
  final String tahunAjaran;
  final String semester;
  final String? jadwalUrl;
  final String? jadwalFile;
  final List<ScheduleSubjectModel> mataPelajaran;

  const StudentScheduleModel({
    this.kelasId,
    required this.namaKelas,
    this.tingkatan,
    this.waliKelas,
    required this.tahunAjaran,
    required this.semester,
    this.jadwalUrl,
    this.jadwalFile,
    this.mataPelajaran = const [],
  });

  /// URL foto jadwal yang sudah disesuaikan dengan host/port [ApiConfig.baseUrl].
  String? get resolvedJadwalUrl {
    final rawUrl = jadwalUrl?.trim();
    if (rawUrl != null && rawUrl.isNotEmpty) {
      final resolved = ApiConfig.publicAssetUrl(rawUrl);
      if (resolved.isNotEmpty) return resolved;
    }

    final rawFile = jadwalFile?.trim();
    if (rawFile != null && rawFile.isNotEmpty) {
      final normalized =
          rawFile.startsWith('storage/') ? rawFile : 'storage/$rawFile';
      final resolved = ApiConfig.publicAssetUrl(normalized);
      if (resolved.isNotEmpty) return resolved;
    }

    return null;
  }

  bool get hasScheduleImage => resolvedJadwalUrl != null;

  String get academicPeriodLabel {
    final parts = <String>[];
    if (semester.trim().isNotEmpty) {
      parts.add('Sem. ${semester.trim()}');
    }
    if (tahunAjaran.trim().isNotEmpty) {
      parts.add(tahunAjaran.trim());
    }
    return parts.isEmpty ? 'Semester Aktif' : parts.join(' ');
  }

  factory StudentScheduleModel.fromJson(Map<String, dynamic> json) {
    final kelas = json['kelas'] is Map
        ? Map<String, dynamic>.from(json['kelas'] as Map)
        : const <String, dynamic>{};
    final akademik = json['akademik'] is Map
        ? Map<String, dynamic>.from(json['akademik'] as Map)
        : const <String, dynamic>{};
    final rawSubjects = json['mata_pelajaran'];

    return StudentScheduleModel(
      kelasId: kelas['id'] == null ? null : _parseInt(kelas['id']),
      namaKelas: (kelas['nama_kelas'] ?? '').toString().trim(),
      tingkatan: kelas['tingkatan']?.toString(),
      waliKelas: kelas['wali_kelas']?.toString(),
      tahunAjaran: (akademik['tahun_ajaran'] ?? '').toString().trim(),
      semester: (akademik['semester'] ?? '').toString().trim(),
      jadwalUrl: json['jadwal_url']?.toString(),
      jadwalFile: json['jadwal_file']?.toString(),
      mataPelajaran: rawSubjects is List
          ? rawSubjects
              .whereType<Map>()
              .map(
                (item) => ScheduleSubjectModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const [],
    );
  }
}

int _parseInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
