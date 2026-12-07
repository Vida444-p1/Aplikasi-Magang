import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/pdf_export_helper.dart';
import '../../models/activity_model.dart';
import '../../providers/activity_provider.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/status_badge.dart';

class InternMonitoringScreen extends ConsumerStatefulWidget {
  const InternMonitoringScreen({super.key});

  @override
  ConsumerState<InternMonitoringScreen> createState() => _InternMonitoringScreenState();
}

class _InternMonitoringScreenState extends ConsumerState<InternMonitoringScreen> {
  final Set<String> _selectedIds = {};
  bool _isBatchApproving = false;

  Future<void> _handleBatchApprove() async {
    if (_selectedIds.isEmpty) return;
    setState(() => _isBatchApproving = true);
    final count = await ref.read(activityServiceProvider).batchApproveActivities(_selectedIds.toList());
    if (!mounted) return;
    setState(() {
      _selectedIds.clear();
      _isBatchApproving = false;
    });
    ref.invalidate(allActivitiesProvider);
    ref.invalidate(logbookSummaryProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$count entri logbook berhasil disetujui sekaligus (Batch Approval)!'),
        backgroundColor: AppTheme.success,
      ),
    );
  }

  Widget _buildEvaluationSlider({
    required BuildContext context,
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.text(context)),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${value.toInt()} / 100',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primary),
            ),
          ],
        ),
        Slider(
          value: value,
          min: 50,
          max: 100,
          divisions: 50,
          onChanged: onChanged,
        ),
      ],
    );
  }

  void _openEvaluationDialog() {
    double disiplin = 90;
    double teknis = 92;
    double softSkill = 88;
    final catatanCtrl = TextEditingController(
      text: 'Mahasiswa menunjukkan etos kerja yang sangat baik, cepat beradaptasi dengan stack Flutter & Supabase, dan proaktif dalam tim.',
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isMobileDialog = MediaQuery.of(ctx).size.width < 600;
          final nilaiAkhir = (disiplin * 0.3 + teknis * 0.4 + softSkill * 0.3).round();
          final predikat = nilaiAkhir >= 85
              ? 'Sangat Memuaskan (A)'
              : (nilaiAkhir >= 75 ? 'Memuaskan (B+)' : 'Cukup (B)');

          return Dialog(
            insetPadding: EdgeInsets.symmetric(horizontal: isMobileDialog ? 16 : 40, vertical: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              width: 560,
              padding: EdgeInsets.all(isMobileDialog ? 18 : 28),
              decoration: BoxDecoration(
                color: AppTheme.surface(context),
                borderRadius: BorderRadius.circular(20),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(LucideIcons.award, color: Colors.amber, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Evaluasi & Sertifikat Magang',
                                      style: TextStyle(fontSize: isMobileDialog ? 15.5 : 17, fontWeight: FontWeight.w700, color: AppTheme.text(context)),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Peserta: Vida Rizki Prasetyo (NIM: 25523013)',
                                      style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText(context)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(LucideIcons.x, size: 18, color: AppTheme.mutedText(context)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Rangkuman Nilai Akhir Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primary.withValues(alpha: 0.1),
                            AppTheme.primaryLight.withValues(alpha: 0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Nilai Evaluasi Akhir:', style: TextStyle(fontSize: 12, color: AppTheme.mutedText(context))),
                              const SizedBox(height: 4),
                              Text('$nilaiAkhir / 100', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.success.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Predikat: $predikat',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.success, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    _buildEvaluationSlider(
                      context: context,
                      label: '1. Kedisiplinan & Presensi (30%)',
                      value: disiplin,
                      onChanged: (val) => setDialogState(() => disiplin = val),
                    ),
                    const SizedBox(height: 8),

                    _buildEvaluationSlider(
                      context: context,
                      label: '2. Keterampilan Teknis (Hard Skill) (40%)',
                      value: teknis,
                      onChanged: (val) => setDialogState(() => teknis = val),
                    ),
                    const SizedBox(height: 8),

                    _buildEvaluationSlider(
                      context: context,
                      label: '3. Komunikasi & Kerjasama (Soft Skill) (30%)',
                      value: softSkill,
                      onChanged: (val) => setDialogState(() => softSkill = val),
                    ),
                    const SizedBox(height: 14),

                    Text('Catatan Evaluasi / Rekomendasi Mentor:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.text(context))),
                    const SizedBox(height: 6),
                    TextField(
                      controller: catatanCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Tuliskan catatan apresiasi, saran pengembangan...',
                      ),
                    ),
                    const SizedBox(height: 22),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Tutup'),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(this.context);
                              Navigator.pop(ctx);
                              await PdfExportHelper.exportCertificatePdf(
                                namaMahasiswa: 'Vida Rizki Prasetyo',
                                namaPerusahaan: 'PT Teknologi Nusantara Digital',
                                posisiMagang: 'Flutter & Mobile Developer Intern',
                                durasiBulan: '6',
                                nilaiAkhir: nilaiAkhir.toString(),
                                predikat: predikat,
                                tanggalSelesai: DateFormat('dd MMMM yyyy').format(DateTime.now()),
                              );
                              if (mounted) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text('Sertifikat Magang Digital berhasil diterbitkan!'),
                                    backgroundColor: AppTheme.success,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(LucideIcons.award, size: 16),
                            label: Text(
                              isMobileDialog ? 'Simpan & Cetak PDF' : 'Simpan & Cetak Sertifikat (PDF)',
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                              padding: EdgeInsets.symmetric(horizontal: isMobileDialog ? 14 : 18, vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openFeedbackDialog(ActivityModel act) {
    final feedbackCtrl = TextEditingController(text: act.catatanPembimbing ?? '');

    showDialog(
      context: context,
      builder: (ctx) {
        final isMobileDialog = MediaQuery.of(ctx).size.width < 600;
        return Dialog(
          insetPadding: EdgeInsets.symmetric(horizontal: isMobileDialog ? 16 : 40, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            width: 500,
            padding: EdgeInsets.all(isMobileDialog ? 18 : 28),
            decoration: BoxDecoration(
              color: AppTheme.surface(context),
              borderRadius: BorderRadius.circular(20),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                        child: const Icon(LucideIcons.messageSquare, color: AppTheme.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Berikan Catatan & Evaluasi',
                              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: AppTheme.text(context)),
                            ),
                            Text(
                              'Catatan akan langsung terlihat oleh mahasiswa di logbook mereka',
                              style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText(context)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              const SizedBox(height: 18),
              Divider(color: AppTheme.borderSubtleColor(context), height: 1),
              const SizedBox(height: 16),

              Text(
                'Kegiatan: ${act.judulKegiatan}',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: AppTheme.text(context)),
              ),
              const SizedBox(height: 4),
              Text(
                'Peserta: ${act.namaPeserta ?? 'Vida Rizki Prasetyo'} • ${DateFormat('dd MMMM yyyy').format(act.tanggal)}',
                style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText(context)),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: feedbackCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Tuliskan catatan evaluasi, pujian, atau saran pengembangan kerja...',
                  contentPadding: const EdgeInsets.all(14),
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
              ),
              const SizedBox(height: 22),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final newNote = feedbackCtrl.text.trim();
                      if (newNote.isNotEmpty) {
                        final messenger = ScaffoldMessenger.of(context);
                        await ref.read(activityServiceProvider).addPembimbingFeedback(act.id, newNote);
                        ref.invalidate(allActivitiesProvider);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        if (mounted) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Catatan pembimbing berhasil disimpan!'),
                              backgroundColor: AppTheme.success,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(LucideIcons.check, size: 16),
                    label: const Text('Simpan Feedback'),
                  ),
                ],
              ),
            ],
          ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final activitiesAsync = ref.watch(allActivitiesProvider);
    final isDark = AppTheme.isDark(context);
    final isMobile = MediaQuery.of(context).size.width < 700;

    return ResponsiveScaffold(
      title: 'Monitoring Logbook Peserta',
      currentRoute: '/perusahaan/monitoring',
      actions: [
        IconButton(
          icon: const Icon(LucideIcons.refreshCw, size: 18),
          tooltip: 'Segarkan Logbook',
          onPressed: () => ref.invalidate(allActivitiesProvider),
        ),
      ],
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 28, vertical: isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Section Header (responsive)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.start,
              spacing: 16,
              runSpacing: 14,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isMobile ? double.infinity : 500),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Aktivitas Harian Peserta Magang',
                        style: TextStyle(
                          fontSize: isMobile ? 19 : 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: AppTheme.text(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pantau riwayat kerja mahasiswa secara berkala, validasi jam kerja dengan Batch Approval, dan berikan bimbingan langsung.',
                        style: TextStyle(fontSize: 13.5, color: AppTheme.mutedText(context), height: 1.4),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (_selectedIds.isNotEmpty)
                      ElevatedButton.icon(
                        onPressed: _isBatchApproving ? null : _handleBatchApprove,
                        icon: _isBatchApproving
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Icon(LucideIcons.checkCheck, size: 15),
                        label: Text('Setujui Terpilih (${_selectedIds.length})'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.success,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                      ),
                    ElevatedButton.icon(
                      onPressed: _openEvaluationDialog,
                      icon: const Icon(LucideIcons.award, size: 15),
                      label: const Text('Evaluasi & Sertifikat Magang'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.success.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.success.withValues(alpha: 0.25)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.activity, size: 15, color: AppTheme.success),
                          SizedBox(width: 8),
                          Text(
                            'Status: Monitoring Aktif',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.success),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Batch Approval Toolbar
            activitiesAsync.maybeWhen(
              data: (list) {
                final pendingIds = list.where((a) => a.statusKegiatan != 'selesai').map((a) => a.id).toList();
                if (list.isEmpty) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.surface(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border(context)),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.listChecks, size: 16, color: AppTheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Batch Approval Mentor (${pendingIds.length} belum disetujui)',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.text(context)),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (pendingIds.isNotEmpty)
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  if (_selectedIds.length == pendingIds.length) {
                                    _selectedIds.clear();
                                  } else {
                                    _selectedIds.addAll(pendingIds);
                                  }
                                });
                              },
                              child: Text(
                                _selectedIds.length == pendingIds.length ? 'Batal Pilih' : 'Pilih Semua Menunggu',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),

            activitiesAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(60.0),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (activities) {
                if (activities.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
                    decoration: BoxDecoration(
                      color: AppTheme.surface(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.border(context)),
                      boxShadow: AppTheme.getCardShadow(context),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceElevated(context),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(LucideIcons.calendarX, size: 36, color: AppTheme.mutedText(context)),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Belum Ada Aktivitas Logbook Masuk',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.text(context)),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Entri kegiatan yang diinput mahasiswa magang akan otomatis terpampang di sini.',
                            style: TextStyle(fontSize: 13, color: AppTheme.mutedText(context)),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activities.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final act = activities[index];
                    final isSelected = _selectedIds.contains(act.id);

                    return Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surface(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? AppTheme.success : AppTheme.border(context),
                          width: isSelected ? 1.6 : 1,
                        ),
                        boxShadow: AppTheme.getCardShadow(context),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(isMobile ? 16 : 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Checkbox(
                                  value: isSelected,
                                  activeColor: AppTheme.success,
                                  onChanged: (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedIds.add(act.id);
                                      } else {
                                        _selectedIds.remove(act.id);
                                      }
                                    });
                                  },
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        act.judulKegiatan,
                                        style: TextStyle(
                                          fontSize: isMobile ? 15 : 16.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.text(context),
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            'Peserta: ${act.namaPeserta ?? 'Vida Rizki Prasetyo'}',
                                            style: const TextStyle(fontSize: 13, color: AppTheme.primary, fontWeight: FontWeight.w600),
                                          ),
                                          Text(
                                            '(NIM: ${act.nimPeserta ?? '25523013'})',
                                            style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText(context)),
                                          ),
                                          Text(
                                            '${DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(act.tanggal)} • ${act.durasiJam} Jam',
                                            style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText(context)),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusBadge(status: act.statusKegiatan),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              act.deskripsiKegiatan,
                              style: TextStyle(fontSize: 13.5, color: AppTheme.textSecondary(context), height: 1.5),
                            ),
                            const SizedBox(height: 14),

                            if (act.catatanPembimbing != null && act.catatanPembimbing!.isNotEmpty) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF064E3B).withValues(alpha: 0.25) : const Color(0xFFF0FDF4),
                                  borderRadius: BorderRadius.circular(10),
                                  border: const Border(
                                    left: BorderSide(color: AppTheme.success, width: 3.5),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(LucideIcons.checkCheck, size: 14, color: AppTheme.success),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Catatan Pembimbing Anda:',
                                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      act.catatanPembimbing!,
                                      style: TextStyle(fontSize: 12.5, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF166534), height: 1.4),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],

                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: () => _openFeedbackDialog(act),
                                icon: const Icon(LucideIcons.messageSquare, size: 14),
                                label: Text(
                                  act.catatanPembimbing != null && act.catatanPembimbing!.isNotEmpty
                                      ? 'Ubah Catatan / Feedback'
                                      : 'Beri Catatan / Feedback',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
