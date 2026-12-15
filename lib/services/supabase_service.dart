import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_constants.dart';
import '../core/types/service_result.dart';
import '../core/utils/error_mapper.dart';
import '../models/project_model.dart';

class SupabaseService {
  SupabaseService(this._client);

  final SupabaseClient _client;

  Future<ServiceResult<UserRole?>> getCurrentUserRole() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return const ServiceOk(null);

      final data = await _client
          .from('profiles')
          .select('role, is_active')
          .eq('id', user.id)
          .maybeSingle();

      if (data == null || data['is_active'] != true) {
        return const ServiceOk(null);
      }

      final roleStr = data['role'] as String;
      return switch (roleStr) {
        'client' => const ServiceOk(UserRole.client),
        'mandor' => const ServiceOk(UserRole.mandor),
        'admin' => const ServiceOk(UserRole.admin),
        _ => const ServiceOk(null),
      };
    } catch (e) {
      return ServiceErr(
          mapFriendlyError(e, fallback: 'Gagal memuat peran pengguna.'));
    }
  }

  Future<String?> getCurrentUserName() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;
      final data = await _client
          .from('profiles')
          .select('full_name')
          .eq('id', user.id)
          .maybeSingle();
      return data?['full_name'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<ServiceResult<void>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return const ServiceOk(null);
    } catch (e) {
      return ServiceErr(
          mapFriendlyError(e, fallback: 'Login gagal. Silakan coba lagi.'));
    }
  }

  Future<ServiceResult<void>> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required String normalizedPhone,
  }) async {
    try {
      final res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone': normalizedPhone,
        },
      );

      // Supabase returns a fake success for already-registered emails and
      // sends no OTP, which would leave the user stuck on the OTP screen.
      final identities = res.user?.identities;
      if (identities != null && identities.isEmpty) {
        return const ServiceErr(
            'Email ini sudah terdaftar. Silakan langsung masuk.');
      }

      return const ServiceOk(null);
    } catch (e) {
      return ServiceErr(mapFriendlyError(e,
          fallback: 'Pendaftaran gagal. Silakan coba lagi.'));
    }
  }

  Future<ServiceResult<void>> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    try {
      await _client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.signup,
      );
      return const ServiceOk(null);
    } catch (e) {
      return ServiceErr(mapFriendlyError(e,
          fallback: 'Kode OTP salah atau sudah kedaluwarsa.'));
    }
  }

  Future<ServiceResult<void>> resendEmailOtp(String email) async {
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
      );
      return const ServiceOk(null);
    } catch (e) {
      return ServiceErr(
          mapFriendlyError(e, fallback: 'Gagal mengirim ulang kode OTP.'));
    }
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<ServiceResult<List<ProjectModel>>> fetchProjects() async {
    try {
      final rows = await _client
          .from('projects')
          .select()
          .order('created_at', ascending: false);

      final list = (rows as List<dynamic>)
          .map((e) => ProjectModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return ServiceOk(list);
    } catch (e) {
      return ServiceErr(
          mapFriendlyError(e, fallback: 'Gagal memuat daftar proyek.'));
    }
  }

  Future<List<String>> getSignedPhotoUrls(List<String> paths) async {
    if (paths.isEmpty) return [];
    final urls = <String>[];
    for (final path in paths) {
      try {
        final url = await _client.storage
            .from(AppConstants.bucketProjectPhotos)
            .createSignedUrl(path, 3600);
        urls.add(url);
      } catch (_) {}
    }
    return urls;
  }

  Future<ServiceResult<void>> createProjectRequest({
    required String title,
    required String category,
    required String description,
    required String address,
    required double latitude,
    required double longitude,
    List<XFile> photos = const [],
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return const ServiceErr('Sesi tidak ditemukan');
      if (!AppConstants.isWithinIndonesiaBounds(latitude, longitude)) {
        return const ServiceErr(
            'Lokasi proyek harus berada di wilayah Indonesia');
      }

      // Column-level INSERT matching PLAN.md RLS policy
      final inserted = await _client
          .from('projects')
          .insert({
            'client_id': user.id,
            'title': title.trim(),
            'category': category.trim(),
            'description': description.trim(),
            'address': address.trim(),
            'latitude': latitude,
            'longitude': longitude,
          })
          .select('id')
          .single();

      final projectId = inserted['id'] as String;

      if (photos.isNotEmpty) {
        final uploadedPaths = <String>[];
        try {
          for (var i = 0; i < photos.length; i++) {
            final file = File(photos[i].path);
            final path =
                '$projectId/${user.id}/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
            await _client.storage
                .from(AppConstants.bucketProjectPhotos)
                .upload(
                  path,
                  file,
                  fileOptions: const FileOptions(contentType: 'image/jpeg'),
                );
            uploadedPaths.add(path);
          }
          await _client
              .from('projects')
              .update({'photo_paths': uploadedPaths}).eq('id', projectId);
        } catch (uploadErr) {
          debugPrint('Photo upload failed, rolling back project: $uploadErr');
          try {
            await _client.from('projects').delete().eq('id', projectId);
          } catch (_) {}
          return ServiceErr(
            mapFriendlyError(
              uploadErr,
              fallback: 'Gagal mengunggah foto. Pengajuan survei dibatalkan.',
            ),
          );
        }
      }

      return const ServiceOk(null);
    } catch (e) {
      debugPrint('createProjectRequest error: $e');
      return ServiceErr(
          mapFriendlyError(e, fallback: 'Gagal membuat permintaan survei.'));
    }
  }

  Future<ServiceResult<void>> approveQuotation(String quotationId) async {
    try {
      await _client.rpc('rpc_approve_quotation', params: {
        'p_quotation_id': quotationId,
      });
      return const ServiceOk(null);
    } catch (e) {
      return ServiceErr(mapFriendlyError(e, fallback: 'Gagal menyetujui RAB.'));
    }
  }

  Future<ServiceResult<void>> requestQuotationRevision({
    required String quotationId,
    required String notes,
  }) async {
    try {
      await _client.rpc('rpc_request_revision', params: {
        'p_quotation_id': quotationId,
        'p_notes': notes.trim(),
      });
      return const ServiceOk(null);
    } catch (e) {
      return ServiceErr(
          mapFriendlyError(e, fallback: 'Gagal meminta revisi RAB.'));
    }
  }
}
