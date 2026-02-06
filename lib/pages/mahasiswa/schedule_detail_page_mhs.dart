// lib/pages/mahasiswa/schedule_detail_page_mhs.dart
import 'dart:ui';
import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/schedule.dart';
import '../../models/session.dart';
import '../../services/notification_service.dart';
import '../../services/session_service.dart';
import 'izin_request_page.dart';

class ScheduleDetailPageMhs extends StatefulWidget {
  final AppUser user;
  final Schedule schedule;

  const ScheduleDetailPageMhs({
    super.key,
    required this.user,
    required this.schedule,
  });

  @override
  State<ScheduleDetailPageMhs> createState() => _ScheduleDetailPageMhsState();
}

enum ColorType { good, warning, muted }

class _ScheduleDetailPageMhsState extends State<ScheduleDetailPageMhs> {
  static const int _allowBeforeMinutes = 10;
  final SessionService _sessionService = SessionService();

  int _notifIdFromSchedule(Schedule s) {
    final h = s.id.hashCode;
    return h.abs() % 2147483647;
  }

  ({int hour, int minute}) _reminderTimeFromStart(int startMinute) {
    var m = startMinute - _allowBeforeMinutes;
    if (m < 0) m = 0;
    return (hour: m ~/ 60, minute: m % 60);
  }

  String _safe(String? v, {String fallback = '-'}) {
    final s = (v ?? '').trim();
    return s.isEmpty ? fallback : s;
  }

  bool _sameDayLocal(DateTime a, DateTime b) {
    final aa = a.toLocal();
    final bb = b.toLocal();
    return aa.year == bb.year && aa.month == bb.month && aa.day == bb.day;
  }

  int _weekdayForNotif(int scheduleDayIndex) {
    if (scheduleDayIndex >= 1 && scheduleDayIndex <= 7) return scheduleDayIndex;
    if (scheduleDayIndex >= 0 && scheduleDayIndex <= 6)
      return scheduleDayIndex + 1;
    return DateTime.now().weekday;
  }

  // =========================
  // ✅ Helper waktu
  // =========================
  int _nowMinute() {
    final n = DateTime.now();
    return n.hour * 60 + n.minute;
  }

  bool _isTodaySchedule() {
    // schedule.dayIndex kamu pakai 1..7 (Senin..Minggu)
    return widget.schedule.dayIndex == DateTime.now().weekday;
  }

  bool _isBeforeStartTime() {
    return _nowMinute() < widget.schedule.startMinute;
  }

  bool _isAfterEndTime() {
    return _nowMinute() > widget.schedule.endMinute;
  }

  bool _isWithinScheduleWindow() {
    final m = _nowMinute();
    return m >= widget.schedule.startMinute && m <= widget.schedule.endMinute;
  }

  bool _isOpen(Session s) {
    return (s.isOpen == true) || (s.status.toLowerCase().trim() == 'open');
  }

  // =========================
  // ✅ load state (FINAL)
  // =========================
  Future<
      ({
        Session? todaySession,
        String? myStatus,
        bool isBeforeStart,
        bool isWithinWindow,
        bool isAfterEnd,
        bool closedToday,
      })> _loadTodayState() async {
    final scheduleId = widget.schedule.id.trim();
    if (scheduleId.isEmpty) {
      return (
        todaySession: null,
        myStatus: null,
        isBeforeStart: false,
        isWithinWindow: false,
        isAfterEnd: false,
        closedToday: false,
      );
    }

    // kalau bukan hari jadwal -> tidak perlu baca session
    if (!_isTodaySchedule()) {
      return (
        todaySession: null,
        myStatus: null,
        isBeforeStart: false,
        isWithinWindow: false,
        isAfterEnd: false,
        closedToday: false,
      );
    }

    final beforeStart = _isBeforeStartTime();
    final within = _isWithinScheduleWindow();
    final afterEnd = _isAfterEndTime();

    Session? picked;

    // 1) prioritas: sesi OPEN
    final openId = await _sessionService.findOpenSessionId(scheduleId);
    if (openId != null) {
      final s = await _sessionService.getSession(
        scheduleId: scheduleId,
        sessionId: openId,
      );
      // pastikan hari ini
      if (_sameDayLocal(s.openedAt, DateTime.now())) {
        picked = s;
      }
    }

    // 2) kalau tidak ada open: ambil latest (untuk kasus CLOSED hari ini)
    bool closedToday = false;
    if (picked == null) {
      final latest = await _sessionService.getLatestSessionModelForSchedule(
        scheduleId,
        lecturerId: null,
      );

      if (latest != null && _sameDayLocal(latest.openedAt, DateTime.now())) {
        picked = latest;
        if (!_isOpen(latest)) closedToday = true;
      }
    }

    // ambil status attendance user kalau ada session hari ini
    String? st;
    if (picked != null) {
      st = await _sessionService.getMyAttendanceStatus(
        scheduleId: scheduleId,
        sessionId: picked!.id,
        uid: widget.user.uid,
      );
    }

    return (
      todaySession: picked,
      myStatus: st,
      isBeforeStart: beforeStart,
      isWithinWindow: within,
      isAfterEnd: afterEnd,
      closedToday: closedToday,
    );
  }

