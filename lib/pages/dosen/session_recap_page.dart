import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/schedule.dart';
import '../../models/session.dart';
import '../../services/schedule_service.dart';
import '../../services/session_service.dart';
import '../../services/recap_pdf_service.dart';
import 'dosen_session_recap_detail_page.dart';

class SessionRecapPage extends StatefulWidget {
  final AppUser user;
  const SessionRecapPage({super.key, required this.user});

  @override
  State<SessionRecapPage> createState() => _SessionRecapPageState();
}

class _SessionRecapPageState extends State<SessionRecapPage> {
  final _scheduleSvc = ScheduleService();
  final _sessionSvc = SessionService();

  String _q = '';
  late DateTimeRange _range;

  // cache supaya export PDF langsung pakai data yang sama dengan layar
  List<Session> _cachedSessions = const [];

  static const _hari = {
    1: 'Senin',
    2: 'Selasa',
    3: 'Rabu',
    4: 'Kamis',
    5: 'Jumat',
    6: 'Sabtu',
    7: 'Minggu',
  };

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // default: 7 hari terakhir
    _range = DateTimeRange(
      start: DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 6)),
      end: DateTime(now.year, now.month, now.day),
    );
  }

  String _fmtDate(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    return '$dd/$mm/$yyyy';
  }

  DateTimeRange _presetKemarin() {
    final now = DateTime.now();
    final y = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 1));
    return DateTimeRange(start: y, end: y);
  }

  DateTimeRange _presetMingguLalu() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // minggu ini mulai Senin
    final startThisWeek = today.subtract(Duration(days: today.weekday - 1));
    final startLastWeek = startThisWeek.subtract(const Duration(days: 7));
    final endLastWeek = startThisWeek.subtract(const Duration(days: 1));
    return DateTimeRange(start: startLastWeek, end: endLastWeek);
  }

  DateTimeRange _presetBulanLalu() {
    final now = DateTime.now();
    final firstThisMonth = DateTime(now.year, now.month, 1);
    final lastMonthEnd = firstThisMonth.subtract(const Duration(days: 1));
    final lastMonthStart = DateTime(lastMonthEnd.year, lastMonthEnd.month, 1);
    return DateTimeRange(
        start: lastMonthStart,
        end: DateTime(lastMonthEnd.year, lastMonthEnd.month, lastMonthEnd.day));
  }

  List<Schedule> _filterSchedules(List<Schedule> items) {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((s) {
      final hay =
          '${s.courseName} ${s.courseCode} ${s.className} ${_hari[s.dayIndex] ?? ''}'
              .toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(DateTime.now().year - 2, 1, 1),
      lastDate: DateTime(DateTime.now().year + 1, 12, 31),
      initialDateRange: _range,
      helpText: 'Pilih rentang tanggal rekap',
      saveText: 'Pakai',
    );
    if (picked != null) {
      setState(() => _range = picked);
    }
  }

  Future<void> _exportPdf() async {
    final sessions = _cachedSessions;
    await RecapPdfService.exportRecapPdf(
      context: context,
      lecturer: widget.user,
      start: _range.start,
      end: _range.end,
      sessions: sessions,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        children: [
          _Glass(
            radius: 20,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _q = v),
                    decoration: InputDecoration(
                      hintText: 'Cari rekap (kelas / matkul / kode)...',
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
                IconButton.filledTonal(
                  onPressed: _pickRange,
                  icon: const Icon(Icons.date_range),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          _Glass(
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(
                      cs,
                      icon: Icons.today,
                      text: 'Kemarin',
                      onTap: () => setState(() => _range = _presetKemarin()),
                    ),
                    _chip(
                      cs,
                      icon: Icons.view_week,
                      text: 'Minggu lalu',
                      onTap: () => setState(() => _range = _presetMingguLalu()),
                    ),
                    _chip(
                      cs,
                      icon: Icons.calendar_month,
                      text: 'Bulan lalu',
                      onTap: () => setState(() => _range = _presetBulanLalu()),
                    ),
                    _chip(
                      cs,
                      icon: Icons.tune,
                      text:
                          '${_fmtDate(_range.start)} - ${_fmtDate(_range.end)}',
                      onTap: _pickRange,
                      solid: true,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Rekap sesi CLOSED pada periode terpilih.',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface.withOpacity(0.70),
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _exportPdf,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('Export PDF'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ===========================
          // DATA: schedules + sessions in range
          // ===========================
          Expanded(
            child: StreamBuilder<List<Schedule>>(
              stream:
                  _scheduleSvc.streamAllSchedulesForLecturer(widget.user.uid),
              builder: (context, schedSnap) {
                if (schedSnap.hasError) {
                  return _EmptyState(
                    icon: Icons.lock_outline,
                    title: 'Tidak bisa memuat jadwal.',
                    subtitle: 'Akses Firestore ditolak atau query bermasalah.',
                  );
                }

                if (schedSnap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final schedules = _filterSchedules(schedSnap.data ?? const []);
                if (schedules.isEmpty) {
                  return _EmptyState(
                    icon: Icons.bar_chart_rounded,
                    title: 'Belum ada jadwal.',
                    subtitle:
                        'Tambahkan jadwal dosen untuk melihat rekap sesi.',
                  );
                }

                return StreamBuilder<List<Session>>(
                  stream: _sessionSvc.streamClosedSessionsForLecturerInRange(
                    lecturerId: widget.user.uid,
                    start: _range.start,
                    end: _range.end,
                  ),
                  builder: (context, sessSnap) {
                    if (sessSnap.hasError) {
                      return _EmptyState(
                        icon: Icons.warning_amber_rounded,
                        title: 'Tidak bisa memuat sesi periode ini.',
                        subtitle:
                            'Biasanya karena index Firestore belum dibuat.\nCek error index di debug console.',
                      );
                    }

                    if (sessSnap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final sessions = sessSnap.data ?? const [];
                    _cachedSessions = sessions;

                    if (sessions.isEmpty) {
                      return _EmptyState(
                        icon: Icons.event_busy,
                        title: 'Tidak ada sesi pada periode ini.',
                        subtitle:
                            'Coba ganti rentang tanggal (kemarin/minggu lalu/bulan lalu).',
                      );
                    }

                    // map scheduleId -> latest session (dalam range)
                    final latestBySchedule = <String, Session>{};
                    for (final s in sessions) {
                      final key = s.scheduleId;
                      final t =
                          (s.closedAt ?? s.openedAt).millisecondsSinceEpoch;
                      final cur = latestBySchedule[key];
                      if (cur == null) {
                        latestBySchedule[key] = s;
                      } else {
                        final ct = (cur.closedAt ?? cur.openedAt)
                            .millisecondsSinceEpoch;
                        if (t > ct) latestBySchedule[key] = s;
                      }
                    }

                    // tampilkan hanya schedule yang punya sesi pada periode (lebih bersih)
                    final scheduleCards = schedules
                        .where((sch) => latestBySchedule.containsKey(sch.id))
                        .toList()
                      ..sort((a, b) {
                        final sa = latestBySchedule[a.id]!;
                        final sb = latestBySchedule[b.id]!;
                        final ta =
                            (sa.closedAt ?? sa.openedAt).millisecondsSinceEpoch;
                        final tb =
                            (sb.closedAt ?? sb.openedAt).millisecondsSinceEpoch;
                        return tb.compareTo(ta);
                      });

                    if (scheduleCards.isEmpty) {
                      return _EmptyState(
                        icon: Icons.filter_alt_off,
                        title: 'Hasil filter kosong.',
                        subtitle:
                            'Coba hapus kata kunci pencarian atau ganti periode.',
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 90),
                      itemCount: scheduleCards.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final sch = scheduleCards[i];
                        final sess = latestBySchedule[sch.id]!;
                        return _RecapCard(
                          schedule: sch,
                          session: sess,
                          hariLabel:
                              _hari[sch.dayIndex] ?? 'Hari ${sch.dayIndex}',
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RecapCard extends StatelessWidget {
  final Schedule schedule;
  final Session session;
  final String hariLabel;

  const _RecapCard({
    required this.schedule,
    required this.session,
    required this.hariLabel,
  });

  static String _fmtDT(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mi = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy $hh:$mi';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final openedAt = session.openedAt;
    final closedAt = session.closedAt;

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DosenSessionRecapDetailPage(session: session),
          ),
        );
      },
      child: _Glass(
        radius: 22,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: cs.primary.withOpacity(0.12),
                    border: Border.all(color: cs.primary.withOpacity(0.18)),
                  ),
                  child: Icon(Icons.menu_book_rounded, color: cs.primary),
                ),
                const SizedBox(width: 10),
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
                      const SizedBox(height: 4),
                      Text(
                        '${schedule.courseCode} • ${schedule.className}',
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
                const SizedBox(width: 8),
                _Pill(icon: Icons.calendar_month, text: hariLabel),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'SESI TERAKHIR (PERIODE)',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(width: 8),
                const _StatusChip(text: 'CLOSED'),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Dibuka: ${_fmtDT(openedAt)}'
              '${closedAt == null ? '' : '\nDitutup: ${_fmtDT(closedAt)}'}',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: cs.onSurface.withOpacity(0.65),
                height: 1.25,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MiniPill(
                    icon: Icons.check_circle,
                    text: 'Hadir ${session.countHadir}'),
                _MiniPill(
                    icon: Icons.timer,
                    text: 'Terlambat ${session.countTerlambat}'),
                _MiniPill(
                    icon: Icons.assignment_turned_in,
                    text: 'Izin ${session.countIzin}'),
                _MiniPill(
                    icon: Icons.cancel_rounded,
                    text: 'Alpa ${session.countAlpa}'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MiniPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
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
              fontSize: 12,
              color: cs.onSurface.withOpacity(0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String text;
  const _StatusChip({required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = cs.onSurface.withOpacity(0.85);
    final bg = cs.onSurface.withOpacity(0.08);
    final br = cs.onSurface.withOpacity(0.12);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: bg,
        border: Border.all(color: br),
      ),
      child: Text(
        text,
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: fg),
      ),
    );
  }
}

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
        borderRadius: BorderRadius.circular(999),
        color: cs.secondary.withOpacity(0.18),
        border: Border.all(color: cs.secondary.withOpacity(0.30)),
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

Widget _chip(
  ColorScheme cs, {
  required IconData icon,
  required String text,
  required VoidCallback onTap,
  bool solid = false,
}) {
  final bg =
      solid ? cs.primary.withOpacity(0.14) : cs.onSurface.withOpacity(0.06);
  final br =
      solid ? cs.primary.withOpacity(0.22) : cs.onSurface.withOpacity(0.10);
  final fg = solid ? cs.primary : cs.onSurface.withOpacity(0.85);

  return InkWell(
    borderRadius: BorderRadius.circular(999),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: bg,
        border: Border.all(color: br),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
                fontWeight: FontWeight.w900, fontSize: 12.5, color: fg),
          ),
        ],
      ),
    ),
  );
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: _Glass(
        radius: 22,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: cs.primary.withOpacity(0.12),
                border: Border.all(color: cs.primary.withOpacity(0.18)),
              ),
              child: Icon(icon, color: cs.primary, size: 28),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style:
                  TextStyle(fontWeight: FontWeight.w900, color: cs.onSurface),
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
    );
  }
}

class _Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  const _Glass({
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark
        ? const Color(0xFF0E1A30).withOpacity(0.72)
        : Colors.white.withOpacity(0.78);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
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
