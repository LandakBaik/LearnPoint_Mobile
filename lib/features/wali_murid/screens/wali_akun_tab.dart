import 'package:flutter/material.dart';
import 'package:learnpoint_mobile/core/widgets/section_header.dart';
import 'package:learnpoint_mobile/features/siswa/profile/screens/change_password_screen.dart';
import 'package:learnpoint_mobile/features/wali_murid/widgets/wali_ui_helpers.dart';
import 'package:learnpoint_mobile/shared/models/user_model.dart';

class WaliAkunTab extends StatelessWidget {
  final Map<String, dynamic>? dashboardData;
  final UserModel? initialUser;
  final List<AnakSummaryData> anakList;
  final VoidCallback onLogout;

  const WaliAkunTab({
    super.key,
    required this.dashboardData,
    required this.initialUser,
    required this.anakList,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final wali = dashboardData?['wali_murid'] is Map
        ? Map<String, dynamic>.from(dashboardData!['wali_murid'] as Map)
        : <String, dynamic>{};

    final namaWali = wali['nama']?.toString() ??
        initialUser?.waliMurid?.nama ??
        initialUser?.name ??
        '-';
    final nomorHp = wali['nomor_hp']?.toString() ??
        initialUser?.waliMurid?.nomorHp ??
        '-';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        WaliCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: WaliColors.primarySoft,
                child: Text(
                  waliInitials(namaWali),
                  style: const TextStyle(
                    color: WaliColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 19,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      namaWali,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: WaliColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: WaliColors.primarySoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Wali Murid',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: WaliColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Informasi Akun', actionText: ''),
        const SizedBox(height: 10),
        WaliCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoItem(
                icon: Icons.person_outline_rounded,
                label: 'Nama Wali',
                value: namaWali,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: WaliColors.border),
              ),
              _buildInfoItem(
                icon: Icons.phone_outlined,
                label: 'Nomor HP',
                value: nomorHp.isEmpty ? '-' : nomorHp,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: WaliColors.border),
              ),
              _buildInfoItem(
                icon: Icons.family_restroom_rounded,
                label: 'Anak Terhubung',
                value: '${anakList.length} anak',
              ),
              if (anakList.isNotEmpty) ...[
                const SizedBox(height: 10),
                ...anakList.map((anak) {
                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: WaliColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: WaliColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.school_outlined,
                          size: 16,
                          color: WaliColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            anak.namaKelas != null
                                ? '${anak.namaSiswa} (Kelas ${anak.namaKelas})'
                                : anak.namaSiswa,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: WaliColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionHeader(title: 'Pengaturan', actionText: ''),
        const SizedBox(height: 10),
        Material(
          color: WaliColors.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const Changepass()),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: WaliColors.border),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: WaliColors.primarySoft,
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 20,
                      color: WaliColors.primary,
                    ),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ubah Kata Sandi',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: WaliColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Ganti kata sandi untuk keamanan akun',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: WaliColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: WaliColors.textMuted),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Material(
          color: WaliColors.dangerSoft,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onLogout,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: WaliColors.dangerBorder),
              ),
              child: const Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.logout_rounded,
                      size: 20,
                      color: WaliColors.danger,
                    ),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Keluar dari Akun',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: WaliColors.danger,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Keluar dari sesi aplikasi saat ini',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: WaliColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: WaliColors.danger),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: WaliColors.textMuted),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            color: WaliColors.textSecondary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: WaliColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
