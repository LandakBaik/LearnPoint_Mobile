import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:learnpoint_mobile/core/widgets/bottom_nav_bar.dart';
import 'package:learnpoint_mobile/features/auth/data/auth_service.dart';
import 'package:learnpoint_mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:learnpoint_mobile/features/siswa/profile/providers/profile_provider.dart';
import 'package:learnpoint_mobile/features/wali_murid/screens/wali_akun_tab.dart';
import 'package:learnpoint_mobile/features/wali_murid/screens/wali_nilai_mapel_tab.dart';
import 'package:learnpoint_mobile/features/wali_murid/screens/wali_ringkasan_tab.dart';
import 'package:learnpoint_mobile/features/wali_murid/services/wali_murid_api_service.dart';
import 'package:learnpoint_mobile/features/wali_murid/widgets/wali_ui_helpers.dart';
import 'package:learnpoint_mobile/shared/models/user_model.dart';

class WaliMuridMainShell extends StatefulWidget {
  final UserModel? initialUser;

  const WaliMuridMainShell({super.key, this.initialUser});

  @override
  State<WaliMuridMainShell> createState() => _WaliMuridMainShellState();
}

class _WaliMuridMainShellState extends State<WaliMuridMainShell> {
  int _currentTab = 0;
  bool _isLoading = true;
  String? _errorMessage;

  List<AnakSummaryData> _anakList = [];
  int? _selectedSiswaId;
  int? _selectedPeriodId;

  Map<String, dynamic>? _dashboardData;
  Map<String, dynamic>? _statistikData;

  @override
  void initState() {
    super.initState();
    final initialAnak = (widget.initialUser?.waliMurid?.anak ?? const [])
        .where((a) => a.status.toLowerCase() == 'aktif')
        .toList();
    if (initialAnak.isNotEmpty) {
      _anakList = initialAnak;
      _selectedSiswaId = initialAnak.first.id;
    }
    _loadData();
  }

