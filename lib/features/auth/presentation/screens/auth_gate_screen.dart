import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:learnpoint_mobile/core/config/api_config.dart';
import 'package:learnpoint_mobile/core/services/push_notification_service.dart';
import 'package:learnpoint_mobile/core/services/storage_service.dart';
import 'package:learnpoint_mobile/core/widgets/learnpoint_logo.dart';
import 'package:learnpoint_mobile/features/auth/data/auth_service.dart';
import 'package:learnpoint_mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/providers/notification_provider.dart';
import 'package:learnpoint_mobile/features/siswa/navigation/siswa_main_shell.dart';
import 'package:learnpoint_mobile/features/siswa/profile/providers/profile_provider.dart';
import 'package:learnpoint_mobile/features/wali_murid/screens/wali_murid_main_shell.dart';

/// Gerbang awal aplikasi untuk memulihkan sesi login tersimpan secara otomatis.
class AuthGateScreen extends StatefulWidget {
  final Future<SessionRestoreResult> Function()? restoreSession;
  final Future<String?> Function()? loadCustomBaseUrl;
  final Future<void> Function()? consumePendingNavigation;

  const AuthGateScreen({
    super.key,
    this.restoreSession,
    this.loadCustomBaseUrl,
    this.consumePendingNavigation,
  });

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    try {
      final customUrl =
          await (widget.loadCustomBaseUrl ?? StorageService.getCustomBaseUrl)();
      if (customUrl != null && customUrl.isNotEmpty) {
        ApiConfig.customBaseUrl = customUrl;
      }
    } catch (_) {
      // Abaikan jika storage belum tersedia (misal pada environment test).
    }

    SessionRestoreResult result;
    try {
      result = await (widget.restoreSession ?? AuthService.restoreSession)();
    } catch (_) {
      result = const SessionRestoreResult(authenticated: false);
    }

    if (!mounted) return;

    if (result.authenticated && result.user != null) {
      final user = result.user!;
      if (user.isWaliMurid) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(
            builder: (_) => WaliMuridMainShell(initialUser: user),
          ),
        );
        return;
      }

      context.read<ProfileProvider>().seedFromUser(user);
      context.read<NotificationProvider>().refreshUnreadCount();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(builder: (_) => const BottomNavSiswa()),
      );

      WidgetsBinding.instance.addPostFrameCallback((_) {
        (widget.consumePendingNavigation ??
            PushNotificationService.instance.consumePendingNavigation)();
      });
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => Login(initialMessage: result.message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1D4ED8),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LearnPointLogo(
              size: 104,
              borderColor: Colors.white.withValues(alpha: 0.45),
              borderWidth: 2,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'LearnPoint SMP',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.8,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
