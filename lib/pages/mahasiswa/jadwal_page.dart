import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/app_user.dart';
import '../../models/schedule.dart';
import '../../services/schedule_service.dart';
import 'schedule_detail_page_mhs.dart';

class JadwalPage extends StatefulWidget {
  final AppUser user;
  const JadwalPage({super.key, required this.user});

  @override
  State<JadwalPage> createState() => _JadwalPageState();
}

class _JadwalPageState extends State<JadwalPage> {
  final _scheduleSvc = ScheduleService();
  final _search = TextEditingController();

  int? _dayFilter; // null = semua
  String _lecturerFilter = '';

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final classId = (widget.user.classId ?? '').trim();
    if (classId.isEmpty) {
      return const _EmptyState(
        title: 'ClassId belum di-set',
        subtitle:
            'Akun kamu belum punya classId.\nTambahkan field classId di users/{uid} agar jadwal bisa tampil.',
      );
    }

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
        child: _Glass(
          isDark: isDark,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(cs: cs, isDark: isDark, user: widget.user),
                const SizedBox(height: 12),
                _SearchAndFilterBar(
                  cs: cs,
                  isDark: isDark,
                  controller: _search,
                  dayFilter: _dayFilter,
                  onDayChanged: (v) => setState(() => _dayFilter = v),
                  onClear: () {
                    _search.clear();
                    setState(() {
                      _dayFilter = null;
                      _lecturerFilter = '';
                    });
                  },
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: StreamBuilder<List<Schedule>>(
                    stream: _scheduleSvc.streamSchedulesForClass(classId),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return _EmptyState(
                          title: 'Gagal memuat jadwal',
                          subtitle: snap.error.toString(),
                        );
                      }
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const _ScheduleSkeleton();
                      }

                      final raw = snap.data ?? const [];
                      final filtered = _applyFilter(raw);

                      if (filtered.isEmpty) {
                        return const _EmptyState(
                          title: 'Tidak ada jadwal',
                          subtitle:
                              'Coba hapus filter/search, atau jadwal belum diinput.',
                        );
                      }

                      final grouped = _groupByDay(filtered);

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          ...grouped.entries.map((e) {
                            final dayIndex = e.key;
                            final dayName = _dayName(dayIndex);
                            final items = e.value;

                            final todayIdx = DateTime.now().weekday;
                            final isTodayGroup = dayIndex == todayIdx;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _DayHeader(
                                    cs: cs,
                                    isDark: isDark,
                                    title: dayName,
                                    badge: isTodayGroup ? 'HARI INI' : null,
                                  ),
                                  const SizedBox(height: 10),
                                  ...items.map(
                                    (s) => Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: _ScheduleCard(
                                        cs: cs,
                                        isDark: isDark,
                                        user: widget.user,
                                        schedule: s,
                                        onOpenDetail: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                ScheduleDetailPageMhs(
                                              user: widget.user,
                                              schedule: s,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 4),
                          Center(
                            child: Text(
                              'Tarik ke bawah untuk refresh',
                              style: TextStyle(
                                color: cs.onSurface.withOpacity(0.55),
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Schedule> _applyFilter(List<Schedule> list) {
    final q = _search.text.trim().toLowerCase();
    final dayFilter = _dayFilter;
    final lec = _lecturerFilter.trim().toLowerCase();

    return list.where((s) {
      if (dayFilter != null && s.dayIndex != dayFilter) return false;

      if (lec.isNotEmpty &&
          !s.lecturerName.toLowerCase().contains(lec) &&
          !s.courseName.toLowerCase().contains(lec)) return false;

      if (q.isEmpty) return true;

      final hay =
          '${s.courseName} ${s.courseCode} ${s.className} ${s.lecturerName}'
              .toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  Map<int, List<Schedule>> _groupByDay(List<Schedule> list) {
    final map = <int, List<Schedule>>{};
    for (final s in list) {
      map.putIfAbsent(s.dayIndex, () => []);
      map[s.dayIndex]!.add(s);
    }
    for (final e in map.entries) {
      e.value.sort((a, b) => a.startMinute.compareTo(b.startMinute));
    }
    final keys = map.keys.toList()..sort();
    final out = <int, List<Schedule>>{};
    for (final k in keys) {
      out[k] = map[k]!;
    }
    return out;
  }

  String _dayName(int dayIndex) {
    switch (dayIndex) {
      case 1:
        return 'Senin';
      case 2:
        return 'Selasa';
      case 3:
        return 'Rabu';
      case 4:
        return 'Kamis';
      case 5:
        return 'Jumat';
      case 6:
        return 'Sabtu';
      case 7:
        return 'Minggu';
      default:
        return 'Hari $dayIndex';
    }
  }
}

class _ScheduleCard extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final AppUser user;
  final Schedule schedule;
  final VoidCallback onOpenDetail;

  const _ScheduleCard({
    required this.cs,
    required this.isDark,
    required this.user,
    required this.schedule,
    required this.onOpenDetail,
  });

  final _db = FirebaseFirestore.instance;

  int _nowMinute(DateTime dt) => dt.hour * 60 + dt.minute;

  bool _dayMatchesSchedule(int scheduleDayIndex, DateTime now) {
    final idx1 = now.weekday; // 1..7
    final idx0 = now.weekday - 1; // 0..6

    if (scheduleDayIndex == 0) return idx0 == 0;
    if (scheduleDayIndex == 7) return idx1 == 7;

    if (scheduleDayIndex >= 1 && scheduleDayIndex <= 6) {
      return scheduleDayIndex == idx1;
    }

    return scheduleDayIndex == idx1 || scheduleDayIndex == idx0;
  }

  bool _isScheduleActiveNow(Schedule s, DateTime now) {
    if (!_dayMatchesSchedule(s.dayIndex, now)) return false;
    final m = _nowMinute(now);
    return m >= s.startMinute && m <= s.endMinute;
  }

  bool _isScheduleFinishedToday(Schedule s, DateTime now) {
    if (!_dayMatchesSchedule(s.dayIndex, now)) return false;
    final m = _nowMinute(now);
    return m > s.endMinute;
  }

  Future<String?> _findOpenSessionIdForSchedule(String scheduleId) async {
    try {
      final q = await _db
          .collection('schedules')
          .doc(scheduleId)
          .collection('sessions')
          .where('isOpen', isEqualTo: true)
          .orderBy('openedAt', descending: true)
          .limit(1)
          .get();
      if (q.docs.isEmpty) return null;
      return q.docs.first.id;
    } catch (_) {
      final q = await _db
          .collection('schedules')
          .doc(scheduleId)
          .collection('sessions')
          .where('isOpen', isEqualTo: true)
          .limit(10)
          .get();
      if (q.docs.isEmpty) return null;
      return q.docs.first.id;
    }
  }

  Future<bool> _hasClosedSessionToday(String scheduleId) async {
    try {
      final q = await _db
          .collection('schedules')
          .doc(scheduleId)
          .collection('sessions')
          .orderBy('openedAt', descending: true)
          .limit(1)
          .get();
      if (q.docs.isEmpty) return false;

      final d = q.docs.first.data();
      final openedAt = (d['openedAt'] is Timestamp)
          ? (d['openedAt'] as Timestamp).toDate()
          : null;
      if (openedAt == null) return false;

      final now = DateTime.now();
      final sameDay = openedAt.year == now.year &&
          openedAt.month == now.month &&
          openedAt.day == now.day;

      if (!sameDay) return false;

      final isOpen = (d['isOpen'] == true) ||
          ((d['status'] ?? '').toString().toLowerCase().trim() == 'open');

      return !isOpen; // closed hari ini
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final activeNow = _isScheduleActiveNow(schedule, now);
    final finishedToday = _isScheduleFinishedToday(schedule, now);

    return _Glass(
      isDark: isDark,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onOpenDetail,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          schedule.courseName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: cs.onSurface,
                            fontSize: 15.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${schedule.className} • ${schedule.lecturerName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface.withOpacity(0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  FutureBuilder<String?>(
                    future: _findOpenSessionIdForSchedule(schedule.id),
                    builder: (context, snapOpen) {
                      final openId = snapOpen.data;

                      // kalau open -> AKTIF
                      if (openId != null && openId.isNotEmpty) {
                        return _Chip(cs: cs, text: 'AKTIF', good: true);
                      }

                      // belum open
                      if (activeNow) {
                        return FutureBuilder<bool>(
                          future: _hasClosedSessionToday(schedule.id),
                          builder: (context, snapClosed) {
                            final closedToday = snapClosed.data == true;
                            return _Chip(
                              cs: cs,
                              text: closedToday ? 'DITUTUP' : 'BELUM DIBUKA',
                              good: false,
                            );
                          },
                        );
                      }

                      // di luar jam
                      return _Chip(
                        cs: cs,
                        text: finishedToday ? 'SELESAI' : 'MENUNGGU',
                        good: false,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _PillSmall(
                    cs: cs,
                    icon: Icons.calendar_month,
                    text: _hari(schedule.dayIndex),
                  ),
                  _PillSmall(
                    cs: cs,
                    icon: Icons.schedule,
                    text:
                        '${_fmtMinute(schedule.startMinute)} - ${_fmtMinute(schedule.endMinute)}',
                  ),
                  if ((schedule.room ?? '').trim().isNotEmpty)
                    _PillSmall(
                        cs: cs, icon: Icons.meeting_room, text: schedule.room!),
                  if ((schedule.location ?? '').trim().isNotEmpty)
                    _PillSmall(
                        cs: cs, icon: Icons.place, text: schedule.location!),
                ],
              ),
              const SizedBox(height: 12),

              // tombol status: selalu buka detail, tidak ke izin
              FutureBuilder<String?>(
                future: _findOpenSessionIdForSchedule(schedule.id),
                builder: (context, snapOpen) {
                  final openId = snapOpen.data;

                  String label = 'Lihat detail jadwal';
                  IconData icon = Icons.info_outline;
                  bool enabled = true;

                  if (openId != null && openId.isNotEmpty) {
                    label = 'Sesi sedang aktif';
                    icon = Icons.check_circle_outline;
                    enabled = true;
                  } else if (activeNow) {
                    return FutureBuilder<bool>(
                      future: _hasClosedSessionToday(schedule.id),
                      builder: (context, snapClosed) {
                        final closedToday = snapClosed.data == true;

                        label = closedToday
                            ? 'Sesi sudah ditutup'
                            : 'Sesi belum dibuka';
                        icon = closedToday
                            ? Icons.lock_outline
                            : Icons.hourglass_bottom;
                        enabled = true; // tetap boleh buka detail

                        return _ActionButton(
                          cs: cs,
                          text: label,
                          icon: icon,
                          enabled: enabled,
                          onTap: onOpenDetail,
                        );
                      },
                    );
                  } else if (finishedToday) {
                    label = 'Sesi selesai';
                    icon = Icons.done_all;
                    enabled = true;
                  }

                  return _ActionButton(
                    cs: cs,
                    text: label,
                    icon: icon,
                    enabled: enabled,
                    onTap: onOpenDetail,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _hari(int i) {
    switch (i) {
      case 1:
        return 'Senin';
      case 2:
        return 'Selasa';
      case 3:
        return 'Rabu';
      case 4:
        return 'Kamis';
      case 5:
        return 'Jumat';
      case 6:
        return 'Sabtu';
      case 7:
        return 'Minggu';
      default:
        return 'Hari $i';
    }
  }

  static String _fmtMinute(int m) {
    final h = (m ~/ 60).toString().padLeft(2, '0');
    final mi = (m % 60).toString().padLeft(2, '0');
    return '$h:$mi';
  }
}

class _ActionButton extends StatelessWidget {
  final ColorScheme cs;
  final String text;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _ActionButton({
    required this.cs,
    required this.text,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.65,
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: enabled ? onTap : null,
          icon: Icon(icon),
          label: Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final ColorScheme cs;
  final String text;
  final bool good;

  const _Chip({required this.cs, required this.text, required this.good});

  @override
  Widget build(BuildContext context) {
    final fg = good ? cs.primary : cs.onSurface.withOpacity(0.80);
    final bg =
        good ? cs.primary.withOpacity(0.14) : cs.onSurface.withOpacity(0.08);
    final br =
        good ? cs.primary.withOpacity(0.22) : cs.onSurface.withOpacity(0.12);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: bg,
        border: Border.all(color: br),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 12,
          color: fg,
        ),
      ),
    );
  }
}

class _PillSmall extends StatelessWidget {
  final ColorScheme cs;
  final IconData icon;
  final String text;

  const _PillSmall({
    required this.cs,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: cs.onSurface.withOpacity(0.06),
        border: Border.all(color: cs.onSurface.withOpacity(0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.onSurface.withOpacity(0.85)),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12.5,
              color: cs.onSurface.withOpacity(0.85),
            ),
          ),
        ],
      ),
    );
  }
}

/* ===================== UI PARTS DI BAWAH INI BIAR AMAN ===================== */

class _Header extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final AppUser user;

  const _Header({required this.cs, required this.isDark, required this.user});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: cs.primary.withOpacity(0.12),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Icon(Icons.calendar_month, color: cs.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Jadwal / Sesi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
              ),
              Text(
                'Mahasiswa • ${user.name}',
                style: TextStyle(
                  color: cs.onSurface.withOpacity(0.65),
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SearchAndFilterBar extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final TextEditingController controller;

  final int? dayFilter;
  final void Function(int? v) onDayChanged;
  final VoidCallback onClear;

  const _SearchAndFilterBar({
    required this.cs,
    required this.isDark,
    required this.controller,
    required this.dayFilter,
    required this.onDayChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Cari mat...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.transparent,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: cs.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: cs.outlineVariant),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        DropdownButton<int?>(
          value: dayFilter,
          onChanged: onDayChanged,
          underline: const SizedBox.shrink(),
          items: const [
            DropdownMenuItem(value: null, child: Text('Semua')),
            DropdownMenuItem(value: 1, child: Text('Senin')),
            DropdownMenuItem(value: 2, child: Text('Selasa')),
            DropdownMenuItem(value: 3, child: Text('Rabu')),
            DropdownMenuItem(value: 4, child: Text('Kamis')),
            DropdownMenuItem(value: 5, child: Text('Jumat')),
            DropdownMenuItem(value: 6, child: Text('Sabtu')),
            DropdownMenuItem(value: 7, child: Text('Minggu')),
          ],
        ),
        const SizedBox(width: 6),
        IconButton(
          onPressed: onClear,
          icon: const Icon(Icons.tune),
        ),
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  final ColorScheme cs;
  final bool isDark;
  final String title;
  final String? badge;

  const _DayHeader({
    required this.cs,
    required this.isDark,
    required this.title,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 22,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: cs.primary.withOpacity(0.55),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: cs.onSurface,
            fontSize: 14,
          ),
        ),
        if (badge != null) ...[
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: cs.secondary.withOpacity(0.18),
              border: Border.all(color: cs.secondary.withOpacity(0.30)),
            ),
            child: Text(
              badge!,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12,
                color: cs.onSurface.withOpacity(0.85),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: _Glass(
          isDark: Theme.of(context).brightness == Brightness.dark,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.info_outline, color: cs.primary, size: 34),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface.withOpacity(0.65),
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

class _ScheduleSkeleton extends StatelessWidget {
  const _ScheduleSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _Glass extends StatelessWidget {
  final Widget child;
  final bool isDark;

  const _Glass({required this.child, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final bg = isDark
        ? const Color(0xFF0E1A30).withOpacity(0.72)
        : Colors.white.withOpacity(0.78);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: cs.onSurface.withOpacity(isDark ? 0.14 : 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.25 : 0.10),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}
