import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/pdf_export_helper.dart';
import '../../core/utils/time_helper.dart';
import '../../models/activity_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/activity_provider.dart';
import '../../services/gemini_service.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/custom_text_field.dart';

class LogbookScreen extends ConsumerStatefulWidget {
  const LogbookScreen({super.key});

  @override
  ConsumerState<LogbookScreen> createState() => _LogbookScreenState();
}

class _LogbookScreenState extends ConsumerState<LogbookScreen> {
  bool _isClockedIn = false;
  DateTime? _clockInTime;
  DateTime? _clockOutTime;
  String _workMode = 'WFO (Kantor)';
  bool _isSummarizingAi = false;

  Future<void> _openGeminiSummaryDialog(String namaMahasiswa, List<ActivityModel> activities) async {
    setState(() => _isSummarizingAi = true);
    final res = await GeminiService().summarizeLogbook(
      namaMahasiswa: namaMahasiswa,
      activities: activities,
    );
    if (!mounted) return;
    setState(() => _isSummarizingAi = false);

    final summaryText = res['summary'] ?? '';
    final source = res['source'] ?? 'Gemini AI';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(LucideIcons.sparkles, color: Color(0xFF2563EB), size: 20),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('Ringkasan Logbook AI', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Sumber: $source',
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF2563EB)),
                ),
              ),
              const SizedBox(height: 12),
              Text(summaryText, style: const TextStyle(fontSize: 13, height: 1.5)),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: summaryText));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Ringkasan logbook disalin ke clipboard!'), backgroundColor: AppTheme.success),
              );
            },
            icon: const Icon(LucideIcons.copy, size: 14),
            label: const Text('Salin'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
  void _openAddActivityDialog(String pesertaId) {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final durationCtrl = TextEditingController(text: '8.0');
    DateTime selectedDate = DateTime.now();
    String selectedStatus = 'selesai';

    showDialog(
      context: context,
      builder: (ctx) {
        final isMobileDialog = MediaQuery.of(ctx).size.width < 600;
        return StatefulBuilder(
          builder: (context, setDialogState) => Dialog(
            insetPadding: EdgeInsets.symmetric(horizontal: isMobileDialog ? 16 : 40, vertical: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              width: 520,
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryLight.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(LucideIcons.calendarPlus, color: AppTheme.primary, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Catat Kegiatan Magang',
                                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.text(context)),
                                    ),
                                    Text(
                                      'Dokumentasikan aktivitas harian magang Anda',
                                      style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText(context)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(LucideIcons.x, size: 18, color: AppTheme.mutedText(context)),
                        ),
                      ],
                    ),
                  const SizedBox(height: 20),
                  Divider(color: AppTheme.borderSubtleColor(context), height: 1),
                  const SizedBox(height: 20),

                  // Timestamp Lock Notice (Mencegah pengisian rapel di akhir periode)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
                    ),
                    child: const Row(
                      children: [
                        Icon(LucideIcons.lock, size: 14, color: AppTheme.primary),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Timestamp Lock Aktif: Pengisian logbook hanya diizinkan maksimal 3 hari terakhir (H-3 s.d. hari ini) untuk menjaga keaslian jurnal.',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.primary, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Date Picker Row
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tanggal Kegiatan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text(context))),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () async {
                                final now = DateTime.now();
                                final minAllowedDate = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 3));
                                final maxAllowedDate = DateTime(now.year, now.month, now.day);
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDate.isBefore(minAllowedDate)
                                      ? minAllowedDate
                                      : (selectedDate.isAfter(maxAllowedDate) ? maxAllowedDate : selectedDate),
                                  firstDate: minAllowedDate,
                                  lastDate: maxAllowedDate,
                                );
                                if (picked != null) {
                                  setDialogState(() => selectedDate = picked);
                                }
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppTheme.border(context)),
                                  borderRadius: BorderRadius.circular(10),
                                  color: AppTheme.surfaceElevated(context),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(LucideIcons.calendar, size: 16, color: AppTheme.primary),
                                    const SizedBox(width: 10),
                                    Text(
                                      DateFormat('dd MMMM yyyy', 'id_ID').format(selectedDate),
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text(context)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: CustomTextField(
                          label: 'Durasi (Jam Kerja)',
                          hint: '8.0',
                          controller: durationCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    label: 'Judul Aktivitas / Tugas',
                    hint: 'Contoh: Pengembangan UI Dashboard Mahasiswa',
                    controller: titleCtrl,
                  ),
                  const SizedBox(height: 16),

                  CustomTextField(
                    label: 'Deskripsi Rinci Pekerjaan',
                    hint: 'Jelaskan tugas yang diselesaikan, kendala yang dihadapi, serta hasil capaian...',
                    controller: descCtrl,
                    maxLines: 4,
                  ),
                  const SizedBox(height: 16),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Status Kegiatan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text(context))),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: selectedStatus,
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
                          DropdownMenuItem(value: 'selesai', child: Text('Selesai Dikerjakan', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'berjalan', child: Text('Sedang Berjalan (In Progress)', overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedStatus = val);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () async {
                          if (titleCtrl.text.trim().isEmpty) return;

                          final newActivity = ActivityModel(
                            id: 'act-${DateTime.now().millisecondsSinceEpoch}',
                            pesertaId: pesertaId,
                            tanggal: selectedDate,
                            judulKegiatan: titleCtrl.text.trim(),
                            deskripsiKegiatan: descCtrl.text.trim(),
                            durasiJam: double.tryParse(durationCtrl.text) ?? 8.0,
                            statusKegiatan: selectedStatus,
                          );

                          await ref.read(activityServiceProvider).createActivity(newActivity);
                          ref.invalidate(myActivitiesProvider(pesertaId));
                          ref.invalidate(logbookSummaryProvider(pesertaId));

                          if (mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Kegiatan berhasil ditambahkan ke logbook!'),
                                backgroundColor: AppTheme.success,
                              ),
                            );
                          }
                        },
                        icon: const Icon(LucideIcons.check, size: 16),
                        label: const Text('Simpan Logbook'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final pesertaId = authState.userProfile?.pesertaDetails?.id ?? 'pes-1';
    final activitiesAsync = ref.watch(myActivitiesProvider(pesertaId));
    final summaryAsync = ref.watch(logbookSummaryProvider(pesertaId));
    final isDark = AppTheme.isDark(context);
    final isMobile = MediaQuery.of(context).size.width < 700;

    return ResponsiveScaffold(
      title: 'Monitoring Kegiatan (Logbook)',
      currentRoute: '/peserta/kegiatan',
      actions: [
        IconButton(
          icon: const Icon(LucideIcons.refreshCw, size: 18),
          tooltip: 'Segarkan Logbook',
          onPressed: () {
            ref.invalidate(myActivitiesProvider(pesertaId));
            ref.invalidate(logbookSummaryProvider(pesertaId));
          },
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddActivityDialog(pesertaId),
        icon: const Icon(LucideIcons.plus, size: 18),
        label: const Text('Catat Kegiatan'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 28, vertical: isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar (responsive)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.start,
              spacing: 16,
              runSpacing: 14,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isMobile ? double.infinity : 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Logbook & Monitoring Magang',
                        style: TextStyle(
                          fontSize: isMobile ? 19 : 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: AppTheme.text(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Catat dan laporkan progres kerja harian sebagai bukti kegiatan serta bahan evaluasi mentor industri.',
                        style: TextStyle(fontSize: 13.5, color: AppTheme.mutedText(context), height: 1.4),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _isSummarizingAi
                          ? null
                          : () {
                              final activities = ref.read(myActivitiesProvider(pesertaId)).value ?? [];
                              final user = ref.read(authProvider).userProfile;
                              _openGeminiSummaryDialog(
                                user?.namaLengkap ?? 'Peserta Magang',
                                activities,
                              );
                            },
                      icon: _isSummarizingAi
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(LucideIcons.sparkles, size: 16, color: Color(0xFF2563EB)),
                      label: Text(_isSummarizingAi ? 'Meringkas...' : 'Ringkas AI (Gemini)'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final activities = ref.read(myActivitiesProvider(pesertaId)).value ?? [];
                        final user = ref.read(authProvider).userProfile;
                        await PdfExportHelper.exportLogbookPdf(
                          namaMahasiswa: user?.namaLengkap ?? 'Vida Rizki Prasetyo',
                          nim: user?.pesertaDetails?.nim ?? '25523013',
                          universitas: user?.pesertaDetails?.universitas ?? 'Universitas Islam Indonesia',
                          namaPerusahaan: 'PT Teknologi Nusantara Digital',
                          posisiMagang: 'Flutter & Mobile Developer Intern',
                          activities: activities,
                        );
                      },
                      icon: const Icon(LucideIcons.fileDown, size: 16),
                      label: const Text('Cetak Rekap PDF'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openAddActivityDialog(pesertaId),
                      icon: const Icon(LucideIcons.plus, size: 16),
                      label: const Text('Tambah Entri Baru'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Presensi Magang Harian Card (responsive)
            Container(
              padding: EdgeInsets.all(isMobile ? 16 : 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primary.withValues(alpha: 0.08),
                    AppTheme.surface(context),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 14,
                runSpacing: 14,
                children: [
                  Row(
                    mainAxisSize: isMobile ? MainAxisSize.max : MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _isClockedIn ? AppTheme.success.withValues(alpha: 0.15) : AppTheme.primaryLight.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isClockedIn ? LucideIcons.checkCircle2 : LucideIcons.timer,
                          color: _isClockedIn ? AppTheme.success : AppTheme.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: isMobile ? 1 : 0,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Presensi Harian Magang',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.text(context)),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: _isClockedIn ? AppTheme.success.withValues(alpha: 0.15) : AppTheme.warning.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _isClockedIn ? 'SUDAH HADIR' : 'BELUM CLOCK-IN',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: _isClockedIn ? AppTheme.success : AppTheme.warning,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isClockedIn
                                  ? 'Masuk pukul ${TimeHelper.formatTime(_clockInTime!)} • Mode: $_workMode'
                                  : (_clockOutTime != null
                                      ? 'Selesai kerja pukul ${TimeHelper.formatTime(_clockOutTime!)} • Mode: $_workMode'
                                      : 'Hari ini: ${TimeHelper.formatFullDate(DateTime.now())} • Silakan lakukan presensi masuk.'),
                              style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText(context)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DropdownButton<String>(
                        value: _workMode,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: 'WFO (Kantor)', child: Text('WFO (Kantor)')),
                          DropdownMenuItem(value: 'WFH (Remote)', child: Text('WFH (Remote)')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _workMode = val);
                        },
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            if (!_isClockedIn) {
                              _isClockedIn = true;
                              _clockInTime = DateTime.now();
                            } else {
                              _isClockedIn = false;
                              _clockOutTime = DateTime.now();
                            }
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(_isClockedIn
                                  ? 'Presensi Clock-in Masuk berhasil dicatat ($_workMode)!'
                                  : 'Presensi Clock-out Pulang berhasil dicatat! Terimakasih atas kinerjanya hari ini.'),
                              backgroundColor: _isClockedIn ? AppTheme.success : AppTheme.primary,
                            ),
                          );
                        },
                        icon: Icon(_isClockedIn ? LucideIcons.logOut : LucideIcons.logIn, size: 15),
                        label: Text(_isClockedIn ? 'Clock Out' : 'Clock In Masuk'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isClockedIn ? Colors.orange.shade800 : AppTheme.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Logbook Summary Metric Strip
            summaryAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (summary) {
                final totalJam = (summary['total_jam'] ?? 128.0) as num;
                final targetJam = 320.0;
                final progress = (totalJam / targetJam).clamp(0.0, 1.0);
                final totalKegiatan = summary['total_kegiatan'] ?? 16;
                final verified = summary['kegiatan_selesai'] ?? 14;

                return Container(
                  padding: EdgeInsets.all(isMobile ? 16 : 20),
                  decoration: BoxDecoration(
                    color: AppTheme.surface(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.border(context)),
                    boxShadow: AppTheme.getCardShadow(context),
                  ),
                  child: isMobile
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryLight.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(LucideIcons.clock, color: AppTheme.primary, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            '${totalJam.toStringAsFixed(0)} Jam',
                                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.text(context)),
                                          ),
                                          Text(
                                            '/ ${targetJam.toInt()} Jam Target',
                                            style: TextStyle(fontSize: 12, color: AppTheme.mutedText(context)),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: LinearProgressIndicator(
                                          value: progress,
                                          minHeight: 6,
                                          backgroundColor: AppTheme.surfaceElevated(context),
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Divider(color: AppTheme.borderSubtleColor(context), height: 1),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$totalKegiatan Entri',
                                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.text(context)),
                                      ),
                                      const SizedBox(height: 2),
                                      Text('Total Aktivitas', style: TextStyle(fontSize: 11.5, color: AppTheme.mutedText(context))),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Text(
                                            'Disetujui',
                                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.success),
                                          ),
                                          SizedBox(width: 4),
                                          Icon(LucideIcons.checkCheck, size: 15, color: AppTheme.success),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text('Feedback: $verified', style: TextStyle(fontSize: 11.5, color: AppTheme.mutedText(context))),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        )
                      : Row(
                    children: [
                      // Total hours with circular indicator
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryLight.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(LucideIcons.clock, color: AppTheme.primary, size: 24),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '${totalJam.toStringAsFixed(0)} Jam',
                                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.text(context)),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '/ ${targetJam.toInt()} Jam Target',
                                        style: TextStyle(fontSize: 12, color: AppTheme.mutedText(context)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      minHeight: 6,
                                      backgroundColor: AppTheme.surfaceElevated(context),
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(height: 40, width: 1, color: AppTheme.border(context), margin: const EdgeInsets.symmetric(horizontal: 20)),
                      // Total entries
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$totalKegiatan Entri',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.text(context)),
                            ),
                            const SizedBox(height: 2),
                            Text('Total Aktivitas Magang', style: TextStyle(fontSize: 12, color: AppTheme.mutedText(context))),
                          ],
                        ),
                      ),
                      Container(height: 40, width: 1, color: AppTheme.border(context), margin: const EdgeInsets.symmetric(horizontal: 20)),
                      // Verified entries
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Disetujui',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.success),
                                ),
                                const SizedBox(width: 4),
                                const Icon(LucideIcons.checkCheck, size: 16, color: AppTheme.success),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text('Feedback Diterima: $verified', style: TextStyle(fontSize: 12, color: AppTheme.mutedText(context))),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // Activity timeline list
            activitiesAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(60.0),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Center(child: Text('Gagal memuat logbook: $err')),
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
                            'Belum Ada Entri Logbook',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.text(context)),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Mulai mencatat kegiatan hari pertama magang Anda untuk dipantau oleh pembimbing.',
                            style: TextStyle(fontSize: 13, color: AppTheme.mutedText(context)),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: () => _openAddActivityDialog(pesertaId),
                            icon: const Icon(LucideIcons.plus, size: 16),
                            label: const Text('Catat Kegiatan Pertama'),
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

                    return Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surface(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.border(context)),
                        boxShadow: AppTheme.getCardShadow(context),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(isMobile ? 16 : 22),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Date badge column
                            Container(
                              width: isMobile ? 48 : 60,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceElevated(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.border(context)),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    DateFormat('dd').format(act.tanggal),
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.text(context)),
                                  ),
                                  Text(
                                    DateFormat('MMM').format(act.tanggal).toUpperCase(),
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 18),

                            // Main Details
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              act.judulKegiatan,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.text(context),
                                                letterSpacing: -0.2,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Icon(LucideIcons.clock, size: 12, color: AppTheme.mutedText(context)),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${act.durasiJam} Jam Kerja',
                                                  style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText(context), fontWeight: FontWeight.w500),
                                                ),
                                                const SizedBox(width: 8),
                                                Text('•', style: TextStyle(color: AppTheme.lightText(context))),
                                                const SizedBox(width: 8),
                                                Text(
                                                  DateFormat('EEEE, yyyy', 'id_ID').format(act.tanggal),
                                                  style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText(context)),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      StatusBadge(status: act.statusKegiatan),
                                    ],
                                  ),
                                  const SizedBox(height: 12),

                                  // Activity description
                                  Text(
                                    act.deskripsiKegiatan,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: AppTheme.textSecondary(context),
                                      height: 1.5,
                                    ),
                                  ),

                                  // Supervisor Feedback (if exists)
                                  if (act.catatanPembimbing != null && act.catatanPembimbing!.isNotEmpty) ...[
                                    const SizedBox(height: 14),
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
                                                'Feedback Pembimbing / Supervisor Lapangan:',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            act.catatanPembimbing!,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF166534),
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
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
