import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/services/quiz_api_service.dart';
import 'package:learnpoint_mobile/features/siswa/quiz/widgets/quiz_play/quiz_play_colors.dart';

/// Halaman pembahasan hasil pengerjaan level / petualangan kuis
/// (menampilkan nilai, bintang, durasi, serta evaluasi per soal & kunci jawaban).
class QuizResultReviewScreen extends StatefulWidget {
  final int quizId;
  final String? arc;
  final int? levelNum;
  final int? step;
  final String title;

  const QuizResultReviewScreen({
    super.key,
    required this.quizId,
    this.arc,
    this.levelNum,
    this.step,
    this.title = 'Hasil & Pembahasan',
  });

  @override
  State<QuizResultReviewScreen> createState() => _QuizResultReviewScreenState();
}

class _QuizResultReviewScreenState extends State<QuizResultReviewScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  QuizResultReviewData? _data;

  @override
  void initState() {
    super.initState();
    _loadResult();
  }

  Future<void> _loadResult() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final result = await QuizApiService.fetchQuizLevelResult(
        quizId: widget.quizId,
        arc: widget.arc,
        levelNum: widget.levelNum,
        step: widget.step,
      );
      if (!mounted) return;
      setState(() {
        _data = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  String _formatDuration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = safe ~/ 60;
    final secs = safe % 60;
    if (mins > 0) return '${mins}m ${secs}d';
    return '${secs}d';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: QuizPlayColors.bgBottom,
      appBar: AppBar(
        backgroundColor: QuizPlayColors.bgTop,
        foregroundColor: QuizPlayColors.creamGold,
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [QuizPlayColors.bgTop, QuizPlayColors.bgBottom],
          ),
        ),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: QuizPlayColors.creamGold),
      );
    }

    if (_errorMessage != null || _data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: QuizPlayColors.creamGold,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage ?? 'Gagal memuat pembahasan kuis.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadResult,
                style: ElevatedButton.styleFrom(
                  backgroundColor: QuizPlayColors.terracotta,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final data = _data!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _buildSummaryCard(data),
        const SizedBox(height: 18),
        const Text(
          'Pembahasan Soal',
          style: TextStyle(
            color: QuizPlayColors.creamGold,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        ...List.generate(
          data.detailSoals.length,
          (i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildQuestionCard(i + 1, data.detailSoals[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(QuizResultReviewData data) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: QuizPlayColors.parchmentBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: QuizPlayColors.inkOutline, width: 2.2),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) {
              final active = i < data.bintang;
              return Icon(
                Icons.star_rounded,
                size: i == 1 ? 42 : 32,
                color: active
                    ? const Color(0xFFEAB308)
                    : const Color(0xFFCBD5E1),
              );
            }),
          ),
          const SizedBox(height: 8),
          Text(
            data.judul,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: QuizPlayColors.darkText,
            ),
          ),
          if (data.mapel != null && data.mapel!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              data.mapel!,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: QuizPlayColors.darkText.withValues(alpha: 0.72),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _statChip('Nilai', '${data.nilai.round()}%'),
              _statChip('Benar', '${data.totalBenar}/${data.totalSoal}'),
              _statChip('Waktu', _formatDuration(data.durasiDetik)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statChip(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: QuizPlayColors.darkText,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: QuizPlayColors.darkText.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionCard(int number, QuizResultQuestionDetail soal) {
    final badgeColor = soal.isBenar
        ? const Color(0xFF16A34A)
        : const Color(0xFFDC2626);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: QuizPlayColors.optionCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.65),
          width: 1.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  soal.isBenar ? 'Soal $number • Benar' : 'Soal $number • Salah',
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              if (soal.powerNama != null && soal.powerNama!.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: QuizPlayColors.creamGold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    soal.powerNama!,
                    style: const TextStyle(
                      color: QuizPlayColors.creamGold,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            soal.pertanyaan,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          ...soal.pilihan.entries.map((entry) {
            final key = entry.key;
            final isKunci = soal.kunciJawaban == key;
            final isDipilih = soal.jawabanDipilih == key;

            Color borderColor = Colors.white.withValues(alpha: 0.14);
            Color bgColor = Colors.white.withValues(alpha: 0.04);
            if (isKunci) {
              borderColor = const Color(0xFF22C55E);
              bgColor = const Color(0xFF16A34A).withValues(alpha: 0.2);
            } else if (isDipilih && !soal.isBenar) {
              borderColor = const Color(0xFFEF4444);
              bgColor = const Color(0xFFDC2626).withValues(alpha: 0.2);
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Text(
                    '${key.toUpperCase()}. ',
                    style: const TextStyle(
                      color: QuizPlayColors.creamGold,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      entry.value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (isKunci)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF4ADE80),
                      size: 18,
                    )
                  else if (isDipilih)
                    const Icon(
                      Icons.cancel_rounded,
                      color: Color(0xFFF87171),
                      size: 18,
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
