import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_formatter.dart';
import '../../core/widgets/fade_slide_in.dart';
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
  bool _isRegister = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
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
        _showError('Masukkan nomor WhatsApp Indonesia yang valid (08xx / 628xx)');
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pendaftaran berhasil! Silakan cek email jika perlu konfirmasi.')),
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
        _showError(res.errorOrNull ?? 'Login gagal');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceWhite,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  beginOffset: const Offset(0, -24),
                  child: Column(
                    children: [
                      Image.asset('assets/splash.jpg', height: 120),
                      const SizedBox(height: 20),
                      Text(
                        _isRegister ? 'Daftar Akun MandorAja' : 'Masuk ke MandorAja',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.darkNavy,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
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
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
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
            ),
          ),
        ),
      ),
    );
  }
}
