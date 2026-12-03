class UserModel {
  final int id;
  final String name;
  final String username;
  final String email;
  final String role;
  final String status;
  final SiswaData? siswa;
  final GuruData? guru;
  final WaliMuridData? waliMurid;

  UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.role,
    this.status = 'aktif',
    this.siswa,
    this.guru,
    this.waliMurid,
  });

  bool get isSiswa => role.toLowerCase() == 'siswa';
  bool get isWaliMurid => role.toLowerCase() == 'wali_murid';
  bool get isGuru => role.toLowerCase() == 'guru';
  bool get isAdmin => role.toLowerCase() == 'operator' || role.toLowerCase() == 'admin';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? 'siswa',
      status: json['status'] ?? 'aktif',
      siswa: json['siswa'] != null && json['siswa'] is Map<String, dynamic>
          ? SiswaData.fromJson(json['siswa'] as Map<String, dynamic>)
          : null,
      guru: json['guru'] != null && json['guru'] is Map<String, dynamic>
          ? GuruData.fromJson(json['guru'] as Map<String, dynamic>)
          : null,
      waliMurid: json['wali_murid'] != null && json['wali_murid'] is Map<String, dynamic>
          ? WaliMuridData.fromJson(json['wali_murid'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'username': username,
      'email': email,
      'role': role,
      'status': status,
      if (siswa != null) 'siswa': siswa!.toJson(),
      if (guru != null) 'guru': guru!.toJson(),
      if (waliMurid != null) 'wali_murid': waliMurid!.toJson(),
    };
  }
}

class SiswaData {
  final int id;
  final String? nis;
  final String? nisn;
  final String? namaSiswa;
  final String? alamat;
  final String? tanggalLahir;
  final String? jenisKelamin;
  final String? waliMurid;
  final String? nohpWali;
  final String? namaKelas;

  SiswaData({
    required this.id,
    this.nis,
    this.nisn,
    this.namaSiswa,
    this.alamat,
    this.tanggalLahir,
    this.jenisKelamin,
    this.waliMurid,
    this.nohpWali,
    this.namaKelas,
  });

  factory SiswaData.fromJson(Map<String, dynamic> json) {
    String? resolvedKelas;
    if (json['kelas'] != null && json['kelas'] is Map<String, dynamic>) {
      resolvedKelas = json['kelas']['nama_kelas']?.toString();
    }

    final rawWali = json['wali_murid'];
    final Map<String, dynamic>? waliMap =
        rawWali is Map ? Map<String, dynamic>.from(rawWali) : null;
    final String? resolvedWaliNama = waliMap != null
        ? waliMap['nama']?.toString()
        : (rawWali?.toString() ?? json['nama_ayah']?.toString());
    final String? resolvedWaliHp = json['nohp_wali']?.toString() ??
        waliMap?['nomor_hp']?.toString() ??
        json['no_telp_ortu']?.toString();

    return SiswaData(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      nis: json['nis']?.toString(),
      nisn: json['nisn']?.toString(),
      namaSiswa: json['nama_siswa'] ?? json['nama'],
      alamat: json['alamat'],
      tanggalLahir: json['tanggal_lahir'],
      jenisKelamin: json['jenis_kelamin'] ?? json['jenisKelamin'],
      waliMurid: resolvedWaliNama,
      nohpWali: resolvedWaliHp,
      namaKelas: resolvedKelas ?? json['nama_kelas'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nis': nis,
      'nisn': nisn,
      'nama_siswa': namaSiswa,
      'alamat': alamat,
      'tanggal_lahir': tanggalLahir,
      'jenis_kelamin': jenisKelamin,
      'wali_murid': waliMurid,
      'nohp_wali': nohpWali,
      'nama_kelas': namaKelas,
    };
  }
}

class GuruData {
  final int id;
  final String? nuptk;
  final String? nip;
  final String? nama;
  final String? nohp;

  GuruData({
    required this.id,
    this.nuptk,
    this.nip,
    this.nama,
    this.nohp,
  });

  factory GuruData.fromJson(Map<String, dynamic> json) {
    return GuruData(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      nuptk: json['nuptk']?.toString(),
      nip: json['nip']?.toString(),
      nama: json['nama'] ?? json['nama_guru'],
      nohp: json['nohp']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nuptk': nuptk,
      'nip': nip,
      'nama': nama,
      'nohp': nohp,
    };
  }
}

class AnakSummaryData {
  final int id;
  final String namaSiswa;
  final String? nis;
  final String status;
  final String? namaKelas;

  AnakSummaryData({
    required this.id,
    required this.namaSiswa,
    this.nis,
    this.status = 'aktif',
    this.namaKelas,
  });

  factory AnakSummaryData.fromJson(Map<String, dynamic> json) {
    String? kelasNama = json['nama_kelas']?.toString();
    if (kelasNama == null && json['kelas'] is Map<String, dynamic>) {
      kelasNama = (json['kelas'] as Map<String, dynamic>)['nama_kelas']?.toString();
    }
    return AnakSummaryData(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      namaSiswa: json['nama_siswa']?.toString() ?? '-',
      nis: json['nis']?.toString(),
      status: json['status']?.toString() ?? 'aktif',
      namaKelas: kelasNama,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama_siswa': namaSiswa,
        'nis': nis,
        'status': status,
        'nama_kelas': namaKelas,
      };
}

class WaliMuridData {
  final int id;
  final String nama;
  final String? nomorHp;
  final int siswasCount;
  final List<AnakSummaryData> anak;

  WaliMuridData({
    required this.id,
    required this.nama,
    this.nomorHp,
    this.siswasCount = 0,
    this.anak = const [],
  });

  factory WaliMuridData.fromJson(Map<String, dynamic> json) {
    final rawAnak = json['anak'] is List ? json['anak'] as List : const [];
    return WaliMuridData(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      nama: json['nama']?.toString() ?? '',
      nomorHp: json['nomor_hp']?.toString(),
      siswasCount: json['siswas_count'] is int
          ? json['siswas_count']
          : int.tryParse(json['siswas_count']?.toString() ?? '') ?? rawAnak.length,
      anak: rawAnak
          .whereType<Map>()
          .map((e) => AnakSummaryData.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'nomor_hp': nomorHp,
        'siswas_count': siswasCount,
        'anak': anak.map((e) => e.toJson()).toList(),
      };
}

class AuthResponse {
  final bool success;
  final String message;
  final String? token;
  final UserModel? user;
  final Map<String, dynamic>? errors;

  AuthResponse({
    required this.success,
    required this.message,
    this.token,
    this.user,
    this.errors,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    UserModel? parsedUser;
    String? token;

    if (json['data'] != null && json['data'] is Map<String, dynamic>) {
      final data = json['data'] as Map<String, dynamic>;
      token = data['token']?.toString();
      if (data['user'] != null && data['user'] is Map<String, dynamic>) {
        parsedUser = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      }
    }

    return AuthResponse(
      success: json['success'] == true,
      message: json['message'] ?? '',
      token: token,
      user: parsedUser,
      errors: json['errors'] is Map<String, dynamic> ? json['errors'] : null,
    );
  }
}

