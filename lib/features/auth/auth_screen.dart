import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_formatter.dart';
import '../../main.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _otpSent = false;
  bool _isLoading = false;
  String? _normalizedPhone;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (_isLoading) return;
    final normalized = normalizeIndonesianPhone(_phoneController.text);
    if (normalized == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nomor HP Indonesia yang valid (08xx / 628xx)')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final res = await ref.read(supabaseServiceProvider).signInWithPhoneOtp(normalized);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res.isOk) {
      setState(() {
        _otpSent = true;
        _normalizedPhone = normalized;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorOrNull ?? 'Gagal mengirim OTP')),
      );
    }
  }

  Future<void> _verifyOtp() async {
    if (_isLoading || _normalizedPhone == null) return;
    final token = _otpController.text.trim();
    if (token.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan kode OTP yang valid')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final res = await ref.read(supabaseServiceProvider).verifyPhoneOtp(
          normalizedPhone: _normalizedPhone!,
          token: token,
        );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res.isErr) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorOrNull ?? 'OTP salah')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceWhite,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Image.asset('assets/splash.jpg', height: 140),
              const SizedBox(height: 24),
              Text(
                _otpSent ? 'Verifikasi OTP' : 'Masuk ke MandorAja',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.darkNavy,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (!_otpSent) ...[
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp / HP',
                    hintText: '0812xxxxxxxx',
                    prefixIcon: Icon(Icons.phone_android),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isLoading ? null : _sendOtp,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Kirim Kode OTP'),
                ),
              ] else ...[
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Kode OTP',
                    hintText: '6 digit kode OTP',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isLoading ? null : _verifyOtp,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Verifikasi & Masuk'),
                ),
                TextButton(
                  onPressed: _isLoading ? null : () => setState(() => _otpSent = false),
                  child: const Text('Ganti Nomor HP'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
