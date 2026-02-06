import 'dart:ui';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/schedule.dart';

class ScheduleDetailPage extends StatelessWidget {
  final AppUser? user; // ✅ optional
  final Schedule schedule;

  const ScheduleDetailPage({
    super.key,
    this.user,
    required this.schedule,
  });

  bool get _isScheduleActiveNow {
    final now = DateTime.now();
    if (schedule.dayIndex != now.weekday) return false;
    final nowMin = now.hour * 60 + now.minute;
    return nowMin >= schedule.startMinute && nowMin < schedule.endMinute;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final room = (schedule.room ?? '').trim();
    final location = (schedule.location ?? '').trim();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Detail Jadwal',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: _Glass(
            isDark: isDark,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    schedule.courseName,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${schedule.className} • ${schedule.lecturerName}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface.withOpacity(0.72),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Chip(
                          cs: cs,
                          isDark: isDark,
                          icon: Icons.calendar_today,
                          text: schedule.day),
                      _Chip(
                          cs: cs,
                          isDark: isDark,
                          icon: Icons.schedule,
                          text: '${schedule.startTime} - ${schedule.endTime}'),
                      if (room.isNotEmpty)
                        _Chip(
                            cs: cs,
                            isDark: isDark,
                            icon: Icons.meeting_room,
                            text: room),
                      if (location.isNotEmpty)
                        _Chip(
                            cs: cs,
                            isDark: isDark,
                            icon: Icons.location_on,
                            text: location),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (_isScheduleActiveNow ? cs.secondary : cs.primary)
                          .withOpacity(isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color:
                            (_isScheduleActiveNow ? cs.secondary : cs.primary)
                                .withOpacity(isDark ? 0.30 : 0.20),
                      ),
                    ),
                    child: Text(
                      _isScheduleActiveNow
                          ? 'Status: AKTIF'
                          : 'Status: TERJADWAL',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: _isScheduleActiveNow ? cs.secondary : cs.primary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ===== UI helper ===== */
class _Chip extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final String text;
  final IconData icon;

  const _Chip({
    required this.cs,
    required this.isDark,
    required this.text,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(isDark ? 0.18 : 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.10)
              : Colors.white.withOpacity(0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.onSurface),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  final Widget child;
  final bool isDark;
  const _Glass({required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withOpacity(0.06)
                : Colors.white.withOpacity(0.55),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.10)
                  : Colors.white.withOpacity(0.65),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
