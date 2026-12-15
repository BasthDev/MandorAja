import 'package:supabase_flutter/supabase_flutter.dart';

String mapFriendlyError(Object error,
    {String fallback = 'Terjadi kesalahan. Silakan coba lagi.'}) {
  if (error is AuthException) {
    final msg = error.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return 'Email atau password salah. Silakan periksa kembali.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Email Anda belum diverifikasi. Silakan cek kotak masuk atau folder spam.';
    }
    if (msg.contains('user already registered') ||
        msg.contains('already exists')) {
      return 'Email ini sudah terdaftar. Silakan langsung masuk.';
    }
    if (msg.contains('password should be at least')) {
      return 'Password terlalu pendek. Gunakan minimal 6 karakter.';
    }
    if (msg.contains('rate limit') || msg.contains('too many requests')) {
      return 'Terlalu banyak percobaan. Silakan tunggu beberapa saat.';
    }
    if (msg.contains('invalid email')) {
      return 'Format email tidak valid.';
    }
    if (msg.contains('token') ||
        msg.contains('otp') ||
        msg.contains('expired')) {
      return 'Kode OTP salah atau sudah kedaluwarsa. Silakan kirim ulang kode.';
    }
    return 'Gagal memproses akun. Silakan periksa data Anda.';
  }

  if (error is PostgrestException) {
    final msg = error.message.toLowerCase();
    if (msg.contains('duplicate key') || msg.contains('unique')) {
      return 'Data sudah terdaftar sebelumnya.';
    }
    if (msg.contains('permission denied') ||
        msg.contains('row-level security')) {
      return 'Anda tidak memiliki izin untuk melakukan tindakan ini.';
    }
    if (msg.contains('maximum 3 pending survey')) {
      return 'Maksimal 3 permintaan survei aktif sekaligus.';
    }
    return 'Gagal memproses data. Silakan coba lagi.';
  }

  final raw = error.toString().toLowerCase();
  if (raw.contains('socketexception') ||
      raw.contains('failed host lookup') ||
      raw.contains('network')) {
    return 'Tidak ada koneksi internet. Periksa jaringan Anda.';
  }
  if (raw.contains('timeout')) {
    return 'Koneksi melambat. Silakan coba lagi.';
  }

  return fallback;
}
