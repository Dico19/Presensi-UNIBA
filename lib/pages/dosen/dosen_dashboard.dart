import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/schedule.dart';
import '../../models/session.dart';
import '../../services/schedule_service.dart';
import '../../services/session_service.dart';
import 'schedule_detail_page.dart';
import 'session_qr_page.dart';

class DosenDashboard extends StatefulWidget {
  final AppUser user;
  const DosenDashboard({super.key, required this.user});

  @override
  State<DosenDashboard> createState() => _DosenDashboardState();
}

class _DosenDashboardState extends State<DosenDashboard> {
  final _scheduleSvc = ScheduleService();
  final _sessionSvc = SessionService();

  String _q = '';
  String? _openingScheduleId;

  // ✅ cache untuk status "sudah pernah buka sesi hari ini"
  final Map<String, bool> _openedTodayCache = {};

  // ✅ konsisten dengan openSession allowBeforeMinutes
  static const int _allowBeforeMinutes = 10;

  static const _hari1to7 = {
    1: 'Senin',
    2: 'Selasa',
    3: 'Rabu',
    4: 'Kamis',
    5: 'Jumat',
    6: 'Sabtu',
    7: 'Minggu',
  };

  static const _hari0to6 = {
    0: 'Senin',
    1: 'Selasa',
    2: 'Rabu',
    3: 'Kamis',
    4: 'Jumat',
    5: 'Sabtu',
    6: 'Minggu',
  };

  String _dayLabel(int dayIndex) {
    if (_hari1to7.containsKey(dayIndex)) return _hari1to7[dayIndex]!;
    if (_hari0to6.containsKey(dayIndex)) return _hari0to6[dayIndex]!;
    return 'Hari $dayIndex';
  }

  // ✅ matcher dayIndex (support 1..7 dan 0..6)
  bool _matchDayIndex(DateTime now, int scheduleDayIndex) {
    final idx1 = now.weekday; // 1..7
    final idx0 = now.weekday - 1; // 0..6

    if (scheduleDayIndex == 0) return idx0 == 0;
    if (scheduleDayIndex == 7) return idx1 == 7;

    if (scheduleDayIndex >= 1 && scheduleDayIndex <= 6) {
      return scheduleDayIndex == idx1;
    }

    return scheduleDayIndex == idx1 || scheduleDayIndex == idx0;
  }

  bool _isToday(Schedule s) {
    final now = DateTime.now();
    return _matchDayIndex(now, s.dayIndex);
  }

  int _nowMinute() {
    final n = DateTime.now();
    return n.hour * 60 + n.minute;
  }

  bool _isAfterEnd(Schedule s) {
    final now = DateTime.now();
    if (!_matchDayIndex(now, s.dayIndex)) return false;
    return _nowMinute() >= s.endMinute;
  }

  bool _isBeforeStartWindow(Schedule s) {
    final now = DateTime.now();
    if (!_matchDayIndex(now, s.dayIndex)) return false;
    final startWindow = (s.startMinute - _allowBeforeMinutes).clamp(0, 24 * 60);
    return _nowMinute() < startWindow;
  }

  /// ✅ "aktif" di dashboard = dalam window buka (start-allowBefore .. end)
  bool _isActiveNow(Schedule s) {
    final now = DateTime.now();
    if (!_matchDayIndex(now, s.dayIndex)) return false;

    final nowMin = _nowMinute();
    final startWindow = (s.startMinute - _allowBeforeMinutes).clamp(0, 24 * 60);
    return nowMin >= startWindow && nowMin <= s.endMinute;
  }

