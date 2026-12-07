import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/vacancy_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/vacancy_provider.dart';
import '../../services/gemini_service.dart';
import '../../services/vacancy_service.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class VacancyFormScreen extends ConsumerStatefulWidget {
  final String? vacancyId;
  final VacancyModel? existingVacancy;

  const VacancyFormScreen({
    super.key,
    this.vacancyId,
    this.existingVacancy,
  });

  @override
  ConsumerState<VacancyFormScreen> createState() => _VacancyFormScreenState();
}

class _VacancyFormScreenState extends ConsumerState<VacancyFormScreen> {
  final _posisiCtrl = TextEditingController();
  final _bidangCtrl = TextEditingController(text: 'Teknologi Informasi');
  final _deskripsiCtrl = TextEditingController();
  final _tanggungJawabCtrl = TextEditingController();
  final _persyaratanCtrl = TextEditingController();
  final _lokasiCtrl = TextEditingController(text: 'Yogyakarta');
  final _durasiCtrl = TextEditingController(text: '6');
  final _kuotaCtrl = TextEditingController(text: '2');
  String _sistemKerja = 'hybrid';
  DateTime _batasPendaftaran = DateTime.now().add(const Duration(days: 30));
  bool _isLoading = false;
  bool _isGeneratingAi = false;
  bool _isLoadingVacancy = false;
  VacancyModel? _editingVacancy;

  bool get _isEditMode => widget.existingVacancy != null || widget.vacancyId != null;

  @override
  void initState() {
    super.initState();
    if (widget.existingVacancy != null) {
      _prefillForm(widget.existingVacancy!);
    } else if (widget.vacancyId != null) {
      _loadVacancyForEdit(widget.vacancyId!);
    }
  }

  void _prefillForm(VacancyModel v) {
    _editingVacancy = v;
    _posisiCtrl.text = v.posisi;
    _bidangCtrl.text = v.bidang;
    _deskripsiCtrl.text = v.deskripsi;
    _tanggungJawabCtrl.text = v.tanggungJawab ?? '';
    _persyaratanCtrl.text = v.persyaratan ?? '';
    _lokasiCtrl.text = v.lokasi;
    _durasiCtrl.text = v.durasiBulan.toString();
    _kuotaCtrl.text = v.kuota.toString();
    final kerja = v.sistemKerja.toLowerCase();
    _sistemKerja = (kerja == 'wfo' || kerja == 'wfh' || kerja == 'hybrid') ? kerja : 'hybrid';
    _batasPendaftaran = v.batasPendaftaran;
  }

  Future<void> _loadVacancyForEdit(String id) async {
    setState(() => _isLoadingVacancy = true);
    final vac = await VacancyService().getVacancyById(id);
    if (!mounted) return;
    setState(() {
      if (vac != null) _prefillForm(vac);
      _isLoadingVacancy = false;
    });
  }

