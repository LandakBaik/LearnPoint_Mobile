import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/core/widgets/section_header.dart';
import 'package:learnpoint_mobile/features/wali_murid/widgets/wali_ui_helpers.dart';

class WaliRingkasanTab extends StatelessWidget {
  final Map<String, dynamic>? dashboardData;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenNilaiMapel;

  const WaliRingkasanTab({
    super.key,
    required this.dashboardData,
    required this.onRefresh,
    required this.onOpenNilaiMapel,
  });

  @override
  Widget build(BuildContext context) {
    final siswa = dashboardData?['siswa'] is Map
        ? Map<String, dynamic>.from(dashboardData!['siswa'] as Map)
        : <String, dynamic>{};
    final kelas = siswa['kelas'] is Map
        ? Map<String, dynamic>.from(siswa['kelas'] as Map)
        : null;
    final akademik = dashboardData?['akademik'] is Map
        ? Map<String, dynamic>.from(dashboardData!['akademik'] as Map)
        : null;
    final evaluasi = dashboardData?['evaluasi'] is Map
        ? Map<String, dynamic>.from(dashboardData!['evaluasi'] as Map)
        : <String, dynamic>{};
    final nilaiTerbaru = dashboardData?['nilai_terbaru'] is List
        ? (dashboardData!['nilai_terbaru'] as List).whereType<Map>().toList()
        : <Map>[];

    final namaSiswa = siswa['nama_siswa']?.toString() ?? '-';
    final nis = siswa['nis']?.toString() ?? '-';
    final namaKelas = kelas?['nama_kelas']?.toString();
    final waliKelas = kelas?['wali_kelas']?.toString();

    final overallNum = parseWaliScore(evaluasi['rata_rata_keseluruhan']);
    final rataKeseluruhan = formatWaliScore(evaluasi['rata_rata_keseluruhan']);
    final rataTugas = formatWaliScore(evaluasi['rata_rata_tugas']);
    final rataQuiz = formatWaliScore(evaluasi['rata_rata_quiz']);
    final rataUjian = formatWaliScore(evaluasi['rata_rata_ujian']);

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: WaliColors.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          _buildStudentIdentityCard(
            namaSiswa: namaSiswa,
            nis: nis,
            namaKelas: namaKelas,
            waliKelas: waliKelas,
            akademik: akademik,
          ),
          const SizedBox(height: 16),
          _buildSummaryHeroCard(
            overallNum: overallNum,
            rataKeseluruhan: rataKeseluruhan,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildComponentCard(
                  label: 'Tugas',
                  value: rataTugas,
                  icon: Icons.assignment_rounded,
                  color: WaliColors.tugasAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildComponentCard(
                  label: 'Kuis',
                  value: rataQuiz,
                  icon: Icons.quiz_rounded,
                  color: WaliColors.kuisAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildComponentCard(
                  label: 'Ujian',
                  value: rataUjian,
                  icon: Icons.fact_check_rounded,
                  color: WaliColors.ujianAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Nilai Terbaru',
            actionText: 'Lihat Mapel',
            onActionTap: onOpenNilaiMapel,
          ),
          const SizedBox(height: 12),
          if (nilaiTerbaru.isEmpty)
            const WaliEmptyBox(
              icon: Icons.assignment_outlined,
              title: 'Belum ada nilai terbaru',
              subtitle:
                  'Nilai tugas, kuis, atau ujian anak akan muncul di sini setelah dinilai oleh guru.',
            )
          else
            ...nilaiTerbaru.map((item) => _buildLatestScoreItem(item)),
        ],
      ),
    );
  }

  Widget _buildStudentIdentityCard({
    required String namaSiswa,
    required String nis,
    required String? namaKelas,
    required String? waliKelas,
    required Map<String, dynamic>? akademik,
  }) {
    return WaliCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: WaliColors.primarySoft,
                child: Text(
                  waliInitials(namaSiswa),
                  style: const TextStyle(
                    color: WaliColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      namaSiswa,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: WaliColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${namaKelas != null ? 'Kelas $namaKelas' : 'Belum ada kelas'} • NIS $nis',
                      style: const TextStyle(
                        fontSize: 13,
                        color: WaliColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if ((waliKelas != null && waliKelas.isNotEmpty) || akademik != null) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: WaliColors.border),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (akademik != null)
                  _buildMetaBadge(
                    Icons.calendar_today_rounded,
                    'TA ${akademik['tahun_ajaran']} (${akademik['semester']})',
                  ),
                if (waliKelas != null && waliKelas.isNotEmpty)
                  _buildMetaBadge(
                    Icons.person_outline_rounded,
                    'Wali Kelas: $waliKelas',
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetaBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: WaliColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WaliColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: WaliColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: WaliColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryHeroCard({
    required double? overallNum,
    required String rataKeseluruhan,
  }) {
    final hasData = overallNum != null && overallNum > 0;
    final category = waliScoreCategory(overallNum);
    final badgeColor = waliScoreColor(overallNum);
    final progress = hasData ? (overallNum / 100).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [WaliColors.primaryBlue, WaliColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 9,
                    backgroundColor: Colors.white24,
                    color: Colors.white,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      rataKeseluruhan,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'RATA-RATA',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pencapaian Belajar Anak',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: hasData
                        ? badgeColor.withValues(alpha: 0.25)
                        : Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: hasData
                          ? badgeColor.withValues(alpha: 0.75)
                          : Colors.white30,
                    ),
                  ),
                  child: Text(
                    category,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Dihitung dari nilai tugas, kuis, dan ujian yang sudah dinilai.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComponentCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return WaliCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: WaliColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              color: WaliColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLatestScoreItem(Map item) {
    final rawJenis = item['jenis']?.toString().toLowerCase() ?? 'nilai';
    final jenisMeta = _jenisMeta(rawJenis);
    final scoreNum = parseWaliScore(item['nilai']);
    final scoreText = formatWaliScore(item['nilai']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: WaliCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: jenisMeta.$3,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(jenisMeta.$4, size: 20, color: jenisMeta.$2),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${jenisMeta.$1} • ${item['mapel'] ?? '-'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: jenisMeta.$2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item['judul']?.toString() ?? '-',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: WaliColors.textPrimary,
                    ),
                  ),
                  if (item['tanggal'] != null && item['tanggal'].toString().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item['tanggal'].toString(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: WaliColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              constraints: const BoxConstraints(minWidth: 50),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: waliScoreSoftBg(scoreNum),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                scoreText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: waliScoreColor(scoreNum),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, Color, Color, IconData) _jenisMeta(String raw) {
    switch (raw) {
      case 'tugas':
        return ('Tugas', WaliColors.tugasAccent, WaliColors.tugasBg, Icons.assignment_rounded);
      case 'kuis':
      case 'quiz':
        return ('Kuis', WaliColors.kuisAccent, WaliColors.kuisBg, Icons.quiz_rounded);
      case 'ujian':
        return ('Ujian', WaliColors.ujianAccent, WaliColors.ujianBg, Icons.fact_check_rounded);
      default:
        return ('Nilai', WaliColors.primary, WaliColors.primarySoft, Icons.grade_rounded);
    }
  }
}