  List<Schedule> _filter(List<Schedule> items) {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return items;

    return items.where((s) {
      final hay =
          '${s.courseName} ${s.courseCode} ${s.className} ${_dayLabel(s.dayIndex)}'
              .toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  String _fmtHHmmFromMinute(int m) {
    final h = (m ~/ 60).toString().padLeft(2, '0');
    final mm = (m % 60).toString().padLeft(2, '0');
    return '$h:$mm';
  }

  String _timeRange(Schedule s) {
    return '${_fmtHHmmFromMinute(s.startMinute)} - ${_fmtHHmmFromMinute(s.endMinute)}';
  }

  // =========================================================
  // ✅ cek apakah sudah pernah buka sesi HARI INI (untuk lock 1x/hari)
  // =========================================================
  bool _sameYMDLocal(DateTime a, DateTime b) {
    final aa = a.toLocal();
    final bb = b.toLocal();
    return aa.year == bb.year && aa.month == bb.month && aa.day == bb.day;
  }

  Future<bool> _alreadyOpenedTodayCached(Schedule s) async {
    final key = '${s.id}_${widget.user.uid}';
    if (_openedTodayCache.containsKey(key)) return _openedTodayCache[key]!;

    try {
      final latest = await _sessionSvc.getLatestSessionModelForSchedule(
        s.id,
        lecturerId: widget.user.uid,
      );

      final ok =
          latest != null && _sameYMDLocal(latest.openedAt, DateTime.now());
      _openedTodayCache[key] = ok;
      return ok;
    } catch (_) {
      _openedTodayCache[key] = false;
      return false;
    }
  }

  void _clearOpenedTodayCacheForSchedule(Schedule s) {
    final key = '${s.id}_${widget.user.uid}';
    _openedTodayCache.remove(key);
  }

  Future<void> _openSessionAndGo(Schedule s) async {
    if (_openingScheduleId != null) return;

    if (_isAfterEnd(s)) {
      _toast('Jam sudah lewat.');
      return;
    }

    if (!_isActiveNow(s)) {
      _toast('Belum waktunya.');
      return;
    }

    setState(() => _openingScheduleId = s.id);

    try {
      final locked = await _alreadyOpenedTodayCached(s);
      if (locked) {
        if (!mounted) return;
        _toast(
          'Kamu sudah membuka sesi untuk mata kuliah ini hari ini. Cek Rekap untuk detail.',
        );
        return;
      }

      final openId = await _sessionSvc.getOpenSessionForSchedule(
        s.id,
        lecturerId: widget.user.uid,
      );
      if (openId != null) {
        if (!mounted) return;
        _toast('Sesi sudah aktif. QR ditampilkan.');
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SessionQrPage(
              schedule: s,
              lecturerId: widget.user.uid,
              lecturerName: widget.user.name,
            ),
          ),
        );

        _clearOpenedTodayCacheForSchedule(s);
        if (mounted) setState(() {});
        return;
      }

      await _sessionSvc.openSession(
        schedule: s,
        lecturerId: widget.user.uid,
        lecturerName: widget.user.name,
        lateAfterMinutes: 10,
        allowBeforeMinutes: _allowBeforeMinutes,
        allowAfterMinutes: 0,
        enforceDayMatch: true,
      );

      if (!mounted) return;

      _toast('Sesi berhasil dibuka ✅');
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SessionQrPage(
            schedule: s,
            lecturerId: widget.user.uid,
            lecturerName: widget.user.name,
          ),
        ),
      );

      _clearOpenedTodayCacheForSchedule(s);
      if (mounted) setState(() {});
    } catch (e) {
      if (!mounted) return;
      _toast('Gagal buka sesi: $e');
    } finally {
      if (mounted) setState(() => _openingScheduleId = null);
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  // =========================================================
  // UI helpers for grouping
  // =========================================================
  int _relativeDayOrder(int dayIndex) {
    final today = DateTime.now().weekday; // 1..7
    final d = (dayIndex >= 0 && dayIndex <= 6) ? dayIndex + 1 : dayIndex;
    if (d < 1 || d > 7) return 999;
    final diff = (d - today) % 7;
    return diff < 0 ? diff + 7 : diff;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final todayLabel = _hari1to7[DateTime.now().weekday] ?? 'Hari';

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
        child: Column(
          children: [
            _GlassCard(
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: Icon(Icons.school_rounded, color: cs.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dosen • ${widget.user.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: cs.onSurface,
                            fontSize: 15.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Jadwal Mengajar',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface.withOpacity(0.68),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _Pill(
                    icon: Icons.calendar_month_outlined,
                    text: todayLabel,
                    tone: _PillTone.today,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _GlassCard(
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Cari jadwal (kelas / matkul)...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: cs.outlineVariant),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: cs.outlineVariant),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: cs.primary, width: 1.6),
                  ),
                  filled: true,
                  fillColor: cs.surface.withOpacity(0.75),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<List<Schedule>>(
                stream:
                    _scheduleSvc.streamAllSchedulesForLecturer(widget.user.uid),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return _GlassCard(
                      child: Row(
                        children: [
                          Icon(Icons.lock_outline, color: cs.error),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Tidak bisa memuat jadwal.\nCek login / Rules Firestore.',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: cs.onSurface.withOpacity(0.85),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final raw = snap.data ?? const <Schedule>[];
                  final items = _filter(List<Schedule>.from(raw));

                  if (items.isEmpty) {
                    return _GlassCard(
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: cs.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _q.trim().isEmpty
                                  ? 'Belum ada jadwal untuk dosen ini.'
                                  : 'Jadwal tidak ditemukan dari pencarian.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: cs.onSurface.withOpacity(0.85),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // sort overall: groups near today first, then by startMinute
                  items.sort((a, b) {
                    final ra = _relativeDayOrder(a.dayIndex);
                    final rb = _relativeDayOrder(b.dayIndex);
                    if (ra != rb) return ra.compareTo(rb);

                    // active first inside the same day
                    final aa = _isActiveNow(a) ? 0 : 1;
                    final bb = _isActiveNow(b) ? 0 : 1;
                    if (aa != bb) return aa.compareTo(bb);

                    return a.startMinute.compareTo(b.startMinute);
                  });

                  // group by day label
                  final groups = <String, List<Schedule>>{};
                  for (final s in items) {
                    final label = _dayLabel(s.dayIndex);
                    groups.putIfAbsent(label, () => []).add(s);
                  }

                  final groupKeys = groups.keys.toList()
                    ..sort((a, b) {
                      final sa = groups[a]!.first;
                      final sb = groups[b]!.first;
                      return _relativeDayOrder(sa.dayIndex)
                          .compareTo(_relativeDayOrder(sb.dayIndex));
                    });

                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: groupKeys.length,
                    itemBuilder: (context, gi) {
                      final day = groupKeys[gi];
                      final list = groups[day] ?? const <Schedule>[];

                      final isTodayGroup = day == todayLabel;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 4,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: isTodayGroup
                                        ? cs.primary
                                        : cs.onSurface.withOpacity(0.25),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  day,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14.5,
                                    color: cs.onSurface.withOpacity(0.78),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...list.map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _ScheduleCard(
                                schedule: s,
                                user: widget.user,
                                isActiveNow: _isActiveNow(s),
                                isToday: _isToday(s),
                                isAfterEnd: _isToday(s) && _isAfterEnd(s),
                                isBeforeStart:
                                    _isToday(s) && _isBeforeStartWindow(s),
                                dayLabel: _dayLabel(s.dayIndex),
                                timeRange: _timeRange(s),
                                openingScheduleId: _openingScheduleId,
                                sessionSvc: _sessionSvc,
                                sameYMDLocal: _sameYMDLocal,
                                onOpen: () => _openSessionAndGo(s),
                                onOpenDetail: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ScheduleDetailPage(
                                        schedule: s,
                                        lecturerId: widget.user.uid,
                                        lecturerName: widget.user.name,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// Card widget (UI only, logic reused)
// =========================================================
class _ScheduleCard extends StatelessWidget {
  final Schedule schedule;
  final AppUser user;

  final bool isActiveNow;
  final bool isToday;
  final bool isAfterEnd;
  final bool isBeforeStart;

  final String dayLabel;
  final String timeRange;

  final String? openingScheduleId;
  final SessionService sessionSvc;

  final bool Function(DateTime a, DateTime b) sameYMDLocal;
  final VoidCallback onOpen;
  final VoidCallback onOpenDetail;

  const _ScheduleCard({
    required this.schedule,
    required this.user,
    required this.isActiveNow,
    required this.isToday,
    required this.isAfterEnd,
    required this.isBeforeStart,
    required this.dayLabel,
    required this.timeRange,
    required this.openingScheduleId,
    required this.sessionSvc,
    required this.sameYMDLocal,
    required this.onOpen,
    required this.onOpenDetail,
  });

  _Pill _statusChip() {
    if (!isToday) {
      return const _Pill(
        icon: Icons.info_outline,
        text: 'TERJADWAL',
        tone: _PillTone.soft,
      );
    }
    if (isAfterEnd) {
      return const _Pill(
        icon: Icons.check_circle_outline,
        text: 'SELESAI',
        tone: _PillTone.today,
      );
    }
    if (isActiveNow) {
      return const _Pill(
        icon: Icons.verified,
        text: 'AKTIF',
        tone: _PillTone.success,
      );
    }
    return const _Pill(
      icon: Icons.today_rounded,
      text: 'HARI INI',
      tone: _PillTone.today,
    );
    // NOTE: isBeforeStart tetap kamu pakai di logic lain, UI cukup "HARI INI"
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final isOpening = openingScheduleId == schedule.id;

    final room = (schedule.room ?? '').trim();
    final loc = (schedule.location ?? '').trim();

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onOpenDetail,
      child: _GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // header row: title + status chip
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cs.primary.withOpacity(isActiveNow ? 0.14 : 0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Icon(
                    Icons.event_note_rounded,
                    color: isActiveNow ? cs.primary : cs.onSurface,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        schedule.courseName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${schedule.courseCode} • ${schedule.className}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: cs.onSurface.withOpacity(0.72),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _statusChip(),
              ],
            ),

            const SizedBox(height: 12),

            // ✅ chips row now includes RUANG + GEDUNG (like mahasiswa)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Pill(
                  icon: Icons.calendar_month,
                  text: dayLabel,
                  tone: _PillTone.soft,
                ),
                _Pill(
                  icon: Icons.schedule,
                  text: timeRange,
                  tone: _PillTone.soft,
                ),
                if (room.isNotEmpty)
                  _Pill(
                    icon: Icons.meeting_room,
                    text: room,
                    tone: _PillTone.soft,
                  ),
                if (loc.isNotEmpty)
                  _Pill(
                    icon: Icons.place,
                    text: loc,
                    tone: _PillTone.soft,
                  ),
              ],
            ),

            // action button only when active
            if (isActiveNow) ...[
              const SizedBox(height: 12),
              FutureBuilder<Session?>(
                future: sessionSvc.getLatestSessionModelForSchedule(
                  schedule.id,
                  lecturerId: user.uid,
                ),
                builder: (context, snapLatest) {
                  final latest = snapLatest.data;
                  final locked = (latest != null) &&
                      sameYMDLocal(latest.openedAt, DateTime.now());

                  final canOpen = !locked && !isOpening;

                  final btnText = locked
                      ? 'Sesi sudah dibuka hari ini'
                      : (isOpening ? 'Membuka...' : 'Buka Sesi (QR)');

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: canOpen ? onOpen : null,
                          icon: isOpening
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.qr_code_2),
                          label: Text(btnText),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: cs.primary,
                            foregroundColor: cs.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle:
                                const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        locked
                            ? 'Sesi sudah dibuka. Pantau di menu “Sesi” dan cek “Rekap” untuk Hadir/Terlambat/Izin/Alpa.'
                            : 'Buka sesi 1x saja. QR bisa dipantau di menu “Sesi”.',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface.withOpacity(0.65),
                          fontSize: 12.2,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],

            // hint like mahasiswa "lihat detail"
            if (!isActiveNow) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: cs.onSurface.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.info_outline, size: 18, color: cs.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Lihat detail jadwal',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: cs.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// =========================================================
// UI atoms (same style you used)
// =========================================================
class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.78),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

enum _PillTone { soft, today, success }

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  final _PillTone tone;
  const _Pill({
    required this.icon,
    required this.text,
    this.tone = _PillTone.soft,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final bg = switch (tone) {
      _PillTone.success => cs.secondary.withOpacity(0.16),
      _PillTone.today => cs.primary.withOpacity(0.16),
      _PillTone.soft => cs.surface.withOpacity(0.85),
    };

    final fg = switch (tone) {
      _PillTone.success => cs.secondary,
      _PillTone.today => cs.primary,
      _PillTone.soft => cs.onSurface,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: fg.withOpacity(0.95),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
