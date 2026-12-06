import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/supabase_config.dart';
import '../models/profile_model.dart';

class AuthService {
  final SupabaseClient _client = SupabaseConfig.client;

  // Stream perubahan status autentikasi Supabase
  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  // Mendapatkan profil pengguna saat ini
  Future<UserProfile?> getCurrentUserProfile() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;

      final res = await _client
          .from('profiles')
          .select('*, peserta_details(*), perusahaan_details(*)')
          .eq('id', user.id)
          .maybeSingle();

      if (res != null) {
        return UserProfile.fromJson(res);
      }

      // Jika profile belum terisi oleh trigger database, buat secara programatik
      final meta = user.userMetadata ?? {};
      final role = meta['role']?.toString().toLowerCase() ?? 'peserta';
      final nama = meta['nama_lengkap']?.toString() ??
          meta['full_name']?.toString() ??
          meta['name']?.toString() ??
          (user.email?.split('@').first ?? 'Pengguna');
      final avatarUrl = meta['avatar_url']?.toString() ?? meta['picture']?.toString();

      await _client.from('profiles').upsert({
        'id': user.id,
        'email': user.email ?? '',
        'nama_lengkap': nama,
        'role': role,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
      });

      if (role == 'peserta') {
        await _client.from('peserta_details').upsert({
          'user_id': user.id,
        }, onConflict: 'user_id');
      } else if (role == 'perusahaan') {
        await _client.from('perusahaan_details').upsert({
          'user_id': user.id,
          'nama_perusahaan': meta['nama_perusahaan']?.toString() ?? nama,
        }, onConflict: 'user_id');
      }

      final retryRes = await _client
          .from('profiles')
          .select('*, peserta_details(*), perusahaan_details(*)')
          .eq('id', user.id)
          .maybeSingle();

      if (retryRes != null) {
        return UserProfile.fromJson(retryRes);
      }
      return null;
    } catch (e) {
      debugPrint('Error getting current user profile: $e');
      return null;
    }
  }

  // Registrasi Pengguna Baru
  Future<AuthResponse> register({
    required String email,
    required String password,
    required String namaLengkap,
    required String role, // 'peserta' | 'perusahaan' | 'admin'
    String? namaPerusahaan,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'nama_lengkap': namaLengkap,
        'role': role,
        if (namaPerusahaan != null) 'nama_perusahaan': namaPerusahaan,
      },
    );

    final user = response.user;
    if (user != null) {
      try {
        await _client.from('profiles').upsert({
          'id': user.id,
          'email': email,
          'nama_lengkap': namaLengkap,
          'role': role,
        });

        if (role == 'peserta') {
          await _client.from('peserta_details').upsert({
            'user_id': user.id,
          }, onConflict: 'user_id');
        } else if (role == 'perusahaan') {
          await _client.from('perusahaan_details').upsert({
            'user_id': user.id,
            'nama_perusahaan': namaPerusahaan ?? namaLengkap,
          }, onConflict: 'user_id');
        }
      } catch (e) {
        debugPrint('Upsert profile post-signup notice: $e');
      }
    }

    return response;
  }

  // Cek apakah email sudah pernah terdaftar di database Supabase.
  // Mengembalikan true (sudah terdaftar), false (belum pernah registrasi), atau null (gagal cek / offline).
  Future<bool?> checkEmailRegistered(String email) async {
    try {
      final res = await _client
          .rpc('check_email_registered', params: {'check_email': email.trim()})
          .timeout(const Duration(seconds: 4));
      if (res is bool) return res;
      return null;
    } catch (e) {
      debugPrint('checkEmailRegistered notice: $e');
      return null;
    }
  }

  // Login Pengguna (Untuk pengguna yang sudah pernah registrasi)
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    // Catat riwayat login berkelanjutan di tabel profiles
    if (response.user != null) {
      try {
        await _client.rpc('record_user_login').timeout(const Duration(seconds: 3));
      } catch (e) {
        debugPrint('record_user_login notice: $e');
      }
    }

    return response;
  }

  // Login / Daftar dengan Google OAuth resmi Supabase
  Future<bool> signInWithGoogle({String? role}) async {
    final String redirectUrl = kIsWeb
        ? '${Uri.base.origin}/'
        : 'io.supabase.flutter://login-callback/';

    return await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: redirectUrl,
      authScreenLaunchMode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      queryParams: role != null ? {'role': role} : null,
    );
  }

  // Logout
  Future<void> logout() async {
    await _client.auth.signOut();
  }

  // Update Data Profil Peserta
  Future<void> updatePesertaProfile({
    required String nim,
    required String programStudi,
    required String universitas,
    required String alamat,
    double? ipk,
    required List<String> keahlian,
    String? cvUrl,
    required String namaLengkap,
    String? nomorTelepon,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw Exception("Tidak terautentikasi");

    // Update profiles
    await _client.from('profiles').update({
      'nama_lengkap': namaLengkap,
      'nomor_telepon': nomorTelepon,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', uid);

    // Update peserta_details
    await _client.from('peserta_details').update({
      'nim': nim,
      'program_studi': programStudi,
      'universitas': universitas,
      'alamat': alamat,
      if (ipk != null) 'ipk': ipk,
      'keahlian': keahlian,
      if (cvUrl != null) 'cv_url': cvUrl,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('user_id', uid);
  }

  // Update Data Profil Perusahaan
  Future<void> updatePerusahaanProfile({
    required String namaPerusahaan,
    String? industri,
    String? alamat,
    String? website,
    String? deskripsi,
    String? nomorTelepon,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw Exception("Tidak terautentikasi");

    // Update profiles
    await _client.from('profiles').update({
      'nama_lengkap': namaPerusahaan,
      'nomor_telepon': nomorTelepon,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', uid);

    // Update perusahaan_details
    await _client.from('perusahaan_details').update({
      'nama_perusahaan': namaPerusahaan,
      'industri': industri,
      'alamat': alamat,
      'website': website,
      'deskripsi': deskripsi,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('user_id', uid);
  }
}
