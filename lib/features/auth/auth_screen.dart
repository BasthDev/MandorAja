import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_formatter.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/otp_pin_input.dart';
import '../../main.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  bool _isRegister = false;
  bool _isVerifyingOtp = false;
  bool _isLoading = false;
  bool _entered = false;
  String? _pendingEmail;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _entered = true);
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startCooldown([int seconds = 60]) {
    _cooldownTimer?.cancel();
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

  Future<void> _submit() async {
    if (_isLoading) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || !email.contains('@')) {
      _showError('Masukkan email yang valid');
      return;
    }
    if (password.length < 6) {
      _showError('Password minimal 6 karakter');
      return;
    }

    if (_isRegister) {
      final name = _nameController.text.trim();
      final normalizedPhone = normalizeIndonesianPhone(_phoneController.text);
      if (name.length < 2) {
        _showError('Nama lengkap minimal 2 karakter');
        return;
      }
      if (normalizedPhone == null) {
        _showError(
            'Masukkan nomor WhatsApp Indonesia yang valid (08xx / 628xx)');
        return;
      }

      setState(() => _isLoading = true);
      final res = await ref.read(supabaseServiceProvider).signUpWithEmail(
            email: email,
            password: password,
            fullName: name,
            normalizedPhone: normalizedPhone,
          );
      if (!mounted) return;
      setState(() => _isLoading = false);

      if (res.isErr) {
        _showError(res.errorOrNull ?? 'Pendaftaran gagal');
      } else {
        _nameController.clear();
        _phoneController.clear();
        _passwordController.clear();
        _otpController.clear();
        setState(() {
          _pendingEmail = email;
          _isVerifyingOtp = true;
          _isRegister = false;
        });
        _startCooldown(60);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kode OTP 6 digit telah dikirim ke $email.'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } else {
      setState(() => _isLoading = true);
      final res = await ref.read(supabaseServiceProvider).signInWithEmail(
            email: email,
            password: password,
          );
      if (!mounted) return;
      setState(() => _isLoading = false);

      if (res.isErr) {
        final errMsg = res.errorOrNull ?? 'Login gagal';
        if (errMsg.toLowerCase().contains('belum diverifikasi')) {
          setState(() {
            _pendingEmail = email;
            _isVerifyingOtp = true;
          });
          await ref.read(supabaseServiceProvider).resendEmailOtp(email);
          _startCooldown(60);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Email belum diverifikasi. Kode OTP baru telah dikirim ke $email.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          _showError(errMsg);
        }
      }
    }
  }

  Future<void> _verifyOtp() async {
    if (_isLoading || _pendingEmail == null) return;
    final token = _otpController.text.trim();
    if (token.length != 6) {
      _showError('Masukkan 6 digit kode OTP dari email Anda.');
      return;
    }

    setState(() => _isLoading = true);
    final res = await ref.read(supabaseServiceProvider).verifyEmailOtp(
          email: _pendingEmail!,
          token: token,
        );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res.isErr) {
      _showError(res.errorOrNull ?? 'Kode OTP salah atau kedaluwarsa.');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verifikasi berhasil! Memuat akun Anda...'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.darkNavy,
        ),
      );
    }
  }

  Future<void> _resendOtp() async {
    if (_isLoading || _resendCooldown > 0 || _pendingEmail == null) return;
    setState(() => _isLoading = true);
    final res =
        await ref.read(supabaseServiceProvider).resendEmailOtp(_pendingEmail!);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res.isErr) {
      _showError(res.errorOrNull ?? 'Gagal mengirim ulang kode OTP.');
      _startCooldown(60);
    } else {
      _startCooldown(60);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kode OTP baru telah dikirim ke email Anda.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.primaryRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedSlide(
                offset: (_entered || MediaQuery.disableAnimationsOf(context))
                    ? Offset.zero
                    : const Offset(0, 0.85),
                duration: const Duration(milliseconds: 550),
                curve: Curves.easeOutCubic,
                child: Column(
                  children: [
                    Image.asset('assets/logo.jpg', height: 220),
                    const SizedBox(height: 20),
                    AnimatedOpacity(
                      opacity: (_entered || MediaQuery.disableAnimationsOf(context))
                          ? 1.0
                          : 0.0,
                      duration: const Duration(milliseconds: 450),
                      child: Text(
                        _isVerifyingOtp
                            ? 'Verifikasi Email'
                            : (_isRegister
                                ? 'Daftar Akun MandorAja'
                                : 'Masuk ke MandorAja'),
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.darkNavy,
                                ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              AnimatedSlide(
                offset: (_entered || MediaQuery.disableAnimationsOf(context))
                    ? Offset.zero
                    : const Offset(0, 0.18),
                duration: const Duration(milliseconds: 550),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: (_entered || MediaQuery.disableAnimationsOf(context))
                      ? 1.0
                      : 0.0,
                  duration: const Duration(milliseconds: 450),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
              if (_isVerifyingOtp) ...[
                Text(
                  'Masukkan 6 digit kode OTP yang dikirim ke $_pendingEmail',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 16),
                OtpPinInput(
                  onChanged: (code) => _otpController.text = code,
                  onCompleted: (code) {
                    _otpController.text = code;
                    _verifyOtp();
                  },
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isLoading ? null : _verifyOtp,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Verifikasi'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed:
                      (_isLoading || _resendCooldown > 0) ? null : _resendOtp,
                  child: Text(
                    _resendCooldown > 0
                        ? 'Kirim ulang kode dalam ${_resendCooldown}s'
                        : 'Kirim Ulang Kode OTP',
                  ),
                ),
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => setState(() {
                            _isVerifyingOtp = false;
                            _otpController.clear();
                          }),
                  child: const Text('Kembali ke Halaman Masuk'),
                ),
              ] else ...[
                if (_isRegister) ...[
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor WhatsApp / HP',
                      hintText: '0812xxxxxxxx',
                      prefixIcon: Icon(Icons.phone_android),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(_isRegister ? 'Daftar' : 'Masuk'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => setState(() => _isRegister = !_isRegister),
                  child: Text(
                    _isRegister
                        ? 'Sudah punya akun? Masuk'
                        : 'Belum punya akun? Daftar sekarang',
                  ),
                ),
              ],
                    ],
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
