import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:learnpoint_mobile/core/services/device_download_service.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/models/schedule_model.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/providers/notification_provider.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/services/jadwal_service.dart';
import 'package:learnpoint_mobile/features/siswa/profile/providers/profile_provider.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/models/task_model.dart';
import 'package:learnpoint_mobile/features/siswa/profile/screens/akun_screen.dart';
import 'package:learnpoint_mobile/features/siswa/materi/screens/detail_materi_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/screens/detail_tugas_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/screens/detail_tugas_pilgan_screen.dart';
import 'package:learnpoint_mobile/features/siswa/mapel/screens/mapel_screen.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/screens/notifikasi_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/screens/tugas_screen.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/widgets/task_card_widget.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/widgets/hero_banner_widget.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/widgets/materi_dashboard_widget.dart';
import 'package:learnpoint_mobile/features/siswa/gamification/data/gacha_service.dart';
import 'package:learnpoint_mobile/features/siswa/gamification/screens/inventory_screen.dart';
import 'package:learnpoint_mobile/features/siswa/materi/data/materi_preferences_service.dart';
import 'package:learnpoint_mobile/features/siswa/materi/models/materi_model.dart';
import 'package:learnpoint_mobile/features/siswa/tugas/services/task_api_service.dart';

class SiswaDashboardScreen extends StatefulWidget {
  final VoidCallback? onNavigateToMapel;

  const SiswaDashboardScreen({super.key, this.onNavigateToMapel});

  @override
  State<SiswaDashboardScreen> createState() => _SiswaDashboardScreenState();
}

class _SiswaDashboardScreenState extends State<SiswaDashboardScreen> {
  final GlobalKey<MateriDashboardWidgetState> _materiWidgetKey =
      GlobalKey<MateriDashboardWidgetState>();
  LastLearningActivity? _lastActivity;

  // DATA TUGAS DARI API
  List<Map<String, dynamic>> _taskList = [];
  bool _isLoadingTasks = true;
  String? _taskError;
  bool _isBannerLoading = GachaService.activeBannerNotifier.value == null;