  Future<void> _loadData({int? siswaId, int? periodId}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final targetSiswaId = siswaId ?? _selectedSiswaId;
    try {
      final results = await Future.wait([
        WaliMuridApiService.fetchDashboard(siswaId: targetSiswaId),
        WaliMuridApiService.fetchStatistik(
          siswaId: targetSiswaId,
          academicPeriodId: periodId,
        ),
      ]);

      final dash = results[0];
      final stat = results[1];

      final rawAnakList = dash['anak_list'] is List ? dash['anak_list'] as List : const [];
      final parsedAnak = rawAnakList
          .whereType<Map>()
          .map((e) => AnakSummaryData.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final activeSiswa = dash['siswa'] is Map ? dash['siswa'] as Map : null;
      final activePeriod = stat['academic_period'] is Map
          ? stat['academic_period'] as Map
          : null;

      if (!mounted) return;
      setState(() {
        _dashboardData = dash;
        _statistikData = stat;
        if (parsedAnak.isNotEmpty) {
          _anakList = parsedAnak;
        }
        _selectedSiswaId = activeSiswa?['id'] is int
            ? activeSiswa!['id'] as int
            : int.tryParse(activeSiswa?['id']?.toString() ?? '') ?? targetSiswaId;
        _selectedPeriodId = activePeriod?['id'] is int
            ? activePeriod!['id'] as int
            : int.tryParse(activePeriod?['id']?.toString() ?? '');
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _onSelectChild(int siswaId) async {
    if (siswaId == _selectedSiswaId && !_isLoading) return;
    _selectedSiswaId = siswaId;
    _selectedPeriodId = null;
    await _loadData(siswaId: siswaId);
  }

  Future<void> _onSelectPeriod(int? periodId) async {
    if (periodId == null || periodId == _selectedPeriodId) return;
    _selectedPeriodId = periodId;
    await _loadData(siswaId: _selectedSiswaId, periodId: periodId);
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Keluar dari Akun',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun Wali Murid?',
          style: TextStyle(fontSize: 14, color: WaliColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: WaliColors.danger),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    await AuthService.logout();
    if (!mounted) return;
    context.read<ProfileProvider>().clearCache();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute<void>(builder: (_) => const Login()),
      (_) => false,
    );
  }

  String get _waliName {
    final wali = _dashboardData?['wali_murid'] is Map
        ? _dashboardData!['wali_murid'] as Map
        : null;
    final raw = wali?['nama']?.toString() ??
        widget.initialUser?.waliMurid?.nama ??
        widget.initialUser?.name ??
        '';
    return raw.trim();
  }

  String get _headerTitle {
    switch (_currentTab) {
      case 1:
        return 'Nilai Mata Pelajaran';
      case 2:
        return 'Akun Wali Murid';
      default:
        return _waliName.isNotEmpty ? 'Halo, $_waliName!' : 'Halo!';
    }
  }

  String get _headerSubtitle {
    switch (_currentTab) {
      case 1:
        return 'Rincian nilai anak per periode akademik';
      case 2:
        return 'Informasi profil dan keamanan akun';
      default:
        return 'Pantau perkembangan belajar anak Anda';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WaliColors.bg,
      body: Column(
        children: [
          _buildDashboardHeader(),
          if (_currentTab == 1 && _anakList.length == 1) _buildSingleChildBanner(),
          Expanded(
            child: _isLoading
                ? _buildLoadingState()
                : _errorMessage != null
                    ? _buildErrorState()
                    : IndexedStack(
                        index: _currentTab,
                        children: [
                          WaliRingkasanTab(
                            dashboardData: _dashboardData,
                            onRefresh: () => _loadData(
                              siswaId: _selectedSiswaId,
                              periodId: _selectedPeriodId,
                            ),
                            onOpenNilaiMapel: () => setState(() => _currentTab = 1),
                          ),
                          WaliNilaiMapelTab(
                            statistikData: _statistikData,
                            selectedPeriodId: _selectedPeriodId,
                            onSelectPeriod: _onSelectPeriod,
                            onRefresh: () => _loadData(
                              siswaId: _selectedSiswaId,
                              periodId: _selectedPeriodId,
                            ),
                          ),
                          WaliAkunTab(
                            dashboardData: _dashboardData,
                            initialUser: widget.initialUser,
                            anakList: _anakList,
                            onLogout: _handleLogout,
                          ),
                        ],
                      ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNav(
        currentIndex: _currentTab,
        onTap: (idx) => setState(() => _currentTab = idx),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Ringkasan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            activeIcon: Icon(Icons.menu_book_rounded),
            label: 'Nilai Mapel',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Akun',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardHeader() {
    final showSwitcher = _currentTab != 2 && _anakList.length > 1;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [WaliColors.primaryBlue, WaliColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, showSwitcher ? 16 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.auto_stories_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'LearnPoint',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'WALI',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: _isLoading
                        ? null
                        : () => _loadData(
                              siswaId: _selectedSiswaId,
                              periodId: _selectedPeriodId,
                            ),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                      child: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _headerTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _headerSubtitle,
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFFDBEAFE),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (showSwitcher) ...[
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _anakList.map((anak) {
                      final isSelected = anak.id == _selectedSiswaId;
                      final label = anak.namaKelas != null
                          ? '${anak.namaSiswa} (${anak.namaKelas})'
                          : anak.namaSiswa;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Material(
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF27499C),
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            onTap: () => _onSelectChild(anak.id),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isSelected) ...[
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 16,
                                      color: WaliColors.primaryDark,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Text(
                                    label,
                                    style: TextStyle(
                                      color: isSelected
                                          ? WaliColors.primaryDark
                                          : Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSingleChildBanner() {
    final anak = _anakList.first;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: WaliColors.surface,
        border: Border(bottom: BorderSide(color: WaliColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.school_outlined, size: 17, color: WaliColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              anak.namaKelas != null
                  ? '${anak.namaSiswa} • Kelas ${anak.namaKelas}'
                  : anak.namaSiswa,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: WaliColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: WaliColors.primary),
          SizedBox(height: 14),
          Text(
            'Sedang memuat data nilai anak...',
            style: TextStyle(
              fontSize: 14,
              color: WaliColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: WaliCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 26,
                backgroundColor: WaliColors.dangerSoft,
                child: Icon(
                  Icons.wifi_off_rounded,
                  size: 28,
                  color: WaliColors.danger,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Gagal Memuat Data',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: WaliColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _errorMessage ?? 'Terjadi kesalahan saat memuat data.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: WaliColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _loadData(
                    siswaId: _selectedSiswaId,
                    periodId: _selectedPeriodId,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: WaliColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text(
                    'Coba Lagi',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
