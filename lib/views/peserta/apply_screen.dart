import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/storage_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/application_provider.dart';
import '../../providers/vacancy_provider.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class ApplyScreen extends ConsumerStatefulWidget {
  final String vacancyId;

  const ApplyScreen({super.key, required this.vacancyId});

  @override
  ConsumerState<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends ConsumerState<ApplyScreen> {
  final _cvController = TextEditingController();
  final _suratController = TextEditingController();
  final _portfolioController = TextEditingController();
  bool _isLoading = false;
  String? _cvFileName;
  String? _suratFileName;
  bool _isUploadingCv = false;
  bool _isUploadingSurat = false;

  Future<void> _pickCv() async {
    setState(() => _isUploadingCv = true);
    try {
      final file = await StorageHelper.pickAndUploadDocument(
        bucketName: 'documents',
        allowedExtensions: ['pdf', 'doc', 'docx'],
      );

      if (file != null && mounted) {
        setState(() {
          _cvController.text = file.url;
          _cvFileName = '${file.fileName} (${StorageHelper.formatBytes(file.fileSize)})';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('File "${file.fileName}" siap dilampirkan!'),
            backgroundColor: AppTheme.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memilih/mengunggah CV: $e'),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingCv = false);
    }
  }

  Future<void> _pickSurat() async {
    setState(() => _isUploadingSurat = true);
    try {
      final file = await StorageHelper.pickAndUploadDocument(
        bucketName: 'documents',
        allowedExtensions: ['pdf', 'doc', 'docx'],
      );

      if (file != null && mounted) {
        setState(() {
          _suratController.text = file.url;
          _suratFileName = '${file.fileName} (${StorageHelper.formatBytes(file.fileSize)})';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Surat pengantar "${file.fileName}" siap dilampirkan!'),
            backgroundColor: AppTheme.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memilih/mengunggah surat: $e'),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingSurat = false);
    }
  }

  void _handleSubmit() async {
    final cv = _cvController.text.trim();
    final surat = _suratController.text.trim();
    final portfolio = _portfolioController.text.trim();

    if (cv.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wajib melampirkan/mengisi Dokumen CV terlebih dahulu.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }
    if (surat.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wajib melampirkan/mengisi Surat Pengantar Kampus terlebih dahulu.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }
    if (portfolio.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wajib mengisi Link Portofolio terlebih dahulu.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authState = ref.read(authProvider);
      final pesertaId = authState.userProfile?.pesertaDetails?.id ?? 'pes-1';
      final vacancy = ref.read(vacancyDetailProvider(widget.vacancyId)).value;

      await ref.read(applicationServiceProvider).submitApplication(
        lowonganId: widget.vacancyId,
        pesertaId: pesertaId,
        cvUrl: _cvController.text.trim(),
        suratPengantarUrl: _suratController.text.trim(),
        portofolioUrl: _portfolioController.text.trim(),
        vacancy: vacancy,
        namaPeserta: authState.userProfile?.namaLengkap,
        emailPeserta: authState.userProfile?.email,
      );

      // Invalidate provider agar halaman Lamaran Saya & Data Pendaftar langsung menampilkan data terbaru
      ref.invalidate(myApplicationsProvider(pesertaId));
      ref.invalidate(applicantsByVacancyProvider(widget.vacancyId));
      ref.invalidate(allApplicantsProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pendaftaran berhasil dikirim! Status awal: MENUNGGU.'),
          backgroundColor: AppTheme.success,
        ),
      );

      context.go('/peserta/pendaftaran');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kendala: $e'),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vacancyAsync = ref.watch(vacancyDetailProvider(widget.vacancyId));
    final authState = ref.watch(authProvider);
    final user = authState.userProfile;
    final peserta = user?.pesertaDetails;

    return ResponsiveScaffold(
      title: 'Formulir Pendaftaran Magang',
      currentRoute: '/peserta/lowongan',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Lowongan Ringkasan
                vacancyAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const SizedBox(),
                  data: (v) {
                    if (v == null) return const SizedBox();
                    return Card(
                      color: AppTheme.primaryLight.withValues(alpha: AppTheme.isDark(context) ? 0.15 : 0.08),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Icon(LucideIcons.briefcase, color: AppTheme.primary, size: 28),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    v.posisi,
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.text(context)),
                                  ),
                                  Text(
                                    '${v.namaPerusahaan ?? 'Perusahaan'} • ${v.lokasi} (${v.sistemKerja.toUpperCase()})',
                                    style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),

                // Data Peserta (Auto-filled from Profile)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '1. Data Diri Pelamar',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                        ),
                        const SizedBox(height: 16),
                        _readOnlyField(context, 'Nama Lengkap', user?.namaLengkap ?? '-'),
                        _readOnlyField(context, 'NIM', peserta?.nim ?? '25523013'),
                        _readOnlyField(context, 'Universitas', peserta?.universitas ?? 'Universitas Islam Indonesia'),
                        _readOnlyField(context, 'Program Studi', peserta?.programStudi ?? 'Teknik Informatika'),
                        _readOnlyField(context, 'Email', user?.email ?? '-'),
                        _readOnlyField(context, 'Nomor Telepon', user?.nomorTelepon ?? '081234567890'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Upload & Dokumen Pendaftaran (PRD 5.E)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '2. Dokumen & Tautan Pendukung',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                        ),
                        const SizedBox(height: 16),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: CustomTextField(
                                label: 'Dokumen CV (Curriculum Vitae)*',
                                hint: 'Pilih file PDF atau masukkan tautan URL',
                                controller: _cvController,
                                prefixIcon: const Icon(LucideIcons.fileText, size: 18, color: AppTheme.primary),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed: _isUploadingCv ? null : _pickCv,
                                icon: _isUploadingCv
                                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                                    : const Icon(LucideIcons.uploadCloud, size: 16),
                                label: Text(_isUploadingCv ? 'Mengunggah...' : 'Pilih PDF'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_cvFileName != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppTheme.success.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(LucideIcons.checkCircle2, size: 14, color: AppTheme.success),
                                const SizedBox(width: 6),
                                Text(
                                  'Terpilih: $_cvFileName',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.success),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: CustomTextField(
                                label: 'Surat Pengantar Kampus*',
                                hint: 'Pilih file surat pengantar atau masukkan tautan',
                                controller: _suratController,
                                prefixIcon: const Icon(LucideIcons.mail, size: 18, color: AppTheme.textMuted),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed: _isUploadingSurat ? null : _pickSurat,
                                icon: _isUploadingSurat
                                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                                    : const Icon(LucideIcons.uploadCloud, size: 16),
                                label: Text(_isUploadingSurat ? 'Mengunggah...' : 'Pilih PDF'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_suratFileName != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppTheme.info.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(LucideIcons.checkCircle2, size: 14, color: AppTheme.info),
                                const SizedBox(width: 6),
                                Text(
                                  'Terpilih: $_suratFileName',
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.info),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),

                        CustomTextField(
                          label: 'Link Portofolio (GitHub / Figma / Website)*',
                          hint: 'https://github.com/... atau https://behance.net/...',
                          controller: _portfolioController,
                          prefixIcon: const Icon(LucideIcons.globe, size: 18, color: AppTheme.textMuted),
                        ),
                        const SizedBox(height: 24),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.isDark(context) ? const Color(0xFF451A03).withValues(alpha: 0.5) : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            children: [
                              const Icon(LucideIcons.info, color: Color(0xFFF59E0B), size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Setelah formulir dikirim, status pendaftaran awal Anda akan berstatus "Menunggu" hingga ditinjau oleh pihak perusahaan.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.isDark(context) ? const Color(0xFFFDE68A) : const Color(0xFF92400E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        CustomButton(
                          text: 'Kirim Pendaftaran Magang',
                          isLoading: _isLoading,
                          icon: LucideIcons.send,
                          width: double.infinity,
                          onPressed: _handleSubmit,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _readOnlyField(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textMuted)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text(context))),
          ),
        ],
      ),
    );
  }
}