  // DATA JADWAL PELAJARAN DARI API
  StudentScheduleModel? _schedule;
  bool _isLoadingSchedule = true;
  bool _isDownloadingSchedule = false;
  String? _scheduleError;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (!mounted) return;
      context.read<ProfileProvider>().ensureLoaded();
    });

    _loadLastActivity();
    _loadDashboardTasks();
    _loadActiveBanner();
    _loadSchedule();
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      _refreshProviders(),
      _loadLastActivity(),
      _loadDashboardTasks(),
      _loadActiveBanner(),
      _loadSchedule(),
      if (_materiWidgetKey.currentState != null)
        _materiWidgetKey.currentState!.refresh(),
    ]);
  }

  Future<void> _refreshProviders() async {
    try {
      await context.read<ProfileProvider>().fetchProfile();
    } on ProviderNotFoundException {
      // Abaikan jika provider tidak tersedia pada tree widget.
    }
    if (!mounted) return;
    try {
      await context.read<NotificationProvider>().refreshUnreadCount();
    } on ProviderNotFoundException {
      // Abaikan jika provider tidak tersedia pada tree widget.
    }
  }

  Future<void> _loadActiveBanner() async {
    if (GachaService.activeBannerNotifier.value == null && mounted) {
      setState(() => _isBannerLoading = true);
    }

    try {
      await GachaService.fetchGachaStatus();
    } catch (_) {
      // Fallback ke banner default/lokal jika offline
    } finally {
      if (mounted && _isBannerLoading) {
        setState(() => _isBannerLoading = false);
      }
    }
  }

  Future<void> _loadLastActivity() async {
    final data = await MateriPreferencesService.getLastActivity();

    if (!mounted) return;

    setState(() {
      _lastActivity = data;
    });
  }

  Future<void> _loadDashboardTasks() async {
    setState(() {
      _isLoadingTasks = true;
      _taskError = null;
    });

    try {
      final result = await TaskApiService.getTasks();

      if (!mounted) return;

      final pendingTasks = result.where((task) {
        final submitted = task['is_submitted'];

        return !(submitted == true ||
            submitted == 1 ||
            submitted == '1' ||
            submitted?.toString().toLowerCase() == 'true');
      }).toList();

      pendingTasks.sort((a, b) {
        final dateA = DateTime.tryParse(a['deadline']?.toString() ?? '');
        final dateB = DateTime.tryParse(b['deadline']?.toString() ?? '');

        if (dateA == null) return 1;
        if (dateB == null) return -1;

        return dateA.compareTo(dateB);
      });

      setState(() {
        _taskList = pendingTasks.map((task) {
          final subject = task['mapel']?.toString() ?? 'Mata Pelajaran';
          final deadline = task['deadline']?.toString() ?? '';

          final colors = _getSubjectColors(subject);

          return {
            ...task,
            'id': task['id']?.toString() ?? '',
            'subject': subject,
            'subjectBg': colors['bg'],
            'subjectColor': colors['text'],
            'remaining': _getTaskRemaining(deadline),
            'remainingBg': const Color(0xFFFEE2E2),
            'remainingColor': const Color(0xFF9F1239),
            'title': task['judul']?.toString() ?? 'Tugas tanpa judul',
            'deadlineRaw': deadline,
            'deadline': _getTaskDeadlineText(deadline),
            'progressText': 'Belum dikumpulkan',
          };
        }).toList();

        _isLoadingTasks = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingTasks = false;
        _taskError = e.toString();
      });
    }
  }

  Map<String, Color> _getSubjectColors(String subject) {
    return {'bg': const Color(0xFFDBEAFE), 'text': const Color(0xFF1D4ED8)};
  }

  String _getTaskRemaining(String deadline) {
    final date = DateTime.tryParse(deadline);

    if (date == null) return 'Deadline tidak tersedia';

    final difference = date.toLocal().difference(DateTime.now());

    if (difference.isNegative) return 'Terlambat';
    if (difference.inDays >= 1) return 'Sisa ${difference.inDays} Hari';
    if (difference.inHours >= 1) return 'Sisa ${difference.inHours} Jam';
    if (difference.inMinutes >= 1) {
      return 'Sisa ${difference.inMinutes} Menit';
    }

    return 'Segera berakhir';
  }

  String _getTaskDeadlineText(String deadline) {
    final date = DateTime.tryParse(deadline);

    if (date == null) return 'Batas: Tidak tersedia';

    final localDate = date.toLocal();

    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');

    return 'Batas: ${localDate.day} ${months[localDate.month - 1]} '
        '${localDate.year}, $hour:$minute WIB';
  }

  void _showNotice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _openNotifications() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const NotificationScreen()));
  }

  void _openProfile() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AkunScreen()));
  }

  void _openTaskDetail(Map<String, dynamic> taskMap) {
    final taskType = (taskMap['tipe'] ?? 'upload')
        .toString()
        .toLowerCase()
        .trim();

    final isPilgan = taskType == 'pilihan_ganda' || taskType == 'pilgan';

    final taskModel = TaskModel(
      id: taskMap['id'].toString(),
      subject: taskMap['subject']?.toString() ?? 'Mata Pelajaran',
      title: taskMap['title']?.toString() ?? 'Tugas tanpa judul',
      description:
          taskMap['description']?.toString() ??
          taskMap['deskripsi']?.toString() ??
          '',
      deadline: (taskMap['deadline']?.toString() ?? '').replaceFirst(
        'Batas: ',
        '',
      ),
      timeRemainingTag: taskMap['remaining']?.toString() ?? '',
      subjectColor:
          taskMap['subjectColor'] as Color? ?? const Color(0xFF687995),
      accentBorderColor:
          taskMap['subjectColor'] as Color? ?? const Color(0xFF687995),
      icon: Icons.assignment_outlined,
      iconBgColor: taskMap['subjectBg'] as Color? ?? const Color(0xFFF0F4F9),
      isSubmitted: false,
      type: isPilgan ? 'pilihan_ganda' : 'upload',
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) {
          if (isPilgan) {
            return DetailTugasPilganScreen(task: taskModel);
          }

          return DetailTugasPage(task: taskModel);
        },
      ),
    );
  }

  Future<void> _loadSchedule() async {
    if (mounted) {
      setState(() {
        _isLoadingSchedule = true;
        _scheduleError = null;
      });
    }

    try {
      final schedule = await JadwalService.fetchStudentSchedule();
      if (!mounted) return;
      setState(() {
        _schedule = schedule;
        _isLoadingSchedule = false;
        _scheduleError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingSchedule = false;
        _scheduleError = e.toString();
      });
    }
  }

  Future<void> _downloadSchedule(String imageUrl, String kelasDisplay) async {
    if (_isDownloadingSchedule) return;

    setState(() => _isDownloadingSchedule = true);
    try {
      final result = await DeviceDownloadService.downloadImageToDevice(
        imageUrl: imageUrl,
        baseFileName: 'Jadwal_$kelasDisplay',
      );
      if (!mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Jadwal "${result.fileName}" tersimpan di ${result.locationLabel}.',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: const Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          action: result.canOpen
              ? SnackBarAction(
                  label: 'Buka',
                  textColor: Colors.white,
                  onPressed: () {
                    DeviceDownloadService.openSavedFile(result);
                  },
                )
              : null,
        ),
      );
    } on DeviceDownloadException catch (e) {
      if (!mounted) return;
      _showNotice(e.message);
    } catch (_) {
      if (!mounted) return;
      _showNotice('Gagal mengunduh jadwal pelajaran ke perangkat.');
    } finally {
      if (mounted) {
        setState(() => _isDownloadingSchedule = false);
      }
    }
  }

  void _showScheduleZoomDialog(String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                color: Colors.white,
                child: InteractiveViewer(
                  panEnabled: true,
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const SizedBox(
                        width: 240,
                        height: 240,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.broken_image_outlined,
                              size: 48,
                              color: Color(0xFF94A3B8),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Gagal memuat gambar jadwal',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: CircleAvatar(
                backgroundColor: Colors.black.withValues(alpha: 0.65),
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        color: const Color(0xFF2563EB),
        onRefresh: _handleRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header & Hero Area
            ListenableBuilder(
              listenable: Listenable.merge([
                GachaService.activeBannerNotifier,
                MateriPreferencesService.lastActivityNotifier,
                MateriPreferencesService.lastReadCompletedNotifier,
              ]),
              builder: (context, _) {
                final activeBanner = GachaService.activeBannerNotifier.value;
                final lastActivity =
                    MateriPreferencesService.lastActivityNotifier.value ??
                    _lastActivity;
                final isLastCompleted =
                    MateriPreferencesService.lastReadCompletedNotifier.value;
                final double continueProgress = lastActivity == null
                    ? 0.1
                    : (isLastCompleted ? 1.0 : 0.5);
                final String? typeLabel = lastActivity == null
                    ? null
                    : (lastActivity.isTugas ? 'TUGAS' : 'MATERI');

                return HeroBannerWidget(
                  profile: context.watch<ProfileProvider>().currentProfile,
                  activeBanner: activeBanner,
                  isBannerLoading: _isBannerLoading,
                  onNotificationTap: _openNotifications,
                  onProfileTap: _openProfile,
                  onBannerTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const Inventory(initialTab: 1),
                      ),
                    );
                  },
                  continueSubject: lastActivity?.subject,
                  continueTitle: lastActivity?.title,
                  continueTypeLabel: typeLabel,
                  continueProgress: continueProgress,
                  onContinueTap: () async {
                    if (lastActivity != null) {
                      if (lastActivity.isTugas &&
                          lastActivity.id != null &&
                          lastActivity.id! > 0) {
                        final rawType = (lastActivity.taskType ?? 'upload')
                            .toLowerCase()
                            .trim();
                        final isPilgan =
                            rawType == 'pilihan_ganda' || rawType == 'pilgan';
                        final taskModel = TaskModel(
                          id: lastActivity.id.toString(),
                          subject: lastActivity.subject,
                          title: lastActivity.title,
                          description: lastActivity.deskripsi ?? '',
                          deadline: (lastActivity.deadline ?? '')
                              .replaceFirst('Batas: ', ''),
                          timeRemainingTag: lastActivity.timeRemainingTag ?? '',
                          subjectColor: const Color(0xFF1D4ED8),
                          accentBorderColor: const Color(0xFF1D4ED8),
                          icon: Icons.assignment_outlined,
                          iconBgColor: const Color(0xFFDBEAFE),
                          isSubmitted: lastActivity.isSubmitted,
                          score: lastActivity.score,
                          footerNote: lastActivity.footerNote,
                          type: isPilgan ? 'pilihan_ganda' : 'upload',
                        );

                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => isPilgan
                                ? DetailTugasPilganScreen(task: taskModel)
                                : DetailTugasPage(task: taskModel),
                          ),
                        );
                        if (!mounted) return;
                        await Future.wait([
                          _loadLastActivity(),
                          _loadDashboardTasks(),
                        ]);
                        return;
                      }

                      if (lastActivity.isMateri) {
                        MateriItemModel? itemModel;

                        if (lastActivity.id != null) {
                          itemModel = MateriItemModel(
                            id: lastActivity.id!,
                            judul: lastActivity.title,
                            deskripsi: lastActivity.deskripsi,
                            urlYoutube: lastActivity.urlYoutube,
                            fileMateri: lastActivity.fileMateri,
                            fileUrl: lastActivity.fileUrl,
                            guru: lastActivity.guru,
                          );
                        }

                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DetailMateriPage(
                              title: lastActivity.title,
                              subject: lastActivity.subject,
                              duration: '15 Menit',
                              materiItem: itemModel,
                            ),
                          ),
                        );
                        if (!mounted) return;
                        await _loadLastActivity();
                        return;
                      }
                    }

                    if (widget.onNavigateToMapel != null) {
                      widget.onNavigateToMapel!();
                    } else {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const MapelScreen(),
                        ),
                      );
                      if (!mounted) return;
                      await _loadLastActivity();
                    }
                  },
                );
              },
            ),

            const SizedBox(height: 4),

            // 2. Section: Tugas Terbaru
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TaskCardWidget(
                tasks: _taskList,
                isLoading: _isLoadingTasks,
                error: _taskError,
                onRetry: _loadDashboardTasks,
                onSeeAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const TugasPage()),
                  );
                },
                onTapTask: _openTaskDetail,
              ),
            ),

            const SizedBox(height: 24),

            // 3. Section: Materi Baru Minggu Ini
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: MateriDashboardWidget(key: _materiWidgetKey),
            ),

            const SizedBox(height: 24),

            // 4. Section: Jadwal Pelajaran
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildJadwalPelajaranSection(),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
      ),
    );
  }

  // --- WIDGET: JADWAL PELAJARAN SECTION (TERHUBUNG KE API LARAVEL) ---
  Widget _buildJadwalPelajaranSection() {
    final profile = context.watch<ProfileProvider>().currentProfile;
    final rawKelas = _schedule?.namaKelas.trim().isNotEmpty == true
        ? _schedule!.namaKelas.trim()
        : (profile.gradeClass.trim().isNotEmpty &&
                profile.gradeClass.trim() != '-'
            ? profile.gradeClass.trim()
            : 'Kelas Anda');
    final kelasDisplay = rawKelas.toLowerCase().startsWith('kelas ')
        ? rawKelas
        : 'Kelas $rawKelas';
    final periodLabel = _schedule?.academicPeriodLabel ?? 'Semester Aktif';
    final imageUrl = _schedule?.resolvedJadwalUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                'Jadwal Pelajaran\n$kelasDisplay',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1E293B),
                  letterSpacing: -0.3,
                  height: 1.25,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                periodLabel,
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF1D4ED8),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Schedule Image Holder Card
        Container(
          height: 270,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFDBEAFE), Color(0xFFEFF6FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: _buildScheduleCardContent(
            imageUrl: imageUrl,
            kelasDisplay: kelasDisplay,
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleCardContent({
    required String? imageUrl,
    required String kelasDisplay,
  }) {
    if (_isLoadingSchedule && _schedule == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: Color(0xFF2563EB),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Memuat jadwal pelajaran...',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1D4ED8),
              ),
            ),
          ],
        ),
      );
    }

    if (_scheduleError != null && _schedule == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 46,
                color: Color(0xFF64748B),
              ),
              const SizedBox(height: 10),
              Text(
                'Gagal memuat jadwal pelajaran',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _scheduleError!,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _loadSchedule,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  'Coba Lagi',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (imageUrl == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                size: 52,
                color: Color(0xFF2563EB),
              ),
              const SizedBox(height: 10),
              Text(
                'Jadwal pelajaran belum tersedia',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1D4ED8),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Foto jadwal untuk $kelasDisplay belum diunggah oleh sekolah.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: () => _showScheduleZoomDialog(imageUrl),
          child: Image.network(
            imageUrl,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  color: Color(0xFF2563EB),
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.broken_image_outlined,
                        size: 50,
                        color: Color(0xFF2563EB),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Gambar jadwal tidak dapat dimuat',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1D4ED8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pastikan koneksi ke server LearnPoint aktif.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Bottom-Right Action Buttons
        Positioned(
          right: 12,
          bottom: 12,
          child: Row(
            children: [
              ElevatedButton.icon(
                onPressed: () => _showScheduleZoomDialog(imageUrl),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1E293B),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  textStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                icon: const Icon(Icons.search_rounded, size: 18),
                label: const Text('Perbesar'),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _isDownloadingSchedule
                    ? null
                    : () => _downloadSchedule(imageUrl, kelasDisplay),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFF93C5FD),
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  textStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                icon: _isDownloadingSchedule
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_rounded, size: 18),
                label: Text(_isDownloadingSchedule ? 'Mengunduh...' : 'Unduh'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}