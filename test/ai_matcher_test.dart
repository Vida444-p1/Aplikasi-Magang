import 'package:flutter_test/flutter_test.dart';
import 'package:aplikasi_magang/models/application_model.dart';
import 'package:aplikasi_magang/models/profile_model.dart';
import 'package:aplikasi_magang/models/vacancy_model.dart';
import 'package:aplikasi_magang/services/ai_matcher_service.dart';
import 'package:aplikasi_magang/services/ml_service.dart';

void main() {
  group('AIMatcherService Tests', () {
    final matcher = AIMatcherService();
    final vacancy = VacancyModel(
      id: 'vac-test',
      perusahaanId: 'per-1',
      posisi: 'Flutter Developer Intern',
      bidang: 'Teknologi Informasi',
      deskripsi: 'Mengembangkan aplikasi mobile Flutter.',
      persyaratan: '• Menguasai Flutter & Dart\n• Terbiasa dengan Git dan REST API',
      lokasi: 'Yogyakarta',
      sistemKerja: 'hybrid',
      durasiBulan: 6,
      kuota: 2,
      batasPendaftaran: DateTime(2027, 1, 1),
      status: 'aktif',
    );

    test('Anti-keyword stuffing memberi skor lebih tinggi bagi pelamar dengan portofolio', () async {
      final withPortfolio = ApplicationModel(
        id: 'app-with-port',
        lowonganId: vacancy.id,
        pesertaId: 'pes-1',
        tanggalDaftar: DateTime.now(),
        cvUrl: 'https://example.com/cv.pdf',
        portofolioUrl: 'https://github.com/kandidat',
        suratPengantarUrl: 'https://example.com/surat.pdf',
        status: 'menunggu',
        namaPeserta: 'Kandidat Berportofolio',
        peserta: PesertaProfile(
          id: 'pes-1',
          userId: 'u-1',
          programStudi: 'Teknik Informatika',
          ipk: 3.75,
          keahlian: ['Flutter', 'Dart', 'Git', 'REST API'],
        ),
      );

      final withoutPortfolio = ApplicationModel(
        id: 'app-no-port',
        lowonganId: vacancy.id,
        pesertaId: 'pes-2',
        tanggalDaftar: DateTime.now(),
        cvUrl: 'https://example.com/cv.pdf',
        portofolioUrl: null,
        status: 'menunggu',
        namaPeserta: 'Kandidat Tanpa Portofolio',
        peserta: PesertaProfile(
          id: 'pes-2',
          userId: 'u-2',
          programStudi: 'Teknik Informatika',
          ipk: 3.75,
          keahlian: ['Flutter', 'Dart', 'Git', 'REST API'],
        ),
      );

      final ranked = await matcher.evaluateAllApplicants(
        applicants: [withoutPortfolio, withPortfolio],
        vacancy: vacancy,
      );

      expect(ranked.length, 2);
      expect(ranked.first.applicantId, 'app-with-port');
      expect(ranked.first.hasVerifiedPortfolio, isTrue);
      expect(ranked.last.hasVerifiedPortfolio, isFalse);
      expect(ranked.first.compositeScore, greaterThan(ranked.last.compositeScore));
      expect(ranked.first.ipk, 3.75);
      expect(ranked.first.explanations, isNotEmpty);
    });
  });

  group('MLService Fallback & Revision Tests', () {
    final ml = MLService();

    test('Naive Bayes mendeteksi negasi/bigram sebagai Kendala', () async {
      final res = await ml.analyzeSentimentNaiveBayes(
        'Hari ini integrasi API tidak berhasil dan modul belum selesai.',
      );
      expect(res['sentiment'], 'Kendala');
    });

    test('Naive Bayes mendeteksi progres positif', () async {
      final res = await ml.analyzeSentimentNaiveBayes(
        'Fitur login berhasil diselesaikan dengan lancar hari ini.',
      );
      expect(res['sentiment'], 'Positif');
    });

    test('Linear Regression memperhitungkan UMR daerah & skala perusahaan', () async {
      final jogjaUmkm = await ml.predictLinearRegression(
        durasiBulan: 4,
        jamPerMinggu: 40,
        jumlahSkills: 4,
        industri: 'Teknologi',
        tipeKerja: 'Hybrid',
        lokasiUmr: 'DI Yogyakarta',
        skalaPerusahaan: 'Startup / UMKM',
      );
      final jakartaCorp = await ml.predictLinearRegression(
        durasiBulan: 4,
        jamPerMinggu: 40,
        jumlahSkills: 4,
        industri: 'Teknologi',
        tipeKerja: 'Hybrid',
        lokasiUmr: 'DKI Jakarta',
        skalaPerusahaan: 'Korporasi / Multinasional',
      );

      expect(
        (jakartaCorp['predicted_stipend'] as num),
        greaterThan(jogjaUmkm['predicted_stipend'] as num),
      );
    });
  });
}
