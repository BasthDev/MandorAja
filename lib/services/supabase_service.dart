import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_constants.dart';
import '../core/types/service_result.dart';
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
      return ServiceErr('Gagal memuat peran pengguna: $e');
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
      return ServiceErr('Login gagal: $e');
    }
  }

  Future<ServiceResult<void>> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required String normalizedPhone,
  }) async {
    try {
      await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone': normalizedPhone,
        },
      );
      return const ServiceOk(null);
    } catch (e) {
      return ServiceErr('Pendaftaran gagal: $e');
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
      return ServiceErr('Gagal memuat daftar proyek: $e');
    }
  }

  Future<ServiceResult<void>> createProjectRequest({
    required String title,
    required String category,
    required String description,
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return const ServiceErr('Sesi tidak ditemukan');
      if (!AppConstants.isWithinIndonesiaBounds(latitude, longitude)) {
        return const ServiceErr('Lokasi proyek harus berada di wilayah Indonesia');
      }

      // Column-level INSERT matching PLAN.md RLS policy
      await _client.from('projects').insert({
        'client_id': user.id,
        'title': title.trim(),
        'category': category.trim(),
        'description': description.trim(),
        'address': address.trim(),
        'latitude': latitude,
        'longitude': longitude,
      });

      return const ServiceOk(null);
    } catch (e) {
      return ServiceErr('Gagal membuat permintaan survei: $e');
    }
  }

  Future<ServiceResult<void>> approveQuotation(String quotationId) async {
    try {
      await _client.rpc('rpc_approve_quotation', params: {
        'p_quotation_id': quotationId,
      });
      return const ServiceOk(null);
    } catch (e) {
      return ServiceErr('Gagal menyetujui RAB: $e');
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
      return ServiceErr('Gagal meminta revisi RAB: $e');
    }
  }
}
