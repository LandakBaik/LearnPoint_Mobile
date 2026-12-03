import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:learnpoint_mobile/features/auth/data/auth_service.dart';
import 'package:learnpoint_mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:learnpoint_mobile/features/siswa/profile/providers/profile_provider.dart';
import 'package:learnpoint_mobile/features/siswa/profile/screens/change_password_screen.dart';
import 'package:learnpoint_mobile/features/wali_murid/services/wali_murid_api_service.dart';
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
    final initialAnak = widget.initialUser?.waliMurid?.anak ?? const [];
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
        title: const Text('Keluar dari Akun'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun Wali Murid?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1D4ED8),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monitoring Nilai Anak',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              'Portal Wali Murid',
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _isLoading
                ? null
                : () => _loadData(
                      siswaId: _selectedSiswaId,
                      periodId: _selectedPeriodId,
                    ),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_currentTab != 2 && _anakList.isNotEmpty) _buildChildSwitcher(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? _buildErrorState()
                    : IndexedStack(
                        index: _currentTab,
                        children: [
                          _buildRingkasanTab(),
                          _buildPerMapelTab(),
                          _buildAkunTab(),
                        ],
                      ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (idx) => setState(() => _currentTab = idx),
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDBEAFE),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded, color: Color(0xFF1D4ED8)),
            label: 'Ringkasan',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded, color: Color(0xFF1D4ED8)),
            label: 'Nilai Mapel',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: Color(0xFF1D4ED8)),
            label: 'Akun Wali',
          ),
        ],
      ),
    );
  }

  Widget _buildChildSwitcher() {
    return Container(
      width: double.infinity,
      color: const Color(0xFF1D4ED8),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _anakList.length > 1
                ? 'Pilih Anak (${_anakList.length} anak terhubung):'
                : 'Siswa Terhubung:',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _anakList.map((anak) {
                final isSelected = anak.id == _selectedSiswaId;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: isSelected,
                    onSelected: (_) => _onSelectChild(anak.id),
                    selectedColor: Colors.white,
                    backgroundColor: const Color(0xFF1E40AF),
                    side: BorderSide(
                      color: isSelected ? Colors.white : Colors.white24,
                    ),
                    label: Text(
                      anak.namaKelas != null
                          ? '${anak.namaSiswa} (${anak.namaKelas})'
                          : anak.namaSiswa,
                      style: TextStyle(
                        color: isSelected ? const Color(0xFF1D4ED8) : Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 52, color: Color(0xFFEF4444)),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Terjadi kesalahan saat memuat data.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _loadData(siswaId: _selectedSiswaId),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRingkasanTab() {
    final siswa = _dashboardData?['siswa'] is Map
        ? Map<String, dynamic>.from(_dashboardData!['siswa'] as Map)
        : <String, dynamic>{};
    final kelas = siswa['kelas'] is Map
        ? Map<String, dynamic>.from(siswa['kelas'] as Map)
        : null;
    final akademik = _dashboardData?['akademik'] is Map
        ? Map<String, dynamic>.from(_dashboardData!['akademik'] as Map)
        : null;
    final evaluasi = _dashboardData?['evaluasi'] is Map
        ? Map<String, dynamic>.from(_dashboardData!['evaluasi'] as Map)
        : <String, dynamic>{};
    final nilaiTerbaru = _dashboardData?['nilai_terbaru'] is List
        ? (_dashboardData!['nilai_terbaru'] as List).whereType<Map>().toList()
        : <Map>[];

    final rataKeseluruhan = _formatScore(evaluasi['rata_rata_keseluruhan']);
    final rataTugas = _formatScore(evaluasi['rata_rata_tugas']);
    final rataQuiz = _formatScore(evaluasi['rata_rata_quiz']);
    final rataUjian = _formatScore(evaluasi['rata_rata_ujian']);

    return RefreshIndicator(
      onRefresh: () => _loadData(siswaId: _selectedSiswaId, periodId: _selectedPeriodId),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: const Color(0xFFDBEAFE),
                  child: Text(
                    _initials(siswa['nama_siswa']?.toString() ?? 'S'),
                    style: const TextStyle(
                      color: Color(0xFF1D4ED8),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        siswa['nama_siswa']?.toString() ?? '-',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'NIS: ${siswa['nis'] ?? '-'} • ${kelas != null ? 'Kelas ${kelas['nama_kelas']}' : 'Belum ada kelas'}',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                      ),
                      if (akademik != null)
                        Text(
                          'TA ${akademik['tahun_ajaran']} (${akademik['semester']})',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF2563EB),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1D4ED8), Color(0xFF2563EB)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rata-rata Nilai Keseluruhan',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  rataKeseluruhan,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _buildMiniStat('Tugas', rataTugas)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildMiniStat('Kuis', rataQuiz)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildMiniStat('Ujian', rataUjian)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Nilai Terbaru Anak',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          if (nilaiTerbaru.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Text(
                'Belum ada nilai tugas, kuis, atau ujian yang tercatat.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
            )
          else
            ...nilaiTerbaru.map((item) {
              final jenis = item['jenis']?.toString().toUpperCase() ?? 'NILAI';
              final score = _formatScore(item['nilai']);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        jenis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['judul']?.toString() ?? '-',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item['mapel'] ?? '-'} • ${item['tanggal'] ?? ''}',
                            style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      score,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildPerMapelTab() {
    final periods = _statistikData?['available_periods'] is List
        ? (_statistikData!['available_periods'] as List).whereType<Map>().toList()
        : <Map>[];
    final evaluasi = _statistikData?['evaluasi'] is Map
        ? Map<String, dynamic>.from(_statistikData!['evaluasi'] as Map)
        : <String, dynamic>{};
    final perMapel = evaluasi['per_mapel'] is List
        ? (evaluasi['per_mapel'] as List).whereType<Map>().toList()
        : <Map>[];

    return RefreshIndicator(
      onRefresh: () => _loadData(siswaId: _selectedSiswaId, periodId: _selectedPeriodId),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (periods.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: _selectedPeriodId,
                  hint: const Text('Pilih Periode Akademik'),
                  items: periods.map((p) {
                    final id = p['id'] is int
                        ? p['id'] as int
                        : int.tryParse(p['id']?.toString() ?? '0') ?? 0;
                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text(
                        'TA ${p['tahun_ajaran']} — Semester ${p['semester']}',
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                    );
                  }).toList(),
                  onChanged: _onSelectPeriod,
                ),
              ),
            ),
          const SizedBox(height: 14),
          if (perMapel.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Text(
                'Belum ada data nilai per mata pelajaran pada periode ini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
            )
          else
            ...perMapel.map((m) {
              final namaMapel = m['nama_mapel']?.toString() ?? m['mapel']?.toString() ?? '-';
              final rataAkhir = _formatScore(m['rata_rata'] ?? m['nilai_akhir']);
              final tugas = _formatScore(m['rata_rata_tugas'] ?? m['tugas']);
              final kuis = _formatScore(m['rata_rata_quiz'] ?? m['quiz']);
              final ujian = _formatScore(m['rata_rata_ujian'] ?? m['ujian']);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            namaMapel,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Rata-rata: $rataAkhir',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                              color: Color(0xFF047857),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _buildScoreChip('Tugas', tugas)),
                        const SizedBox(width: 8),
                        Expanded(child: _buildScoreChip('Kuis', kuis)),
                        const SizedBox(width: 8),
                        Expanded(child: _buildScoreChip('Ujian', ujian)),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildAkunTab() {
    final wali = _dashboardData?['wali_murid'] is Map
        ? Map<String, dynamic>.from(_dashboardData!['wali_murid'] as Map)
        : <String, dynamic>{};

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Profil Wali Murid',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _buildInfoRow('Nama Wali', wali['nama']?.toString() ?? widget.initialUser?.name ?? '-'),
              _buildInfoRow('Nomor HP', wali['nomor_hp']?.toString() ?? '-'),
              _buildInfoRow('Jumlah Anak Terhubung', '${_anakList.length} anak'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          tileColor: Colors.white,
          leading: const Icon(Icons.lock_outline_rounded, color: Color(0xFF1D4ED8)),
          title: const Text('Ubah Kata Sandi', style: TextStyle(fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const Changepass()),
            );
          },
        ),
        const SizedBox(height: 10),
        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFFECACA)),
          ),
          tileColor: const Color(0xFFFEF2F2),
          leading: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
          title: const Text(
            'Keluar Akun',
            style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFDC2626)),
          ),
          onTap: _handleLogout,
        ),
      ],
    );
  }

  Widget _buildMiniStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        ],
      ),
    );
  }

  String _formatScore(dynamic raw) {
    if (raw == null) return '-';
    final num? parsed = raw is num ? raw : num.tryParse(raw.toString());
    if (parsed == null) return '-';
    if (parsed == parsed.roundToDouble()) return parsed.toInt().toString();
    return parsed.toStringAsFixed(1);
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'S';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }
}
