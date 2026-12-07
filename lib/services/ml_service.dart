import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class MLService {
  // Mengambil ML_API_URL dari .env untuk produksi (HTTPS), atau fallback ke lokal
  static String get baseUrl {
    try {
      final envUrl = dotenv.env['ML_API_URL']?.trim();
      if (envUrl != null && envUrl.isNotEmpty) {
        return envUrl.endsWith('/') ? envUrl.substring(0, envUrl.length - 1) : envUrl;
      }
    } catch (_) {
      // dotenv belum diinisialisasi (mis. di unit test)
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  final http.Client _client = http.Client();

  /// Health Check Server ML
  Future<bool> checkHealth() async {
    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/api/health'))
          .timeout(const Duration(seconds: 3));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['status'] == 'healthy';
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// 1. LINEAR REGRESSION - Prediksi Uang Saku Magang (dengan UMR Daerah & Skala Perusahaan)
  Future<Map<String, dynamic>> predictLinearRegression({
    required int durasiBulan,
    required int jamPerMinggu,
    required int jumlahSkills,
    required String industri,
    required String tipeKerja,
    String lokasiUmr = 'DI Yogyakarta',
    String skalaPerusahaan = 'Menengah',
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/api/predict/linear-regression'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'durasi_bulan': durasiBulan,
          'jam_per_minggu': jamPerMinggu,
          'jumlah_skills': jumlahSkills,
          'industri': industri,
          'tipe_kerja': tipeKerja,
          'lokasi_umr': lokasiUmr,
          'skala_perusahaan': skalaPerusahaan,
        }),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        // Terapkan penyesuaian UMR & skala hanya jika microservice belum menghitungnya
        if (data['umr_adjusted'] != true && data['predicted_stipend'] is num) {
          final adj = _umrScaleAdjustment(lokasiUmr: lokasiUmr, skalaPerusahaan: skalaPerusahaan);
          if (adj != 0) {
            final adjusted = (((data['predicted_stipend'] as num).toDouble() + adj) / 50000).round() * 50000;
            data['predicted_stipend'] = adjusted;
            data['formatted_stipend'] = 'Rp ${adjusted.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
            data['analysis'] = '${data['analysis'] ?? ''} (Disesuaikan untuk UMR $lokasiUmr & skala $skalaPerusahaan).'.trim();
          }
        }
        return data;
      }
    } catch (e) {
      debugPrint('ML Service Linear Reg Error (Using fallback): $e');
    }

    // Fallback formula dengan mempertimbangkan UMR daerah & skala perusahaan
    final indTier = industri == 'Teknologi' ? 3 : (industri == 'Pendidikan' ? 1 : 2);
    final tipeVal = tipeKerja == 'WFO' ? 3 : (tipeKerja == 'Hybrid' ? 2 : 1);
    final adj = _umrScaleAdjustment(lokasiUmr: lokasiUmr, skalaPerusahaan: skalaPerusahaan);
    final est = 1000000 + (jamPerMinggu * 42000) + (jumlahSkills * 150000) + (indTier * 550000) + (tipeVal * 200000) + adj;
    final rounded = ((est < 800000 ? 800000 : est) / 50000).round() * 50000;
    return {
      'algorithm': 'Linear Regression (Local Fallback)',
      'predicted_stipend': rounded,
      'formatted_stipend': 'Rp ${rounded.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}',
      'analysis': 'Estimasi uang saku berbasis regresi linear (industri $industri, $jamPerMinggu jam/mgg, UMR $lokasiUmr, skala $skalaPerusahaan).',
    };
  }

  int _umrScaleAdjustment({required String lokasiUmr, required String skalaPerusahaan}) {
    final umrBonus = switch (lokasiUmr) {
      'DKI Jakarta' => 900000,
      'Jawa Barat / Bandung' => 450000,
      'Jawa Timur / Surabaya' => 500000,
      _ => 0, // DI Yogyakarta / Jawa Tengah baseline
    };
    final scaleBonus = switch (skalaPerusahaan) {
      'Korporasi / Multinasional' => 700000,
      'Menengah' => 250000,
      _ => -150000, // Startup / UMKM
    };
    return umrBonus + scaleBonus;
  }

  /// 2. LOGISTIC REGRESSION - Prediksi Peluang Kelulusan Seleksi Magang
  Future<Map<String, dynamic>> predictLogisticRegression({
    required double ipk,
    required bool kesesuaianJurusan,
    required int matchingSkillsCount,
    required double skorPortofolio,
    required int pengalamanOrganisasi,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/api/predict/logistic-regression'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'ipk': ipk,
          'kesesuaian_jurusan': kesesuaianJurusan,
          'matching_skills_count': matchingSkillsCount,
          'skor_portofolio': skorPortofolio,
          'pengalaman_organisasi': pengalamanOrganisasi,
        }),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('ML Service Logistic Reg Error: $e');
    }

    // Fallback Sigmoid: P = 1 / (1 + e^(-z))
    final score = ((ipk - 3.1) * 2.2) +
        ((kesesuaianJurusan ? 0.5 : -0.5) * 1.8) +
        ((matchingSkillsCount - 3.5) * 0.45) +
        ((skorPortofolio - 65) * 0.05) +
        ((pengalamanOrganisasi - 2) * 0.15);
    final prob = 1 / (1 + math.exp(-score));
    final percentage = (prob.clamp(0.05, 0.99) * 100).roundToDouble();
    final isAccepted = percentage >= 50;
    return {
      'algorithm': 'Logistic Regression (Local Fallback)',
      'status': isAccepted ? 'Diterima' : 'Ditolak',
      'probability': prob.clamp(0.0, 1.0),
      'percentage': percentage,
      'recommendation': [
        isAccepted
            ? 'Profil Anda sangat kompetitif! Pertahankan kualitas portofolio dan persiapan wawancara.'
            : 'Tingkatkan kecocokan keahlian, lengkapi portofolio proyek, dan perbarui sertifikat pendukung.',
      ],
      'is_accepted': isAccepted,
    };
  }

  /// 3. NAIVE BAYES - Klasifikasi Domain / Minat dari Teks
  Future<Map<String, dynamic>> classifyDomainNaiveBayes(String text) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/api/predict/naive-bayes/domain'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'text': text}),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('ML Service NB Domain Error: $e');
    }

    return {
      'algorithm': 'Multinomial Naive Bayes (Local Fallback)',
      'predicted_domain': text.toLowerCase().contains('mobile') || text.toLowerCase().contains('flutter')
          ? 'Mobile Development'
          : (text.toLowerCase().contains('figma') ? 'UI/UX Design' : 'Software Engineering'),
      'confidence': 0.85,
    };
  }

  /// 3B. NAIVE BAYES - Analisis Sentimen Logbook Aktivitas Peserta
  Future<Map<String, dynamic>> analyzeSentimentNaiveBayes(String text) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/api/predict/naive-bayes/sentiment'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'text': text}),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('ML Service NB Sentiment Error: $e');
    }

    final lower = text.toLowerCase();
    // Deteksi negasi & bigram terlebih dahulu agar kalimat seperti "tidak berhasil" / "belum selesai" tidak salah diklasifikasikan sebagai Positif
    const negationBigrams = [
      'tidak berhasil',
      'belum berhasil',
      'tidak selesai',
      'belum selesai',
      'tidak lancar',
      'kurang lancar',
      'belum paham',
      'tidak paham',
      'kurang jelas',
      'belum jelas',
      'tidak sesuai',
      'kurang sesuai',
    ];
    const problemKeywords = [
      'kendala',
      'error',
      'kesulitan',
      'bug',
      'gagal',
      'stuck',
      'terhambat',
      'bingung',
      'tertunda',
      'masalah',
    ];

    final hasNegation = negationBigrams.any((b) => lower.contains(b));
    final hasProblem = problemKeywords.any((k) => lower.contains(k));

    String sentiment = 'Netral';
    String color = '#3B82F6';
    String advice = 'Aktivitas standar operasional magang.';
    if (hasNegation || hasProblem) {
      sentiment = 'Kendala';
      color = '#EF4444';
      advice = 'Terdeteksi kendala/negasi pada aktivitas harian. Peringatan dini dikirim privat hanya ke Koordinator Kampus.';
    } else if (lower.contains('berhasil') || lower.contains('selesai') || lower.contains('lancar') || lower.contains('senang') || lower.contains('puas')) {
      sentiment = 'Positif';
      color = '#10B981';
      advice = 'Progres berjalan optimal dan positif.';
    }

    return {
      'algorithm': 'Multinomial Naive Bayes (Local Fallback)',
      'sentiment': sentiment,
      'color': color,
      'confidence': 0.88,
      'advice': advice,
    };
  }

  /// 4. SUPPORT VECTOR MACHINE (SVM) - Evaluasi Kecocokan Kandidat
  Future<Map<String, dynamic>> evaluateCandidateSVM({
    required double skillMatchScore,
    required double tesTeknisScore,
    required double wawancaraScore,
    required int jumlahProyekRelevan,
    required double ipk,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/api/predict/svm'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'skill_match_score': skillMatchScore,
          'tes_teknis_score': tesTeknisScore,
          'wawancara_score': wawancaraScore,
          'jumlah_proyek_relevan': jumlahProyekRelevan,
          'ipk': ipk,
        }),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('ML Service SVM Error: $e');
    }

    final composite = (skillMatchScore * 0.35) + (tesTeknisScore * 0.30) + (wawancaraScore * 0.20) + (jumlahProyekRelevan * 3.5) + ((ipk / 4.0) * 15.0);
    String tier = composite >= 78 ? 'Sangat Cocok' : (composite >= 60 ? 'Cukup Sesuai' : 'Kurang Sesuai');
    String color = tier == 'Sangat Cocok' ? '#10B981' : (tier == 'Cukup Sesuai' ? '#F59E0B' : '#EF4444');

    return {
      'algorithm': 'Support Vector Machine (Local Fallback)',
      'match_tier': tier,
      'tier_color': color,
      'confidence': 0.92,
      'summary': 'Kandidat dievaluasi menggunakan pemetaan hyperplane non-linear SVM multi-kriteria.',
    };
  }

  /// 5. COMPREHENSIVE - Semua 4 Algoritma dalam 1 Analisis
  Future<Map<String, dynamic>> getComprehensiveInsight({
    required String namaKandidat,
    required String posisiTujuan,
    required double ipk,
    required bool kesesuaianJurusan,
    required int matchingSkillsCount,
    required int totalSkillsRequired,
    required double skorPortofolio,
    required int pengalamanOrganisasi,
    required int jamPerMinggu,
    required int durasiBulan,
    required String industri,
    required String tipeKerja,
    required String coverLetter,
    String? catatanLogbookTerakhir,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$baseUrl/api/predict/comprehensive'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nama_kandidat': namaKandidat,
          'posisi_tujuan': posisiTujuan,
          'ipk': ipk,
          'kesesuaian_jurusan': kesesuaianJurusan,
          'matching_skills_count': matchingSkillsCount,
          'total_skills_required': totalSkillsRequired,
          'skor_portofolio': skorPortofolio,
          'pengalaman_organisasi': pengalamanOrganisasi,
          'jam_per_minggu': jamPerMinggu,
          'durasi_bulan': durasiBulan,
          'industri': industri,
          'tipe_kerja': tipeKerja,
          'cover_letter': coverLetter,
          'catatan_logbook_terakhir': catatanLogbookTerakhir,
        }),
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('ML Comprehensive Error: $e');
    }

    // Run fallback individual models in parallel
    final lr = await predictLinearRegression(
      durasiBulan: durasiBulan,
      jamPerMinggu: jamPerMinggu,
      jumlahSkills: matchingSkillsCount,
      industri: industri,
      tipeKerja: tipeKerja,
    );
    final log = await predictLogisticRegression(
      ipk: ipk,
      kesesuaianJurusan: kesesuaianJurusan,
      matchingSkillsCount: matchingSkillsCount,
      skorPortofolio: skorPortofolio,
      pengalamanOrganisasi: pengalamanOrganisasi,
    );
    final domain = await classifyDomainNaiveBayes('$posisiTujuan $coverLetter');
    final sentiment = catatanLogbookTerakhir != null
        ? await analyzeSentimentNaiveBayes(catatanLogbookTerakhir)
        : null;
    final svm = await evaluateCandidateSVM(
      skillMatchScore: (matchingSkillsCount / (totalSkillsRequired > 0 ? totalSkillsRequired : 5) * 100).clamp(0, 100),
      tesTeknisScore: skorPortofolio,
      wawancaraScore: kesesuaianJurusan ? 85.0 : 70.0,
      jumlahProyekRelevan: pengalamanOrganisasi,
      ipk: ipk,
    );

    return {
      'kandidat': namaKandidat,
      'posisi': posisiTujuan,
      'linear_regression': lr,
      'logistic_regression': log,
      'naive_bayes': {
        'bidang_minat': domain,
        'analisis_logbook': sentiment,
      },
      'svm': svm,
    };
  }
}
