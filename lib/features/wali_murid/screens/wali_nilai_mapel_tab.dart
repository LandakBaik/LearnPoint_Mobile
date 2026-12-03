import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/core/widgets/section_header.dart';
import 'package:learnpoint_mobile/features/wali_murid/widgets/wali_ui_helpers.dart';

class WaliNilaiMapelTab extends StatelessWidget {
  final Map<String, dynamic>? statistikData;
  final int? selectedPeriodId;
  final ValueChanged<int?> onSelectPeriod;
  final Future<void> Function() onRefresh;

  const WaliNilaiMapelTab({
    super.key,
    required this.statistikData,
    required this.selectedPeriodId,
    required this.onSelectPeriod,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final periods = statistikData?['available_periods'] is List
        ? (statistikData!['available_periods'] as List).whereType<Map>().toList()
        : <Map>[];
    final evaluasi = statistikData?['evaluasi'] is Map
        ? Map<String, dynamic>.from(statistikData!['evaluasi'] as Map)
        : <String, dynamic>{};
    final perMapel = evaluasi['per_mapel'] is List
        ? (evaluasi['per_mapel'] as List).whereType<Map>().toList()
        : <Map>[];

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: WaliColors.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          if (periods.isNotEmpty) ...[
            _buildPeriodSelector(periods),
            const SizedBox(height: 18),
          ],
          SectionHeader(
            title: 'Nilai per Mata Pelajaran',
            actionText: perMapel.isNotEmpty ? '${perMapel.length} Mapel' : '',
            actionColor: WaliColors.primary,
          ),
          const SizedBox(height: 12),
          if (perMapel.isEmpty)
            const WaliEmptyBox(
              icon: Icons.menu_book_outlined,
              title: 'Belum ada nilai mata pelajaran',
              subtitle:
                  'Belum ada data nilai mata pelajaran yang tercatat pada periode akademik ini.',
            )
          else
            ...perMapel.map((m) => _buildSubjectCard(m)),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector(List<Map> periods) {
    return WaliCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.calendar_month_rounded, size: 20, color: WaliColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                isExpanded: true,
                value: selectedPeriodId,
                borderRadius: BorderRadius.circular(14),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: WaliColors.textPrimary),
                hint: const Text(
                  'Pilih Periode Akademik',
                  style: TextStyle(fontSize: 13.5, color: WaliColors.textMuted),
                ),
                items: periods.map((p) {
                  final id = p['id'] is int
                      ? p['id'] as int
                      : int.tryParse(p['id']?.toString() ?? '0') ?? 0;
                  return DropdownMenuItem<int>(
                    value: id,
                    child: Text(
                      'TA ${p['tahun_ajaran']} — Semester ${p['semester']}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: WaliColors.textPrimary,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: onSelectPeriod,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(Map m) {
    final namaMapel = m['nama_mapel']?.toString() ?? m['mapel']?.toString() ?? '-';
    final rawAvg = m['rata_rata'] ?? m['nilai_akhir'];
    final avgNum = parseWaliScore(rawAvg);
    final rataAkhir = formatWaliScore(rawAvg);
    final tugas = formatWaliScore(m['rata_rata_tugas'] ?? m['tugas']);
    final kuis = formatWaliScore(m['rata_rata_quiz'] ?? m['quiz']);
    final ujian = formatWaliScore(m['rata_rata_ujian'] ?? m['ujian']);

    final scoreColor = waliScoreColor(avgNum);
    final scoreBg = waliScoreSoftBg(avgNum);
    final progress = avgNum != null ? (avgNum / 100).clamp(0.0, 1.0) : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: WaliCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    namaMapel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: WaliColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: scoreBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Rata-rata: $rataAkhir',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: scoreColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: WaliColors.surfaceMuted,
                valueColor: AlwaysStoppedAnimation<Color>(
                  avgNum == null ? WaliColors.border : scoreColor,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildScoreBox('Tugas', tugas)),
                const SizedBox(width: 8),
                Expanded(child: _buildScoreBox('Kuis', kuis)),
                const SizedBox(width: 8),
                Expanded(child: _buildScoreBox('Ujian', ujian)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
      decoration: BoxDecoration(
        color: WaliColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WaliColors.border),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: WaliColors.textSecondary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: WaliColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