  // =========================
  // ✅ Banner logic (FINAL sesuai request)
  // =========================
  ({String title, String subtitle, IconData icon, ColorType type})
      _bannerForState({
    required Session? s,
    required bool isBeforeStart,
    required bool isWithinWindow,
    required bool isAfterEnd,
    required bool closedToday,
  }) {
    if (!_isTodaySchedule()) {
      return (
        title: 'Bukan jadwal hari ini',
        subtitle:
            'Detail ini hanya untuk informasi jadwal. Presensi/izin muncul saat hari jadwal.',
        icon: Icons.event_note_rounded,
        type: ColorType.muted,
      );
    }

    // sudah lewat jam jadwal -> selesai (kamu bilang ini sudah benar)
    if (isAfterEnd) {
      return (
        title: 'Jam kuliah sudah selesai',
        subtitle:
            'Sesi hari ini sudah berakhir. Jika ada kendala, silakan hubungi dosen.',
        icon: Icons.done_all_rounded,
        type: ColorType.muted,
      );
    }

    // sebelum jam mulai (hari ini tapi belum masuk jam)
    if (isBeforeStart) {
      return (
        title: 'Belum masuk jam kuliah',
        subtitle: 'Presensi/izin akan tersedia saat jam kuliah dimulai.',
        icon: Icons.schedule_rounded,
        type: ColorType.muted,
      );
    }

    // dalam jam jadwal
    if (isWithinWindow) {
      if (s == null) {
        return (
          title: 'Sesi belum dibuka',
          subtitle:
              'Sesi presensi belum dibuka oleh dosen. Silakan tunggu dosen membuka sesi.',
          icon: Icons.event_busy_rounded,
          type: ColorType.warning,
        );
      }

      if (_isOpen(s)) {
        return (
          title: 'Izin tersedia',
          subtitle:
              'Sesi presensi sedang dibuka. Kamu bisa ajukan izin sekarang.',
          icon: Icons.verified_rounded,
          type: ColorType.good,
        );
      }

      // ada session hari ini tapi closed
      if (closedToday) {
        return (
          title: 'Sesi sudah ditutup',
          subtitle:
              'Sesi presensi sudah ditutup oleh dosen. Izin tidak bisa diajukan.',
          icon: Icons.lock_rounded,
          type: ColorType.muted,
        );
      }
    }

    // fallback aman
    return (
      title: 'Status sesi',
      subtitle: 'Periksa informasi jadwal dan status sesi di halaman ini.',
      icon: Icons.info_outline_rounded,
      type: ColorType.muted,
    );
  }

  bool _canRequestIzin(Session? s, String? myStatus, bool isWithinWindow) {
    if (!isWithinWindow) return false;
    if (s == null) return false;
    if (!_isOpen(s)) return false;

    final st = (myStatus ?? '').toLowerCase().trim();
    if (st == 'izin' || st == 'hadir' || st == 'terlambat') return false;

    return true;
  }

