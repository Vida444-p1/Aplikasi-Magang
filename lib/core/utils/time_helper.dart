import 'package:intl/intl.dart';

/// Helper waktu real-time yang otomatis menyesuaikan zona waktu perangkat/browser pengguna.
class TimeHelper {
  /// Mengembalikan label zona waktu sesuai offset lokal pengguna:
  /// UTC+7 -> WIB, UTC+8 -> WITA, UTC+9 -> WIT, lainnya -> UTC+X / UTC-X
  static String timezoneLabel([DateTime? dateTime]) {
    final local = (dateTime ?? DateTime.now()).toLocal();
    final offset = local.timeZoneOffset;
    final totalMinutes = offset.inMinutes;

    if (totalMinutes == 7 * 60) return 'WIB';
    if (totalMinutes == 8 * 60) return 'WITA';
    if (totalMinutes == 9 * 60) return 'WIT';

    final sign = totalMinutes >= 0 ? '+' : '-';
    final absMinutes = totalMinutes.abs();
    final hours = absMinutes ~/ 60;
    final mins = absMinutes % 60;
    if (mins == 0) {
      return 'UTC$sign$hours';
    }
    return 'UTC$sign$hours:${mins.toString().padLeft(2, '0')}';
  }

  /// Format lengkap lokal: "08 Desember 2026, 22:15 WIB"
  static String formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final formatted = DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(local);
    return '$formatted ${timezoneLabel(local)}';
  }

  /// Format ringkas lokal: "08 Des, 22:15 WIB"
  static String formatShortDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final formatted = DateFormat('dd MMM, HH:mm', 'id_ID').format(local);
    return '$formatted ${timezoneLabel(local)}';
  }

  /// Format jam lokal: "22:15 WIB" atau "22:15:08 WIB"
  static String formatTime(DateTime dateTime, {bool withSeconds = false}) {
    final local = dateTime.toLocal();
    final pattern = withSeconds ? 'HH:mm:ss' : 'HH:mm';
    return '${DateFormat(pattern, 'id_ID').format(local)} ${timezoneLabel(local)}';
  }

  /// Format tanggal hari ini lokal: "Selasa, 08 Desember 2026"
  static String formatFullDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    return DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(local);
  }
}
