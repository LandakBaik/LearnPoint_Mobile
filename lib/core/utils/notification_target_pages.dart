import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:learnpoint_mobile/features/siswa/mapel/screens/detail_mapel_screen.dart';
import 'package:learnpoint_mobile/features/siswa/mapel/screens/mapel_screen.dart';
import 'package:learnpoint_mobile/features/siswa/materi/data/materi_service.dart';
import 'package:learnpoint_mobile/features/siswa/materi/models/materi_model.dart';
import 'package:learnpoint_mobile/features/siswa/materi/screens/detail_materi_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/models/task_model.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/screens/detail_tugas_pilgan_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/screens/detail_tugas_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/screens/tugas_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/services/task_api_service.dart';

/// Halaman perantara untuk memuat detail tugas dari notifikasi dan
/// langsung membukakan halaman detail tugas (Upload atau Pilihan Ganda).
class NotificationTugasTargetPage extends StatefulWidget {
  final int tugasId;

  const NotificationTugasTargetPage({super.key, required this.tugasId});

  @override
  State<NotificationTugasTargetPage> createState() =>
      _NotificationTugasTargetPageState();
}

class _NotificationTugasTargetPageState
    extends State<NotificationTugasTargetPage> {
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAndOpen();
  }

  Future<void> _loadAndOpen() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final raw = await TaskApiService.getTaskDetail(widget.tugasId.toString());
      if (!mounted) return;

      final taskInfo =
          raw['tugas'] is Map ? Map<String, dynamic>.from(raw['tugas'] as Map) : raw;
      final taskType = (taskInfo['tipe'] ?? 'upload').toString().toLowerCase().trim();
      final isPilgan = taskType == 'pilihan_ganda' || taskType == 'pilgan';
      final submission = raw['submission'] ?? taskInfo['submission'];
      final isSubmitted = submission is Map && submission.isNotEmpty;

      final taskModel = TaskModel(
        id: (taskInfo['id'] ?? widget.tugasId).toString(),
        subject: (taskInfo['mapel'] ?? 'Mata Pelajaran').toString(),
        title: (taskInfo['judul'] ?? 'Tugas Pembelajaran').toString(),
        description: (taskInfo['deskripsi'] ?? '').toString(),
        deadline: (taskInfo['deadline'] ?? '').toString(),
        timeRemainingTag: isSubmitted ? 'Sudah dikumpulkan' : 'Tugas aktif',
        subjectColor: const Color(0xFF1D4ED8),
        accentBorderColor: const Color(0xFF1D4ED8),
        icon: Icons.assignment_outlined,
        iconBgColor: const Color(0xFFDBEAFE),
        isSubmitted: isSubmitted,
        score: isSubmitted ? submission['nilai']?.toString() : null,
        type: isPilgan ? 'pilihan_ganda' : 'upload',
      );

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => isPilgan
              ? DetailTugasPilganScreen(task: taskModel)
              : DetailTugasPage(task: taskModel),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _NotificationTargetShell(
      title: 'Membuka Tugas',
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      onRetry: _loadAndOpen,
      fallbackLabel: 'Lihat Daftar Tugas',
      onFallback: () {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const TugasPage()),
        );
      },
    );
  }
}

/// Halaman perantara untuk memuat materi dari notifikasi dan
/// langsung membukakan [DetailMateriPage] (atau [DetailMapelScreen] bila hanya ada mapelId).
class NotificationMateriTargetPage extends StatefulWidget {
  final int? mapelId;
  final int? materiId;

  const NotificationMateriTargetPage({
    super.key,
    this.mapelId,
    this.materiId,
  });

  @override
  State<NotificationMateriTargetPage> createState() =>
      _NotificationMateriTargetPageState();
}

class _NotificationMateriTargetPageState
    extends State<NotificationMateriTargetPage> {
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAndOpen();
  }

  Future<void> _loadAndOpen() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      MapelDetailModel? targetDetail;
      MateriItemModel? targetMateri;

      if (widget.mapelId != null) {
        final detail = await MateriService.fetchDetailMapelSiswa(widget.mapelId!);
        targetDetail = detail;
        targetMateri = _findMateri(detail.materis, widget.materiId);
      } else if (widget.materiId != null) {
        final mapels = await MateriService.fetchDaftarMapelSiswa();
        for (final mapel in mapels) {
          if (mapel.id == null) continue;
          final detail = await MateriService.fetchDetailMapelSiswa(mapel.id!);
          final match = _findMateri(detail.materis, widget.materiId);
          if (match != null) {
            targetDetail = detail;
            targetMateri = match;
            break;
          }
        }
      }

      if (!mounted) return;

      if (targetMateri != null && targetDetail != null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => DetailMateriPage(
              title: targetMateri!.judul,
              subject: targetDetail!.namaMapel,
              duration: 'Materi Pembelajaran',
              materiItem: targetMateri,
            ),
          ),
        );
        return;
      }

      if (targetDetail != null) {
        final styleSubject = MateriModel.fromJson({
          'id': targetDetail.id,
          'nama_mapel': targetDetail.namaMapel,
          'total_materi': targetDetail.materis.length,
        });
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => DetailMapelScreen(subject: styleSubject),
          ),
        );
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const MapelScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('MateriException', '').replaceAll(':', '').trim();
      });
    }
  }

  MateriItemModel? _findMateri(List<MateriItemModel> materis, int? materiId) {
    if (materiId == null) return null;
    for (final m in materis) {
      if (m.id == materiId || m.idGrubMateri == materiId.toString()) {
        return m;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return _NotificationTargetShell(
      title: 'Membuka Materi',
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      onRetry: _loadAndOpen,
      fallbackLabel: 'Lihat Mata Pelajaran',
      onFallback: () {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const MapelScreen()),
        );
      },
    );
  }
}

class _NotificationTargetShell extends StatelessWidget {
  final String title;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final String fallbackLabel;
  final VoidCallback onFallback;

  const _NotificationTargetShell({
    required this.title,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.fallbackLabel,
    required this.onFallback,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Center(
        child: isLoading
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: Color(0xFF2563EB)),
                  const SizedBox(height: 14),
                  Text(
                    'Memuat konten...',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              )
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 46,
                      color: Color(0xFFEF4444),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      errorMessage?.isNotEmpty == true
                          ? errorMessage!
                          : 'Gagal membuka konten notifikasi.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        ElevatedButton(
                          onPressed: onRetry,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Coba Lagi'),
                        ),
                        OutlinedButton(
                          onPressed: onFallback,
                          child: Text(fallbackLabel),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