  Future<void> _generateDraftWithGemini() async {
    final posisi = _posisiCtrl.text.trim();
    if (posisi.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi "Posisi Magang" terlebih dahulu agar Gemini AI bisa membuatkan drafnya.'),
          backgroundColor: AppTheme.warning,
        ),
      );
      return;
    }

    setState(() => _isGeneratingAi = true);
    final res = await GeminiService().generateVacancyDraft(
      posisi: posisi,
      bidang: _bidangCtrl.text.trim().isNotEmpty ? _bidangCtrl.text.trim() : 'Teknologi Informasi',
      sistemKerja: _sistemKerja,
      durasiBulan: int.tryParse(_durasiCtrl.text) ?? 3,
    );

    if (!mounted) return;
    setState(() {
      _deskripsiCtrl.text = res['deskripsi'] ?? '';
      _tanggungJawabCtrl.text = res['tanggung_jawab'] ?? '';
      _persyaratanCtrl.text = res['persyaratan'] ?? '';
      _isGeneratingAi = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Draf lowongan berhasil dibuat (${res['source']})!'),
        backgroundColor: AppTheme.success,
      ),
    );
  }

  void _saveVacancy() async {
    if (_posisiCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Posisi magang wajib diisi!'), backgroundColor: AppTheme.danger),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authState = ref.read(authProvider);
      final perusahaanId = authState.userProfile?.perusahaanDetails?.id ?? authState.userProfile?.id ?? 'per-1';
      final companyName = authState.userProfile?.perusahaanDetails?.namaPerusahaan ??
          authState.userProfile?.namaLengkap ??
          'PT Teknologi Nusantara Digital';
      final companyAddress = authState.userProfile?.perusahaanDetails?.alamat ??
          _lokasiCtrl.text.trim();

      if (_editingVacancy != null && _editingVacancy!.perusahaanId != perusahaanId) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Anda tidak memiliki izin untuk mengedit lowongan milik perusahaan lain.'),
              backgroundColor: AppTheme.danger,
            ),
          );
        }
        return;
      }

      if (_editingVacancy != null) {
        final updatedVac = VacancyModel(
          id: _editingVacancy!.id,
          perusahaanId: _editingVacancy!.perusahaanId,
          posisi: _posisiCtrl.text.trim(),
          bidang: _bidangCtrl.text.trim(),
          deskripsi: _deskripsiCtrl.text.trim(),
          tanggungJawab: _tanggungJawabCtrl.text.trim(),
          persyaratan: _persyaratanCtrl.text.trim(),
          lokasi: _lokasiCtrl.text.trim(),
          sistemKerja: _sistemKerja,
          durasiBulan: int.tryParse(_durasiCtrl.text) ?? 3,
          kuota: int.tryParse(_kuotaCtrl.text) ?? 1,
          batasPendaftaran: _batasPendaftaran,
          status: _editingVacancy!.status,
          namaPerusahaan: _editingVacancy!.namaPerusahaan ?? companyName,
          alamatPerusahaan: _editingVacancy!.alamatPerusahaan ?? companyAddress,
          createdAt: _editingVacancy!.createdAt,
        );

        await ref.read(vacancyServiceProvider).updateVacancy(_editingVacancy!.id, updatedVac);
        ref.invalidate(vacancyListProvider);
        ref.invalidate(vacancyDetailProvider(_editingVacancy!.id));

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perubahan lowongan berhasil disimpan!'),
            backgroundColor: AppTheme.success,
          ),
        );
        context.go('/perusahaan/lowongan');
        return;
      }

      final newVac = VacancyModel(
        id: 'vac-${DateTime.now().millisecondsSinceEpoch}',
        perusahaanId: perusahaanId,
        posisi: _posisiCtrl.text.trim(),
        bidang: _bidangCtrl.text.trim(),
        deskripsi: _deskripsiCtrl.text.trim(),
        tanggungJawab: _tanggungJawabCtrl.text.trim(),
        persyaratan: _persyaratanCtrl.text.trim(),
        lokasi: _lokasiCtrl.text.trim(),
        sistemKerja: _sistemKerja,
        durasiBulan: int.tryParse(_durasiCtrl.text) ?? 3,
        kuota: int.tryParse(_kuotaCtrl.text) ?? 1,
        batasPendaftaran: _batasPendaftaran,
        status: 'aktif',
        namaPerusahaan: companyName,
        alamatPerusahaan: companyAddress,
        createdAt: DateTime.now(),
      );

      await ref.read(vacancyServiceProvider).createVacancy(newVac);
      ref.invalidate(vacancyListProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lowongan baru berhasil dipublikasikan!'),
          backgroundColor: AppTheme.success,
        ),
      );
      context.go('/perusahaan/lowongan');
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

  Widget _responsivePair(bool isMobile, Widget first, Widget second) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          const SizedBox(height: 16),
          second,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 14),
        Expanded(child: second),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final authState = ref.watch(authProvider);
    final currentPerusahaanId = authState.userProfile?.perusahaanDetails?.id ?? authState.userProfile?.id ?? 'per-1';
    final isUnauthorizedEdit = _editingVacancy != null && _editingVacancy!.perusahaanId != currentPerusahaanId;

    return ResponsiveScaffold(
      title: _isEditMode ? 'Edit Lowongan Magang' : 'Buat Lowongan Magang Baru',
      currentRoute: '/perusahaan/lowongan',
      body: _isLoadingVacancy
          ? const Center(child: CircularProgressIndicator())
          : isUnauthorizedEdit
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.shieldAlert, size: 44, color: AppTheme.danger),
                        const SizedBox(height: 12),
                        Text(
                          'Akses Ditolak',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.text(context)),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Anda tidak dapat mengedit lowongan magang milik perusahaan lain.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13.5, color: AppTheme.mutedText(context)),
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          onPressed: () => context.go('/perusahaan/lowongan'),
                          icon: const Icon(LucideIcons.arrowLeft, size: 16),
                          label: const Text('Kembali ke Daftar Lowongan'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 28, vertical: isMobile ? 16 : 24),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => context.go('/perusahaan/lowongan'),
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.arrowLeft, size: 16, color: AppTheme.primary),
                        SizedBox(width: 8),
                        Text('Kembali ke Daftar Lowongan', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600, fontSize: 13.5)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Container(
                  padding: EdgeInsets.all(isMobile ? 18 : 28),
                  decoration: BoxDecoration(
                    color: AppTheme.surface(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.border(context)),
                    boxShadow: AppTheme.getCardShadow(context),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryLight.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(LucideIcons.briefcase, color: AppTheme.primary, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Informasi Posisi & Kriteria Magang',
                                  style: TextStyle(fontSize: isMobile ? 15.5 : 17, fontWeight: FontWeight.w700, color: AppTheme.text(context)),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Isi rincian lengkap untuk menarik calon peserta mahasiswa yang kompeten',
                                  style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText(context), height: 1.4),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Divider(color: AppTheme.borderSubtleColor(context), height: 1),
                      const SizedBox(height: 20),

                      CustomTextField(
                        label: 'Posisi Magang*',
                        hint: 'Contoh: Mobile App Developer Intern (Flutter)',
                        controller: _posisiCtrl,
                        prefixIcon: Icon(LucideIcons.briefcase, size: 18, color: AppTheme.mutedText(context)),
                      ),
                      const SizedBox(height: 16),

                      _responsivePair(
                        isMobile,
                        CustomTextField(
                          label: 'Bidang / Industri',
                          hint: 'Teknologi Informasi, Desain Produk, dll.',
                          controller: _bidangCtrl,
                          prefixIcon: Icon(LucideIcons.tag, size: 18, color: AppTheme.mutedText(context)),
                        ),
                        CustomTextField(
                          label: 'Kota / Lokasi Kantor',
                          hint: 'Yogyakarta, Jakarta, dll.',
                          controller: _lokasiCtrl,
                          prefixIcon: Icon(LucideIcons.mapPin, size: 18, color: AppTheme.mutedText(context)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Sistem Kerja & Durasi
                      _responsivePair(
                        isMobile,
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Sistem Kerja*', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.text(context))),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: _sistemKerja,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                filled: true,
                                fillColor: AppTheme.surfaceElevated(context),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: AppTheme.border(context)),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: AppTheme.border(context)),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'hybrid', child: Text('Hybrid (Campuran)', overflow: TextOverflow.ellipsis)),
                                DropdownMenuItem(value: 'wfo', child: Text('WFO (Kerja dari Kantor)', overflow: TextOverflow.ellipsis)),
                                DropdownMenuItem(value: 'wfh', child: Text('WFH (Kerja dari Rumah)', overflow: TextOverflow.ellipsis)),
                              ],
                              onChanged: (val) {
                                if (val != null) setState(() => _sistemKerja = val);
                              },
                            ),
                          ],
                        ),
                        CustomTextField(
                          label: 'Durasi Magang (Bulan)',
                          controller: _durasiCtrl,
                          keyboardType: TextInputType.number,
                          prefixIcon: Icon(LucideIcons.clock, size: 18, color: AppTheme.mutedText(context)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      _responsivePair(
                        isMobile,
                        CustomTextField(
                          label: 'Kuota Penerimaan (Orang)',
                          controller: _kuotaCtrl,
                          keyboardType: TextInputType.number,
                          prefixIcon: Icon(LucideIcons.users, size: 18, color: AppTheme.mutedText(context)),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Batas Akhir Pendaftaran*', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.text(context))),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: _batasPendaftaran,
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now().add(const Duration(days: 180)),
                                );
                                if (picked != null) setState(() => _batasPendaftaran = picked);
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppTheme.border(context)),
                                  borderRadius: BorderRadius.circular(10),
                                  color: AppTheme.surfaceElevated(context),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        DateFormat('dd MMMM yyyy', 'id_ID').format(_batasPendaftaran),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.text(context)),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(LucideIcons.calendar, size: 17, color: AppTheme.primary),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Tombol Gemini AI Auto-Draft
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB).withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF2563EB).withValues(alpha: 0.25)),
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(LucideIcons.sparkles, size: 16, color: Color(0xFF2563EB)),
                                SizedBox(width: 8),
                                Text(
                                  'Asisten Gemini AI',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF2563EB)),
                                ),
                              ],
                            ),
                            ElevatedButton.icon(
                              onPressed: _isGeneratingAi ? null : _generateDraftWithGemini,
                              icon: _isGeneratingAi
                                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Icon(LucideIcons.wandSparkles, size: 15),
                              label: Text(_isGeneratingAi ? 'Menyusun Draf...' : 'Buat Draf Otomatis'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2563EB),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      CustomTextField(
                        label: 'Deskripsi Singkat*',
                        hint: 'Jelaskan tujuan posisi magang ini dan tim tempat peserta akan bergabung...',
                        controller: _deskripsiCtrl,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),

                      CustomTextField(
                        label: 'Tanggung Jawab Pekerjaan',
                        hint: '• Mengembangkan fitur aplikasi...\n• Berpartisipasi dalam daily standup...',
                        controller: _tanggungJawabCtrl,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),

                      CustomTextField(
                        label: 'Persyaratan Kualifikasi*',
                        hint: '• Mahasiswa aktif jurusan Informatika / Ilmu Komputer\n• Memahami dasar Flutter & Git...',
                        controller: _persyaratanCtrl,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 26),

                      CustomButton(
                        text: _isEditMode ? 'Simpan Perubahan Lowongan' : 'Publikasikan Lowongan Sekarang',
                        isLoading: _isLoading,
                        icon: LucideIcons.check,
                        width: double.infinity,
                        onPressed: _saveVacancy,
                      ),
                    ],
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
