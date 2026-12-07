import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/activity_model.dart';

/// Layanan integrasi Google Gemini AI API (Generative AI)
/// untuk pembuatan draf lowongan otomatis dan ringkasan progres logbook.
class GeminiService {
  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent';

  String get _apiKey {
    try {
      final raw = dotenv.env['GEMINI_API_KEY']?.trim() ?? '';
      return raw.replaceAll('"', '').replaceAll("'", '');
    } catch (_) {
      return '';
    }
  }

  bool get isConfigured => _apiKey.isNotEmpty;

  Future<String?> _callGemini(String prompt) async {
    if (!isConfigured) return null;

    try {
      final response = await http
          .post(
            Uri.parse('$_endpoint?key=$_apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'temperature': 0.4,
                'maxOutputTokens': 700,
              },
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final candidates = data['candidates'] as List<dynamic>?;
        if (candidates != null && candidates.isNotEmpty) {
          final parts = candidates[0]['content']?['parts'] as List<dynamic>?;
          if (parts != null && parts.isNotEmpty) {
            return parts[0]['text']?.toString().trim();
          }
        }
      } else {
        debugPrint('Gemini API HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      debugPrint('Gemini API call error: $e');
    }
    return null;
  }

  /// 1. Generate Draf Lowongan Magang Otomatis (Perusahaan)
  /// Mengembalikan map {deskripsi, tanggung_jawab, persyaratan, source}
  Future<Map<String, String>> generateVacancyDraft({
    required String posisi,
    required String bidang,
    required String sistemKerja,
    required int durasiBulan,
  }) async {
    final prompt = '''
Buatkan draf lowongan magang profesional dalam bahasa Indonesia untuk posisi "$posisi" di bidang "$bidang" (sistem kerja: ${sistemKerja.toUpperCase()}, durasi: $durasiBulan bulan).
Balas HANYA dalam format JSON valid tanpa markdown dengan 3 key berikut:
{
  "deskripsi": "2-3 kalimat ringkas tujuan posisi magang ini",
  "tanggung_jawab": "3-4 poin bullet menggunakan simbol • dipisahkan baris baru",
  "persyaratan": "3-4 poin bullet menggunakan simbol • dipisahkan baris baru, sertakan kata kunci skill teknis yang relevan"
}
''';

    final raw = await _callGemini(prompt);
    if (raw != null && raw.isNotEmpty) {
      try {
        final cleaned = raw
            .replaceAll('```json', '')
            .replaceAll('```', '')
            .trim();
        final parsed = jsonDecode(cleaned) as Map<String, dynamic>;
        return {
          'deskripsi': parsed['deskripsi']?.toString() ?? '',
          'tanggung_jawab': parsed['tanggung_jawab']?.toString() ?? '',
          'persyaratan': parsed['persyaratan']?.toString() ?? '',
          'source': 'Gemini 3.5 Flash-Lite API',
        };
      } catch (e) {
        debugPrint('Gemini JSON parse fallback: $e');
      }
    }

    // Smart fallback jika GEMINI_API_KEY belum diisi atau sedang offline
    return {
      'deskripsi':
          'Bergabung bersama tim $bidang untuk mengembangkan solusi nyata pada posisi $posisi selama $durasiBulan bulan dengan sistem kerja ${sistemKerja.toUpperCase()}.',
      'tanggung_jawab':
          '• Berkolaborasi dengan mentor dalam pengerjaan proyek $bidang\n• Menyusun dokumentasi teknis dan laporan progres harian\n• Mengikuti sesi evaluasi mingguan bersama tim',
      'persyaratan':
          '• Mahasiswa aktif jurusan relevan dengan bidang $bidang\n• Memahami dasar teknologi terkait posisi $posisi\n• Terbiasa menggunakan Git/GitHub, komunikasi baik, dan siap belajar',
      'source': 'Template Cerdas (GEMINI_API_KEY belum diisi)',
    };
  }

  /// 2. Ringkas Logbook Kegiatan Mahasiswa Menjadi Laporan Progres (Peserta)
  Future<Map<String, String>> summarizeLogbook({
    required String namaMahasiswa,
    required List<ActivityModel> activities,
  }) async {
    if (activities.isEmpty) {
      return {
        'summary': 'Belum ada catatan logbook untuk diringkas.',
        'source': 'Sistem',
      };
    }

    final totalHours = activities.fold<double>(0.0, (acc, a) => acc + a.durasiJam);
    final logLines = activities
        .take(15)
        .map((a) => '- [${a.tanggal.toIso8601String().split('T').first}] ${a.judulKegiatan} (${a.durasiJam} jam, status: ${a.statusKegiatan}): ${a.deskripsiKegiatan}')
        .join('\n');

    final prompt = '''
Anda adalah asisten akademik magang. Ringkas catatan logbook mahasiswa bernama "$namaMahasiswa" berikut menjadi laporan progres eksekutif yang rapi dalam bahasa Indonesia (maksimal 150 kata) dengan 3 bagian singkat:
1. Ringkasan Capaian Utama
2. Total Aktivitas & Jam Kerja ($totalHours jam dari ${activities.length} entri)
3. Rekomendasi Langkah Berikutnya

Catatan Logbook:
$logLines
''';

    final raw = await _callGemini(prompt);
    if (raw != null && raw.isNotEmpty) {
      return {
        'summary': raw,
        'source': 'Gemini 3.5 Flash-Lite API',
      };
    }

    final completed = activities.where((a) => a.statusKegiatan == 'selesai').length;
    final topTitles = activities.take(3).map((a) => '• ${a.judulKegiatan}').join('\n');
    return {
      'summary':
          'Ringkasan Progres $namaMahasiswa\n\n'
          '1. Capaian Utama:\n$topTitles\n\n'
          '2. Statistik Aktivitas:\nTercatat ${activities.length} entri kegiatan ($completed selesai) dengan total ${totalHours.toStringAsFixed(1)} jam kerja.\n\n'
          '3. Rekomendasi:\nPertahankan konsistensi pengisian logbook harian sesuai Timestamp Lock H-3 dan lengkapi lampiran hasil kerja untuk keperluan konversi SKS.',
      'source': 'Ringkasan Lokal (GEMINI_API_KEY belum diisi)',
    };
  }
}
