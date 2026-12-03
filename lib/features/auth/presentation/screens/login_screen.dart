import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:learnpoint_mobile/core/config/api_config.dart';
import 'package:learnpoint_mobile/core/services/push_notification_service.dart';
import 'package:learnpoint_mobile/features/auth/data/auth_service.dart';
import 'package:learnpoint_mobile/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:learnpoint_mobile/core/services/storage_service.dart';
import 'package:learnpoint_mobile/features/siswa/navigation/siswa_main_shell.dart';
import 'package:learnpoint_mobile/features/siswa/profile/providers/profile_provider.dart';
import 'package:learnpoint_mobile/features/siswa/dashboard/providers/notification_provider.dart';
import 'package:learnpoint_mobile/features/wali_murid/screens/wali_murid_main_shell.dart';
import 'package:learnpoint_mobile/core/widgets/inverted_top_curve_clipper.dart';
import 'package:learnpoint_mobile/core/widgets/learnpoint_logo.dart';

class Login extends StatefulWidget {
  final String? initialMessage;

  const Login({super.key, this.initialMessage});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _isPasswordVisible = false;
  bool _isLoading = false;

  static const _bluePrimary = Color(0xFF2563EB);
  static const _blueGradientStart = Color(0xFF1D4ED8);
  static const _mutedGrey = Color(0xFF94A3B8);

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadCustomServerUrl();
    final initialMessage = widget.initialMessage;
    if (initialMessage != null && initialMessage.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(initialMessage),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      });
    }
  }

  Future<void> _loadCustomServerUrl() async {
    final customUrl = await StorageService.getCustomBaseUrl();
    if (customUrl != null && customUrl.isNotEmpty) {
      ApiConfig.customBaseUrl = customUrl;
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await AuthService.login(
        login: _usernameController.text,
        password: _passwordController.text,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (result.success) {
        final user = result.user;
        if (user != null) {
          context.read<ProfileProvider>().seedFromUser(user);
          context.read<NotificationProvider>().refreshUnreadCount();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Selamat datang, ${user?.name ?? 'Pengguna'}! (${user?.role.toUpperCase()})',
            ),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );

        if (user != null && user.isWaliMurid) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute<void>(
              builder: (context) => WaliMuridMainShell(initialUser: user),
            ),
          );
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const BottomNavSiswa()),
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          PushNotificationService.instance.consumePendingNavigation();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kendala: $e'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showServerSettings() {
    final urlController = TextEditingController(text: ApiConfig.baseUrl);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.dns_rounded, color: _bluePrimary),
            SizedBox(width: 8),
            Text(
              'Konfigurasi API URL',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sesuaikan Base URL backend jika pengujian menggunakan HP Fisik (WiFi):',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlController,
              decoration: InputDecoration(
                labelText: 'Base URL',
                hintText: ApiConfig.defaultBaseUrl,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              '• Emulator: http://10.0.2.2:8000/api\n• HP Fisik: http://<IP_KOMPUTER>:8000/api\n• Web/Desktop: http://127.0.0.1:8000/api',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF94A3B8),
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              ApiConfig.customBaseUrl = null;
              StorageService.saveCustomBaseUrl('');
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Reset default: ${ApiConfig.baseUrl}'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Reset'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _bluePrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              final newUrl = urlController.text.trim();
              if (newUrl.isNotEmpty) {
                ApiConfig.customBaseUrl = newUrl;
                StorageService.saveCustomBaseUrl(newUrl);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Base URL diatur ke: $newUrl'),
                    backgroundColor: const Color(0xFF16A34A),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _showForgotPassword() async {
    final resetNis = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => ForgotPasswordScreen(
          initialNis: _usernameController.text.trim().isNotEmpty
              ? _usernameController.text.trim()
              : null,
        ),
      ),
    );

    if (!mounted || resetNis == null || resetNis.isEmpty) return;

    setState(() {
      _usernameController.text = resetNis;
      _passwordController.clear();
    });
    _passwordFocus.requestFocus();

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Kata sandi berhasil diubah! Silakan login menggunakan kata sandi baru Anda.',
        ),
        backgroundColor: Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 5),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
      prefixIcon: Icon(icon, color: const Color(0xFF3B82F6), size: 18),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFF1F5F9)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFF1F5F9)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _bluePrimary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFEF4444)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final viewPaddingBottom = MediaQuery.viewPaddingOf(context).bottom;
    final cardWidth = screenWidth.clamp(0.0, 720.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _blueGradientStart,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarDividerColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _blueGradientStart,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: SizedBox(
              width: cardWidth,
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      children: [
                        // Top Section / Header
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.settings_outlined,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                    tooltip: 'Pengaturan API URL',
                                    onPressed: _showServerSettings,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              LearnPointLogo(
                                size: 78,
                                borderColor: Colors.white.withValues(alpha: 0.5),
                                borderWidth: 2,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'LearnPoint',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Login to continue',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Aplikasi E-Learning resmi untuk mendukung\nproses pembelajaran digital siswa-siswi SMPN\n14 Jember.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.4,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Form Section (Card White) - ClipPath dipisah ke strip
                        // dekoratif berukuran tetap agar tidak di-clip ulang tiap frame keyboard.
                        Expanded(
                          child: Stack(
                            children: [
                              const Positioned.fill(
                                top: 30,
                                child: ColoredBox(color: Colors.white),
                              ),
                              Column(
                                children: [
                                RepaintBoundary(
                                  child: ClipPath(
                                    clipper: const InvertedTopCurveClipper(),
                                    child: Container(
                                      height: 32,
                                      width: double.infinity,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(32),
                                          topRight: Radius.circular(32),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                  ),
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      children: [
                                        TextFormField(
                                          controller: _usernameController,
                                          focusNode: _usernameFocus,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          onFieldSubmitted: (_) =>
                                              _passwordFocus.requestFocus(),
                                          validator: (value) {
                                            if (value == null ||
                                                value.trim().isEmpty) {
                                              return 'Username atau Email wajib diisi';
                                            }
                                            return null;
                                          },
                                          decoration: _inputDecoration(
                                            hint: 'Username / Email',
                                            icon: Icons.person_outline_rounded,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        TextFormField(
                                          controller: _passwordController,
                                          focusNode: _passwordFocus,
                                          obscureText: !_isPasswordVisible,
                                          textInputAction: TextInputAction.done,
                                          onFieldSubmitted: (_) => _submit(),
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Password wajib diisi';
                                            }
                                            return null;
                                          },
                                          decoration: _inputDecoration(
                                            hint: 'Password',
                                            icon: Icons.lock_outline_rounded,
                                            suffixIcon: IconButton(
                                              icon: Icon(
                                                _isPasswordVisible
                                                    ? Icons.visibility_outlined
                                                    : Icons
                                                          .visibility_off_outlined,
                                                color: _mutedGrey,
                                                size: 18,
                                              ),
                                              onPressed: () {
                                                setState(() {
                                                  _isPasswordVisible =
                                                      !_isPasswordVisible;
                                                });
                                              },
                                            ),
                                          ),
                                        ),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: TextButton(
                                            onPressed: _showForgotPassword,
                                            style: TextButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 8,
                                                  ),
                                            ),
                                            child: const Text(
                                              'Forgot Password?',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: _bluePrimary,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 48,
                                          child: ElevatedButton(
                                            onPressed: _isLoading
                                                ? null
                                                : _submit,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: _bluePrimary,
                                              elevation: 6,
                                              shadowColor: _bluePrimary
                                                  .withValues(alpha: 0.35),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(24),
                                              ),
                                            ),
                                            child: _isLoading
                                                ? const SizedBox(
                                                    width: 20,
                                                    height: 20,
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: Colors.white,
                                                        ),
                                                  )
                                                : const Text(
                                                    'Login',
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(height: 28),
                                        const Divider(color: Color(0xFFE5E7EB)),
                                        const SizedBox(height: 20),
                                        const Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 4,
                                          ),
                                          child: Text.rich(
                                            TextSpan(
                                              style: TextStyle(
                                                fontSize: 12,
                                                height: 1.6,
                                                color: Color(0xFF64748B),
                                              ),
                                              children: [
                                                TextSpan(
                                                  text: 'Belum memiliki akun? ',
                                                ),
                                                TextSpan(
                                                  text:
                                                      'Hubungi Administrator Sekolah / Tata Usaha.',
                                                  style: TextStyle(
                                                    color: Color(0xFF1E293B),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    24,
                                    24,
                                    24,
                                    24 + viewPaddingBottom,
                                  ),
                                  child: const Text(
                                    '© 2024 LearnPoint • SMPN 14 Jember. All rights reserved.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: _mutedGrey,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
