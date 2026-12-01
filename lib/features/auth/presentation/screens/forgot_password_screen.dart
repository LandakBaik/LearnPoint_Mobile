import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:learnpoint_mobile/features/auth/data/auth_service.dart';

enum _ResetStep { inputNis, verifyOtp, newPassword }

class ForgotPasswordScreen extends StatefulWidget {
  final String? initialNis;

  const ForgotPasswordScreen({super.key, this.initialNis});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _nisController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  _ResetStep _step = _ResetStep.inputNis;
  bool _busy = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;

  String _verifiedNis = '';
  String _maskedDestination = '';
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  static const _bluePrimary = Color(0xFF2563EB);
  static const _blueDark = Color(0xFF1D4ED8);
  static final _otpRegex = RegExp(r'^\d{6}$');

  @override
  void initState() {
    super.initState();
    if (widget.initialNis != null && widget.initialNis!.trim().isNotEmpty) {
      _nisController.text = widget.initialNis!.trim();
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nisController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    if (seconds <= 0) {
      setState(() => _resendCooldown = 0);
      return;
    }

    setState(() => _resendCooldown = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        timer.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  void _showSnack(String text, {bool error = false, bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error
            ? const Color(0xFFDC2626)
            : success
                ? const Color(0xFF16A34A)
                : _bluePrimary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showContactAdminDialog(String message, {String? reason}) async {
    if (!mounted) return;
    final title = reason == 'email_not_linked'
        ? 'Email Google Belum Tertaut'
        : 'Hubungi Admin Sekolah';

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.support_agent_rounded,
                color: Color(0xFFD97706),
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: Color(0xFF475569),
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _bluePrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  Future<void> _requestOtp({bool isResend = false}) async {
    FocusScope.of(context).unfocus();
    final nis = isResend ? _verifiedNis : _nisController.text.trim();

    if (nis.isEmpty) {
      _showSnack('Masukkan NIS siswa terlebih dahulu.', error: true);
      return;
    }

    setState(() => _busy = true);
    final result = await AuthService.requestPasswordResetOtp(nis: nis);
    if (!mounted) return;
    setState(() => _busy = false);

    if (result.success) {
      setState(() {
        _verifiedNis = result.nis ?? nis;
        _maskedDestination = result.destination ?? '';
        _step = _ResetStep.verifyOtp;
        if (!isResend) {
          _otpController.clear();
        }
      });
      _startCooldown(result.resendAfterSeconds);
      _showSnack(result.message, success: true);
    } else if (result.contactAdmin) {
      await _showContactAdminDialog(result.message, reason: result.reason);
    } else {
      _showSnack(result.message, error: true);
    }
  }

  Future<void> _verifyOtp() async {
    FocusScope.of(context).unfocus();
    final otp = _otpController.text.trim();

    if (!_otpRegex.hasMatch(otp)) {
      _showSnack('Masukkan 6 digit kode OTP berupa angka.', error: true);
      return;
    }

    setState(() => _busy = true);
    final result = await AuthService.verifyPasswordResetOtp(
      nis: _verifiedNis,
      otp: otp,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (result.success) {
      setState(() {
        _step = _ResetStep.newPassword;
      });
      _showSnack(result.message, success: true);
    } else {
      _showSnack(result.message, error: true);
    }
  }

  Future<void> _submitNewPassword() async {
    FocusScope.of(context).unfocus();
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    if (password.length < 8) {
      _showSnack('Kata sandi baru minimal 8 karakter.', error: true);
      return;
    }
    if (password != confirm) {
      _showSnack('Konfirmasi kata sandi baru tidak cocok.', error: true);
      return;
    }

    setState(() => _busy = true);
    final result = await AuthService.resetPasswordWithOtp(
      nis: _verifiedNis,
      otp: _otpController.text.trim(),
      password: password,
      passwordConfirmation: confirm,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (result.success) {
      Navigator.of(context).pop(_verifiedNis);
    } else {
      _showSnack(result.message, error: true);
    }
  }

  void _backToNisStep() {
    setState(() {
      _step = _ResetStep.inputNis;
      _otpController.clear();
      _passwordController.clear();
      _confirmPasswordController.clear();
    });
  }

  int get _stepIndex {
    switch (_step) {
      case _ResetStep.inputNis:
        return 0;
      case _ResetStep.verifyOtp:
        return 1;
      case _ResetStep.newPassword:
        return 2;
    }
  }

  String get _headerTitle {
    switch (_step) {
      case _ResetStep.inputNis:
        return 'Lupa Kata Sandi';
      case _ResetStep.verifyOtp:
        return 'Verifikasi Kode OTP';
      case _ResetStep.newPassword:
        return 'Buat Kata Sandi Baru';
    }
  }

  String get _headerSubtitle {
    switch (_step) {
      case _ResetStep.inputNis:
        return 'Masukkan NIS siswa untuk memeriksa email Google yang tertaut dan mengirim kode OTP.';
      case _ResetStep.verifyOtp:
        return 'Masukkan 6 digit kode OTP yang dikirim ke email Google Anda untuk melanjutkan.';
      case _ResetStep.newPassword:
        return 'Kode OTP terverifikasi. Silakan buat kata sandi baru, lalu login kembali.';
    }
  }

  IconData get _headerIcon {
    switch (_step) {
      case _ResetStep.inputNis:
        return Icons.badge_outlined;
      case _ResetStep.verifyOtp:
        return Icons.mark_email_read_outlined;
      case _ResetStep.newPassword:
        return Icons.lock_reset_rounded;
    }
  }

  Widget _buildStepIndicator() {
    const labels = ['1. NIS', '2. OTP', '3. Sandi Baru'];
    return Row(
      children: List.generate(labels.length, (i) {
        final active = i <= _stepIndex;
        final current = i == _stepIndex;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: current
                  ? _bluePrimary
                  : active
                      ? const Color(0xFFDBEAFE)
                      : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              labels[i],
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: current
                    ? Colors.white
                    : active
                        ? _blueDark
                        : const Color(0xFF94A3B8),
              ),
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Pemulihan Kata Sandi',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: _bluePrimary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildStepIndicator(),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(_headerIcon, size: 32, color: _bluePrimary),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _headerTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _headerSubtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                if (_step == _ResetStep.inputNis) ...[
                  TextField(
                    controller: _nisController,
                    enabled: !_busy,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (!_busy) _requestOtp();
                    },
                    decoration: InputDecoration(
                      labelText: 'NIS Siswa',
                      hintText: 'Masukkan NIS Anda',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : () => _requestOtp(),
                    style: FilledButton.styleFrom(
                      backgroundColor: _bluePrimary,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _busy
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text('Memeriksa & Mengirim OTP...'),
                            ],
                          )
                        : const Text(
                            'Lanjutkan & Kirim OTP',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Text(
                      'Catatan: Reset mandiri hanya untuk siswa yang sudah menautkan Email Google di halaman Profil. Jika belum tertaut, hubungi admin sekolah.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        height: 1.45,
                      ),
                    ),
                  ),
                ] else if (_step == _ResetStep.verifyOtp) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NIS: $_verifiedNis',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                        if (_maskedDestination.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Kode OTP dikirim ke: $_maskedDestination',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: _blueDark,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        const Text(
                          'Jika belum masuk di Kotak Masuk, cek folder Spam / Promosi. Kode berlaku 10 menit.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF1E40AF),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _otpController,
                    enabled: !_busy,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 10,
                    ),
                    onSubmitted: (_) {
                      if (!_busy) _verifyOtp();
                    },
                    decoration: InputDecoration(
                      labelText: 'Kode OTP 6 Digit',
                      hintText: '000000',
                      counterText: '',
                      prefixIcon: const Icon(Icons.pin_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _verifyOtp,
                    style: FilledButton.styleFrom(
                      backgroundColor: _bluePrimary,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _busy
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text('Memverifikasi OTP...'),
                            ],
                          )
                        : const Text(
                            'Verifikasi Kode OTP',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: (_busy || _resendCooldown > 0)
                            ? null
                            : () => _requestOtp(isResend: true),
                        child: Text(
                          _resendCooldown > 0
                              ? 'Kirim ulang ($_resendCooldown dtk)'
                              : 'Kirim ulang kode',
                        ),
                      ),
                      TextButton(
                        onPressed: _busy ? null : _backToNisStep,
                        child: const Text(
                          'Ganti NIS',
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF059669),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'OTP terverifikasi untuk NIS $_verifiedNis. Buat kata sandi baru Anda.',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF065F46),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _passwordController,
                    enabled: !_busy,
                    obscureText: !_showPassword,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Kata Sandi Baru',
                      hintText: 'Minimal 8 karakter',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _confirmPasswordController,
                    enabled: !_busy,
                    obscureText: !_showConfirmPassword,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (!_busy) _submitNewPassword();
                    },
                    decoration: InputDecoration(
                      labelText: 'Konfirmasi Kata Sandi Baru',
                      hintText: 'Ulangi kata sandi baru',
                      prefixIcon: const Icon(Icons.verified_user_outlined),
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _showConfirmPassword = !_showConfirmPassword,
                        ),
                        icon: Icon(
                          _showConfirmPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _busy ? null : _submitNewPassword,
                    style: FilledButton.styleFrom(
                      backgroundColor: _bluePrimary,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _busy
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text('Menyimpan Kata Sandi...'),
                            ],
                          )
                        : const Text(
                            'Simpan Kata Sandi Baru',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
