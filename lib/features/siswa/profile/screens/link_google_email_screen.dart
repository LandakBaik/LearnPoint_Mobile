import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:learnpoint_mobile/features/siswa/profile/providers/profile_provider.dart';
import 'package:learnpoint_mobile/features/siswa/profile/services/profile_service.dart';

class LinkGoogleEmailScreen extends StatefulWidget {
  const LinkGoogleEmailScreen({super.key});

  @override
  State<LinkGoogleEmailScreen> createState() => _LinkGoogleEmailScreenState();
}

class _LinkGoogleEmailScreenState extends State<LinkGoogleEmailScreen> {
  final _emailController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _otpController = TextEditingController();

  bool _busy = false;
  bool _sent = false;
  bool _isChangeMode = false;
  bool _showChangeForm = false;
  bool _showPassword = false;
  String _targetEmail = '';
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  static const _primaryColor = Color(0xFF4338CA);
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _otpRegex = RegExp(r'^\d{6}$');

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    _currentPasswordController.dispose();
    _otpController.dispose();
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

  void _showMessage(String text, {bool error = false, bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error
            ? const Color(0xFFDC2626)
            : success
                ? const Color(0xFF059669)
                : _primaryColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _sendOtp({bool isResend = false}) async {
    FocusScope.of(context).unfocus();
    final profile = context.read<ProfileProvider>().currentProfile;
    final alreadyVerified = profile.hasVerifiedGoogleEmail;
    final email =
        (isResend ? _targetEmail : _emailController.text).trim().toLowerCase();

    if (!_emailRegex.hasMatch(email)) {
      _showMessage(
        'Masukkan alamat email Google yang valid (contoh: nama@gmail.com).',
        error: true,
      );
      return;
    }

    String? currentPassword;
    if (alreadyVerified && !isResend) {
      currentPassword = _currentPasswordController.text;
      if (currentPassword.isEmpty) {
        _showMessage(
          'Masukkan kata sandi akun saat ini untuk mengganti email Google.',
          error: true,
        );
        return;
      }
      if (profile.emailGoogle != null &&
          email == profile.emailGoogle!.trim().toLowerCase()) {
        _showMessage(
          'Alamat email baru harus berbeda dari email Google saat ini.',
          error: true,
        );
        return;
      }
    }

    setState(() => _busy = true);
    try {
      final result = await ProfileService.requestGoogleEmailLink(
        email,
        currentPassword: currentPassword,
      );
      if (!mounted) return;

      setState(() {
        _sent = true;
        _isChangeMode = result.isChange || alreadyVerified;
        _targetEmail = result.destinationEmail;
        if (!isResend) {
          _otpController.clear();
          _currentPasswordController.clear();
        }
      });
      _startCooldown(result.resendAfterSeconds);
      _showMessage(result.message, success: true);
    } on ProfileException catch (e) {
      if (mounted) {
        _showMessage(e.message, error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _verifyOtp() async {
    FocusScope.of(context).unfocus();
    final otp = _otpController.text.trim();

    if (!_otpRegex.hasMatch(otp)) {
      _showMessage('Masukkan 6 digit kode OTP berupa angka.', error: true);
      return;
    }

    setState(() => _busy = true);
    try {
      final message = await ProfileService.verifyGoogleEmail(otp);
      if (!mounted) return;

      _showMessage(message, success: true);
      Navigator.of(context).pop(true);
    } on ProfileException catch (e) {
      if (mounted) {
        _showMessage(e.message, error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _cancelPending() async {
    setState(() => _busy = true);
    await ProfileService.cancelGoogleEmailLink();
    if (!mounted) return;

    setState(() {
      _busy = false;
      _sent = false;
      _targetEmail = '';
      _otpController.clear();
      _currentPasswordController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().currentProfile;
    final alreadyVerified = profile.hasVerifiedGoogleEmail;
    final coolingDown = profile.isGoogleEmailChangeCoolingDown;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          alreadyVerified ? 'Email Google Pemulihan' : 'Tautkan Email Google',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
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
                      color: alreadyVerified
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      alreadyVerified
                          ? Icons.verified_user_rounded
                          : Icons.mark_email_read_outlined,
                      size: 34,
                      color: alreadyVerified
                          ? const Color(0xFF059669)
                          : _primaryColor,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  alreadyVerified
                      ? 'Email Google Pemulihan'
                      : 'Tautkan Email Pemulihan',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Opsional. Email ini dipakai untuk menerima kode OTP 6 digit ketika lupa kata sandi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                if (alreadyVerified) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF059669),
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Email Google Aktif Saat Ini',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF065F46),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          profile.emailGoogle!,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF064E3B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Terverifikasi dan siap digunakan untuk reset password.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                if (_sent) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFC7D2FE)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isChangeMode
                              ? 'Kode OTP ganti email 6 digit telah dikirim ke email baru:'
                              : 'Kode OTP 6 digit telah dikirim ke:',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF3730A3),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _targetEmail,
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: Color(0xFF1E1B4B),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isChangeMode
                              ? 'Cek Kotak Masuk atau folder Spam. Selama belum diverifikasi, email lama tetap aktif.'
                              : 'Jika belum masuk di Kotak Masuk, cek folder Spam / Promosi. Kode berlaku 10 menit.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF4338CA),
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
                      prefixIcon: const Icon(Icons.password_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _verifyOtp,
                    style: FilledButton.styleFrom(
                      backgroundColor: _primaryColor,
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
                              Text('Memverifikasi...'),
                            ],
                          )
                        : Text(
                            _isChangeMode
                                ? 'Verifikasi & Ganti Email'
                                : 'Verifikasi dan Tautkan',
                            style: const TextStyle(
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
                            : () => _sendOtp(isResend: true),
                        child: Text(
                          _resendCooldown > 0
                              ? 'Kirim ulang ($_resendCooldown dtk)'
                              : 'Kirim ulang kode',
                        ),
                      ),
                      TextButton(
                        onPressed: _busy ? null : _cancelPending,
                        child: Text(
                          _isChangeMode ? 'Batalkan pergantian' : 'Ganti email',
                          style: const TextStyle(color: Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                ] else if (alreadyVerified) ...[
                  if (coolingDown)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            color: Color(0xFFD97706),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Batas Ganti Email (1x per 14 Hari)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Anda baru saja mengganti email Google. Perubahan berikutnya tersedia dalam ${profile.googleEmailChangeCooldownLabel ?? '14 hari'}. Jika mendesak, hubungi admin sekolah.',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFFB45309),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (!_showChangeForm)
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _showChangeForm = true),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primaryColor,
                        side: const BorderSide(
                          color: Color(0xFFC7D2FE),
                          width: 1.4,
                        ),
                        backgroundColor: const Color(0xFFEEF2FF),
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.sync_rounded, size: 20),
                      label: const Text(
                        'Ganti Email Google',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Ganti Email Google',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() {
                                          _showChangeForm = false;
                                          _currentPasswordController.clear();
                                        }),
                                child: const Text(
                                  'Batal',
                                  style: TextStyle(color: Color(0xFF64748B)),
                                ),
                              ),
                            ],
                          ),
                          const Text(
                            'Konfirmasi kata sandi akun saat ini dan verifikasi OTP pada email baru. Perubahan email dibatasi maksimal 1x per 14 hari (2 minggu).',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _currentPasswordController,
                            enabled: !_busy,
                            obscureText: !_showPassword,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'Kata Sandi Akun Saat Ini',
                              prefixIcon:
                                  const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _showPassword = !_showPassword,
                                ),
                                icon: Icon(
                                  _showPassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _emailController,
                            enabled: !_busy,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) {
                              if (!_busy) _sendOtp();
                            },
                            decoration: InputDecoration(
                              labelText: 'Alamat Email Google Baru',
                              hintText: 'emailbaru@gmail.com',
                              prefixIcon: const Icon(Icons.email_outlined),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: _busy ? null : () => _sendOtp(),
                            style: FilledButton.styleFrom(
                              backgroundColor: _primaryColor,
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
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
                                      Text('Mengirim Kode OTP...'),
                                    ],
                                  )
                                : const Text(
                                    'Kirim Kode OTP ke Email Baru',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                          ),
                        ],
                      ),
                    ),
                ] else ...[
                  TextField(
                    controller: _emailController,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (!_busy) _sendOtp();
                    },
                    decoration: InputDecoration(
                      labelText: 'Alamat Email Google',
                      hintText: 'nama@gmail.com',
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : () => _sendOtp(),
                    style: FilledButton.styleFrom(
                      backgroundColor: _primaryColor,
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
                              Text('Mengirim Kode OTP...'),
                            ],
                          )
                        : const Text(
                            'Kirim Kode Verifikasi',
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
