import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/time_helper.dart';

/// Badge jam real-time yang terus berjalan tiap detik mengikuti zona waktu perangkat/browser.
class LiveClockBadge extends StatefulWidget {
  final bool compact;

  const LiveClockBadge({super.key, this.compact = false});

  @override
  State<LiveClockBadge> createState() => _LiveClockBadgeState();
}

class _LiveClockBadgeState extends State<LiveClockBadge> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final timeText = TimeHelper.formatTime(_now, withSeconds: !widget.compact);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: widget.compact ? 8 : 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDarkElevated : AppTheme.bgSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.clock, size: 13, color: AppTheme.primary),
          const SizedBox(width: 6),
          Text(
            timeText,
            style: TextStyle(
              fontSize: widget.compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.text(context),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