  String _izinButtonLabel({
    required Session? s,
    required String? myStatus,
    required bool isBeforeStart,
    required bool isWithinWindow,
    required bool isAfterEnd,
    required bool closedToday,
  }) {
    if (!_isTodaySchedule()) return 'Bukan jadwal hari ini';
    if (isAfterEnd) return 'Jam kuliah selesai';
    if (isBeforeStart) return 'Belum masuk jam kuliah';

    if (!isWithinWindow) return 'Belum masuk jam kuliah';

    if (s == null) return 'Sesi belum dibuka';
    if (!_isOpen(s))
      return closedToday ? 'Sesi sudah ditutup' : 'Sesi tidak aktif';

    final st = (myStatus ?? '').toLowerCase().trim();
    if (st == 'izin') return 'Izin sudah diajukan';
    if (st == 'hadir' || st == 'terlambat') return 'Kamu sudah presensi';

    return 'Ajukan Izin';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final schedule = widget.schedule;
    final user = widget.user;

    final room = (schedule.room ?? '').trim();
    final location = (schedule.location ?? '').trim();
    final lecturerName = _safe(schedule.lecturerName, fallback: 'Dosen');

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              cs.primary.withOpacity(0.96),
              cs.primary.withOpacity(0.70),
              cs.secondary.withOpacity(0.55),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: _Glass(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ===== Topbar =====
                      Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: cs.surface.withOpacity(0.72),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Kembali',
                              icon: Icon(Icons.arrow_back, color: cs.onSurface),
                              onPressed: () => Navigator.pop(context),
                            ),
                            const Expanded(
                              child: Center(
                                child: Text(
                                  'Detail Jadwal',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: cs.secondary.withOpacity(0.22),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: cs.outlineVariant),
                              ),
                              child: const Text(
                                'UNIBA',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // ===== Header =====
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cs.surface.withOpacity(0.72),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: cs.primary.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: cs.primary.withOpacity(0.16)),
                              ),
                              child: Icon(
                                Icons.menu_book_rounded,
                                color: cs.primary,
                                size: 34,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              schedule.courseName,
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${schedule.className} • $lecturerName',
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: cs.onSurface.withOpacity(0.68),
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // ===== Chips =====
                      Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _Pill(
                                icon: Icons.calendar_today_rounded,
                                text: schedule.day),
                            _Pill(
                              icon: Icons.schedule_rounded,
                              text:
                                  '${schedule.startTime} - ${schedule.endTime}',
                            ),
                            if (room.isNotEmpty)
                              _Pill(
                                  icon: Icons.meeting_room_rounded, text: room),
                            if (location.isNotEmpty)
                              _Pill(
                                  icon: Icons.location_on_rounded,
                                  text: location),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // ===== Actions =====
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cs.surface.withOpacity(0.72),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: FutureBuilder<
                            ({
                              Session? todaySession,
                              String? myStatus,
                              bool isBeforeStart,
                              bool isWithinWindow,
                              bool isAfterEnd,
                              bool closedToday,
                            })>(
                          future: _loadTodayState(),
                          builder: (context, snap) {
                            final data = snap.data;

                            final s = data?.todaySession;
                            final st = data?.myStatus;

                            final beforeStart = data?.isBeforeStart ?? false;
                            final within = data?.isWithinWindow ?? false;
                            final afterEnd = data?.isAfterEnd ?? false;
                            final closedToday = data?.closedToday ?? false;

                            final b = _bannerForState(
                              s: s,
                              isBeforeStart: beforeStart,
                              isWithinWindow: within,
                              isAfterEnd: afterEnd,
                              closedToday: closedToday,
                            );

                            final accent = switch (b.type) {
                              ColorType.good => cs.primary,
                              ColorType.warning => cs.secondary,
                              ColorType.muted => cs.onSurface.withOpacity(0.65),
                            };

                            final canIzin = _canRequestIzin(s, st, within);

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _InfoBanner(
                                  title: b.title,
                                  subtitle: b.subtitle,
                                  icon: b.icon,
                                  accent: accent,
                                ),

                                if ((st ?? '').trim().isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  _MiniBadge(
                                      text:
                                          'Status kamu: ${st!.toUpperCase()}'),
                                ],

                                const SizedBox(height: 12),

                                FilledButton.icon(
                                  onPressed: canIzin
                                      ? () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => IzinRequestPage(
                                                user: user,
                                                schedule: schedule,
                                              ),
                                            ),
                                          ).then((_) {
                                            if (mounted) setState(() {});
                                          });
                                        }
                                      : null,
                                  icon: const Icon(
                                      Icons.assignment_turned_in_rounded),
                                  label: Text(
                                    _izinButtonLabel(
                                      s: s,
                                      myStatus: st,
                                      isBeforeStart: beforeStart,
                                      isWithinWindow: within,
                                      isAfterEnd: afterEnd,
                                      closedToday: closedToday,
                                    ),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: cs.secondary,
                                    foregroundColor: cs.onSecondary,
                                    disabledBackgroundColor:
                                        cs.onSurface.withOpacity(0.10),
                                    disabledForegroundColor:
                                        cs.onSurface.withOpacity(0.45),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    textStyle: const TextStyle(
                                        fontWeight: FontWeight.w900),
                                  ),
                                ),

                                const SizedBox(height: 10),

                                // Reminder jam kuliah
                                FilledButton.icon(
                                  onPressed: () async {
                                    final ok = await NotificationService.I
                                        .requestPermissionIfNeeded();
                                    if (!ok) {
                                      NotificationService.toast(
                                          context, 'Izin notifikasi ditolak.');
                                      return;
                                    }

                                    final id = _notifIdFromSchedule(schedule);
                                    final t = _reminderTimeFromStart(
                                        schedule.startMinute);

                                    await NotificationService.I
                                        .scheduleWeeklyReminder(
                                      id: id,
                                      weekday:
                                          _weekdayForNotif(schedule.dayIndex),
                                      hour: t.hour,
                                      minute: t.minute,
                                      title:
                                          'Pengingat Jam Kuliah • ${schedule.courseName}',
                                      body:
                                          'Mulai ${schedule.startTime}. ${room.isNotEmpty ? "Ruang: $room" : ""}',
                                    );

                                    NotificationService.toast(
                                      context,
                                      'Pengingat diset tiap ${schedule.day} '
                                      '(${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')})',
                                    );
                                  },
                                  icon: const Icon(
                                      Icons.notifications_active_rounded),
                                  label: const Text('Pengingat Jam Kuliah'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: cs.primary,
                                    foregroundColor: cs.onPrimary,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    textStyle: const TextStyle(
                                        fontWeight: FontWeight.w900),
                                  ),
                                ),

                                const SizedBox(height: 10),

                                OutlinedButton.icon(
                                  onPressed: () async {
                                    await NotificationService.I.cancelAll();
                                    NotificationService.toast(
                                        context, 'Semua reminder dihapus.');
                                  },
                                  icon: const Icon(
                                      Icons.notifications_off_rounded),
                                  label: const Text('Hapus Semua Reminder'),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    side: BorderSide(color: cs.outlineVariant),
                                    textStyle: const TextStyle(
                                        fontWeight: FontWeight.w900),
                                  ),
                                ),

                                const SizedBox(height: 12),

                                _MiniNoteCard(
                                  title: 'Tips',
                                  icon: Icons.tips_and_updates_rounded,
                                  accent: cs.secondary,
                                  body:
                                      'Pastikan notifikasi diizinkan agar pengingat muncul tepat waktu.',
                                ),
                              ],
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* ===== UI helper ===== */

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Pill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.onSurface),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String text;
  const _MiniBadge({required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          color: cs.onSurface.withOpacity(0.80),
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color? accent;

  const _InfoBanner({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final a = accent ?? cs.primary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: a.withOpacity(isDark ? 0.12 : 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: a.withOpacity(isDark ? 0.18 : 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Icon(icon, color: a),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface.withOpacity(0.92),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  softWrap: true,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface.withOpacity(0.72),
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniNoteCard extends StatelessWidget {
  final String title;
  final String body;
  final IconData icon;
  final Color accent;

  const _MiniNoteCard({
    required this.title,
    required this.body,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withOpacity(isDark ? 0.10 : 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: cs.onSurface.withOpacity(0.90),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              color: cs.onSurface.withOpacity(0.78),
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  final Widget child;
  const _Glass({required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
