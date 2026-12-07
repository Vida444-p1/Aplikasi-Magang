import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/supabase_config.dart';
import '../models/vacancy_model.dart';

class VacancyService {
  final SupabaseClient _client = SupabaseConfig.client;

  // In-memory static storage (kosong di awal; hanya berisi lowongan yang dibuat perusahaan)
  static final List<VacancyModel> _mockVacancies = [];

  // Mengambil daftar lowongan dengan filter & pencarian (timeout 2 detik jika network offline/gagal)
  Future<List<VacancyModel>> getVacancies({
    String? keyword,
    String? lokasi,
    String? bidang,
    String? sistemKerja,
  }) async {
    try {
      var query = _client.from('lowongan').select('*, perusahaan:perusahaan_id(nama_perusahaan, alamat)');

      if (keyword != null && keyword.trim().isNotEmpty) {
        query = query.or('posisi.ilike.%$keyword%,deskripsi.ilike.%$keyword%');
      }
      if (lokasi != null && lokasi.trim().isNotEmpty && lokasi != 'Semua') {
        query = query.ilike('lokasi', '%$lokasi%');
      }
      if (bidang != null && bidang.trim().isNotEmpty && bidang != 'Semua') {
        query = query.eq('bidang', bidang);
      }
      if (sistemKerja != null && sistemKerja.trim().isNotEmpty && sistemKerja != 'Semua') {
        query = query.eq('sistem_kerja', sistemKerja.toLowerCase());
      }

      final res = await query.order('created_at', ascending: false).timeout(const Duration(seconds: 2));
      final list = (res as List).map((e) => VacancyModel.fromJson(e)).toList();
      if (list.isNotEmpty) return list;
    } catch (e) {
      debugPrint('Supabase getVacancies notice: $e. Menggunakan data memori lokal.');
    }
    return _filterMock(keyword: keyword, lokasi: lokasi, bidang: bidang, sistemKerja: sistemKerja);
  }

  // Mengambil detail lowongan berdasarkan ID
  Future<VacancyModel?> getVacancyById(String id) async {
    try {
      final res = await _client
          .from('lowongan')
          .select('*, perusahaan:perusahaan_id(nama_perusahaan, alamat)')
          .eq('id', id)
          .maybeSingle()
          .timeout(const Duration(seconds: 6));

      if (res != null) {
        return VacancyModel.fromJson(res);
      }
    } catch (e) {
      debugPrint('getVacancyById notice: $e');
    }
    final match = _mockVacancies.where((element) => element.id == id);
    if (match.isNotEmpty) return match.first;
    return null;
  }

  // Mengambil lowongan milik perusahaan tertentu
  Future<List<VacancyModel>> getCompanyVacancies(String perusahaanId) async {
    try {
      final res = await _client
          .from('lowongan')
          .select('*, perusahaan:perusahaan_id(nama_perusahaan, alamat)')
          .eq('perusahaan_id', perusahaanId)
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 4));

      final list = (res as List).map((e) => VacancyModel.fromJson(e)).toList();
      return list;
    } catch (e) {
      debugPrint('getCompanyVacancies notice: $e');
    }
    if (perusahaanId.contains('per-')) {
      return List.from(_mockVacancies);
    }
    return [];
  }

  // Tambah lowongan baru (Cepat, aman, sinkron ID Supabase antara Web & Mobile)
  Future<void> createVacancy(VacancyModel vacancy) async {
    // 1. Simpan langsung ke memori lokal
    _mockVacancies.insert(0, vacancy);

    // 2. Upayakan simpan ke Supabase jika terhubung & perbarui ID lokal dengan UUID asli
    try {
      final inserted = await _client
          .from('lowongan')
          .insert(vacancy.toJson())
          .select('*, perusahaan:perusahaan_id(nama_perusahaan, alamat)')
          .single()
          .timeout(const Duration(seconds: 3));
      final savedModel = VacancyModel.fromJson(inserted);
      final idx = _mockVacancies.indexWhere((v) => v.id == vacancy.id);
      if (idx != -1) {
        _mockVacancies[idx] = savedModel;
      }
    } catch (e) {
      debugPrint('Penyimpanan online Supabase dilewati (mode offline/mock aktif): $e');
    }
  }

  // Perbarui lowongan
  Future<void> updateVacancy(String id, VacancyModel vacancy) async {
    final idx = _mockVacancies.indexWhere((v) => v.id == id);
    if (idx != -1) {
      _mockVacancies[idx] = vacancy;
    }
    try {
      await _client
          .from('lowongan')
          .update(vacancy.toJson())
          .eq('id', id)
          .timeout(const Duration(seconds: 2));
    } catch (e) {
      debugPrint('updateVacancy notice: $e');
    }
  }

  // Hapus lowongan
  Future<void> deleteVacancy(String id) async {
    _mockVacancies.removeWhere((v) => v.id == id);
    try {
      await _client
          .from('lowongan')
          .delete()
          .eq('id', id)
          .timeout(const Duration(seconds: 2));
    } catch (e) {
      debugPrint('deleteVacancy notice: $e');
    }
  }

  // Helper filter data lokal
  List<VacancyModel> _filterMock({String? keyword, String? lokasi, String? bidang, String? sistemKerja}) {
    var result = List<VacancyModel>.from(_mockVacancies);

    if (keyword != null && keyword.trim().isNotEmpty) {
      final q = keyword.toLowerCase();
      result = result.where((v) =>
        v.posisi.toLowerCase().contains(q) ||
        (v.namaPerusahaan ?? '').toLowerCase().contains(q) ||
        v.deskripsi.toLowerCase().contains(q)
      ).toList();
    }
    if (sistemKerja != null && sistemKerja != 'Semua' && sistemKerja.trim().isNotEmpty) {
      result = result.where((v) => v.sistemKerja.toLowerCase() == sistemKerja.toLowerCase()).toList();
    }
    if (lokasi != null && lokasi != 'Semua' && lokasi.trim().isNotEmpty) {
      result = result.where((v) => v.lokasi.toLowerCase().contains(lokasi.toLowerCase())).toList();
    }
    if (bidang != null && bidang != 'Semua' && bidang.trim().isNotEmpty) {
      result = result.where((v) => v.bidang.toLowerCase() == bidang.toLowerCase()).toList();
    }
    return result;
  }
}
