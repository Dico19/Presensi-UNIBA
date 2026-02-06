import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/schedule.dart';
import '../../models/session.dart';
import '../../services/session_service.dart';
import 'session_qr_page.dart';

class ScheduleDetailPage extends StatefulWidget {
  final Schedule schedule;

  // ✅ WAJIB untuk SessionQrPage (openSession butuh ini)
  final String lecturerId;
  final String lecturerName;

  const ScheduleDetailPage({
    super.key,
    required this.schedule,
    required this.lecturerId,
    required this.lecturerName,
  });

  @override
  State<ScheduleDetailPage> createState() => _ScheduleDetailPageState();
}

class _ScheduleDetailPageState extends State<ScheduleDetailPage> {
  final _sessionSvc = SessionService();

  static const _dayNames = <String>[
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  // toleransi supaya dosen boleh buka sedikit sebelum mulai
  static const int _allowBeforeMinutes = 10;

  late Future<_TodaySessionState> _todayStateFuture;

  @override
  void initState() {
    super.initState();
    _todayStateFuture = _loadTodayState();
  }

  Future<_TodaySessionState> _loadTodayState() async {
    // 1) cek sesi OPEN dulu (kalau ada, tombol jadi "Lihat QR")
    final openId = await _sessionSvc.getOpenSessionForSchedule(
      widget.schedule.id,
      lecturerId: widget.lecturerId,
    );

    if (openId != null) {
      return _TodaySessionState(openSessionId: openId, openedToday: true);
    }

    // 2) kalau tidak ada OPEN, cek latest session -> apakah dibuat hari ini?
    final latest = await _sessionSvc.getLatestSessionModelForSchedule(
      widget.schedule.id,
      lecturerId: widget.lecturerId,
    );

    final openedToday =
        (latest != null) && _isSameDate(latest.openedAt, DateTime.now());

    return _TodaySessionState(openSessionId: null, openedToday: openedToday);
  }

  bool _isSameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ---------- Cocokin hari pakai NAMA HARI ----------
  bool _matchDayName(DateTime now, String scheduleDayName) {
    final s = scheduleDayName.trim().toLowerCase();
    if (s.isEmpty) return true; // kalau kosong, jangan nge-block
    final today = _dayNames[now.weekday - 1].toLowerCase();
    return s == today;
  }

  // fallback label kalau mau tampilkan dari dayIndex (tetap ada)
  String _dayLabel(int dayIndex) {
    // support 1..7
    if (dayIndex >= 1 && dayIndex <= 7) return _dayNames[dayIndex - 1];
    // support 0..6
    if (dayIndex >= 0 && dayIndex <= 6) return _dayNames[dayIndex];
    return 'Hari $dayIndex';
  }

  String _time(int h, int m) =>
      DateFormat('HH:mm').format(DateTime(0, 1, 1, h, m));

  int _hFromTotal(int total) => total ~/ 60;
  int _mFromTotal(int total) => total % 60;

  DateTime _startOfTodayFromMinute(DateTime now, int minuteOfDay) {
    final h = _hFromTotal(minuteOfDay);
    final m = _mFromTotal(minuteOfDay);
    return DateTime(now.year, now.month, now.day, h, m);
  }

  /// Window: boleh buka mulai (start - allowBefore) sampai end
  bool _canOpenNow(Schedule s) {
    final now = DateTime.now();

    // ✅ pakai schedule.day (string), bukan schedule.dayIndex
    if (!_matchDayName(now, s.day)) return false;

    final nowMin = now.hour * 60 + now.minute;
    final startWindow = (s.startMinute - _allowBeforeMinutes).clamp(0, 24 * 60);
    return nowMin >= startWindow && nowMin <= s.endMinute;
  }

  /// Apakah sekarang sudah lewat end (>= end)
  bool _isAfterEnd(Schedule s) {
    final now = DateTime.now();
    if (!_matchDayName(now, s.day)) return false;
    final nowMin = now.hour * 60 + now.minute;
    return nowMin >= s.endMinute; // ✅ >= biar pas jam selesai langsung selesai
  }

  /// Apakah sekarang masih sebelum startWindow
  bool _isBeforeStartWindow(Schedule s) {
    final now = DateTime.now();
    if (!_matchDayName(now, s.day)) return false;
    final nowMin = now.hour * 60 + now.minute;
    final startWindow = (s.startMinute - _allowBeforeMinutes).clamp(0, 24 * 60);
    return nowMin < startWindow;
  }

  /// Apakah sekarang berada dalam jam kuliah (startWindow..end)
  bool _isInWindow(Schedule s) {
    return _canOpenNow(s); // startWindow <= now <= end
  }

  String _statusText(Schedule s, _TodaySessionState todayState) {
    final now = DateTime.now();

    final hasOpenSession = todayState.openSessionId != null;
    final openedToday = todayState.openedToday;

    final sh = _hFromTotal(s.startMinute);
    final sm = _mFromTotal(s.startMinute);
    final eh = _hFromTotal(s.endMinute);
    final em = _mFromTotal(s.endMinute);

    final start = _startOfTodayFromMinute(now, s.startMinute);
    final end = _startOfTodayFromMinute(now, s.endMinute);
    final startWindow =
        start.subtract(const Duration(minutes: _allowBeforeMinutes));

    // ✅ 0) kalau ada sesi OPEN -> selalu tampil aktif
    if (hasOpenSession) {
      return 'Sesi sudah dibuka dan masih aktif. Kamu bisa lihat QR sesi.';
    }

    // ✅ 1) cek hari dulu
    if (!_matchDayName(now, s.day)) {
      final label =
          (s.day.trim().isNotEmpty) ? s.day.trim() : _dayLabel(s.dayIndex);
      return 'Bukan hari jadwal. Jadwal: $label';
    }

    // ✅ 2) PRIORITAS FIX: kalau jam sudah lewat
    if (!now.isBefore(end)) {
      return 'Jam sudah lewat. Selesai ${_time(eh, em)}';
    }

    // ✅ 3) sebelum startWindow
    if (now.isBefore(startWindow)) {
      final mins = startWindow.difference(now).inMinutes;
      return 'Belum waktunya. Bisa buka mulai ${_time(startWindow.hour, startWindow.minute)} (± $mins menit lagi)';
    }

    // ✅ 4) sebelum start (tapi sudah masuk startWindow)
    if (now.isBefore(start)) {
      final mins = start.difference(now).inMinutes;
      return 'Hampir mulai. Jadwal mulai ${_time(sh, sm)} (± $mins menit lagi). Kamu sudah boleh buka sesi.';
    }

    // ✅ 5) dalam jam kuliah (start..end), dan TIDAK ada open session
    if (openedToday) {
      return 'Sesi sudah pernah dibuka hari ini. Tombol buka sesi dinonaktifkan.';
    }

    return 'Sesuai jadwal sekarang ✅ Kamu bisa buka/lihat QR sesi.';
  }

  String _safe(String? v, {String fallback = '-'}) {
    final s = (v ?? '').trim();
    return s.isEmpty ? fallback : s;
  }

  Future<void> _goQr() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SessionQrPage(
          schedule: widget.schedule,
          lecturerId: widget.lecturerId,
          lecturerName: widget.lecturerName,
        ),
      ),
    );

    // refresh state setelah balik dari QR
    if (!mounted) return;
    setState(() {
      _todayStateFuture = _loadTodayState();
    });
  }

  Future<void> _openSessionThenGoQr() async {
    try {
      await _sessionSvc.openSession(
        schedule: widget.schedule,
        lecturerId: widget.lecturerId,
        lecturerName: widget.lecturerName,
        lateAfterMinutes: 10,
        allowBeforeMinutes: _allowBeforeMinutes,
        allowAfterMinutes: 0,
        enforceDayMatch: true,
      );

      if (!mounted) return;

      setState(() {
        _todayStateFuture = _loadTodayState();
      });

      await _goQr();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final s = widget.schedule;

    final sh = _hFromTotal(s.startMinute);
    final sm = _mFromTotal(s.startMinute);
    final eh = _hFromTotal(s.endMinute);
    final em = _mFromTotal(s.endMinute);

    final room = _safe(s.room, fallback: '');
    final location = _safe(s.location, fallback: '');
    final hasRoom = room.trim().isNotEmpty;
    final hasLocation = location.trim().isNotEmpty;

    final dayLabel =
        s.day.trim().isNotEmpty ? s.day.trim() : _dayLabel(s.dayIndex);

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
                child: FutureBuilder<_TodaySessionState>(
                  future: _todayStateFuture,
                  builder: (context, snap) {
                    final loading =
                        snap.connectionState == ConnectionState.waiting;

                    final todayState = snap.data ??
                        const _TodaySessionState(
                          openSessionId: null,
                          openedToday: false,
                        );

                    final hasOpenSession = todayState.openSessionId != null;
                    final openedToday = todayState.openedToday;

                    final isToday = _matchDayName(DateTime.now(), s.day);
                    final isAfterEnd = isToday && _isAfterEnd(s);
                    final beforeStartWindow =
                        isToday && _isBeforeStartWindow(s);
                    final inWindow = isToday && _isInWindow(s);

                    // tombol rules sama seperti versi lama
                    final btnEnabled = !loading &&
                        (hasOpenSession ||
                            (inWindow && !openedToday && !isAfterEnd));

                    final btnLabel = loading
                        ? 'Memuat...'
                        : (hasOpenSession
                            ? 'Lihat QR Sesi'
                            : (isAfterEnd
                                ? 'Jam sudah lewat'
                                : (openedToday
                                    ? 'Sesi sudah dibuka hari ini'
                                    : (inWindow
                                        ? 'Buka Sesi / Lihat QR'
                                        : 'Belum waktunya'))));

                    // badge status buat pill
                    final statusText = hasOpenSession
                        ? 'AKTIF'
                        : (isAfterEnd
                            ? 'SELESAI'
                            : (openedToday && inWindow
                                ? 'TERKUNCI'
                                : (inWindow ? 'AKTIF' : 'INFO')));

                    final statusGood =
                        hasOpenSession || (inWindow && !openedToday);

                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ===== Topbar (mirip mahasiswa) =====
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
                                  icon: Icon(Icons.arrow_back,
                                      color: cs.onSurface),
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
                                    border:
                                        Border.all(color: cs.outlineVariant),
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

                          // ===== Header center (mirip mahasiswa) =====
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
                                      color: cs.primary.withOpacity(0.16),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.menu_book_rounded,
                                    color: cs.primary,
                                    size: 34,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  s.courseName,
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
                                  '${s.className} • ${widget.lecturerName}',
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

                          // ===== Chips (mirip mahasiswa) =====
                          Center(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _Pill(
                                  icon: Icons.calendar_today_rounded,
                                  text: dayLabel,
                                ),
                                _Pill(
                                  icon: Icons.schedule_rounded,
                                  text: '${_time(sh, sm)} - ${_time(eh, em)}',
                                ),
                                if (hasRoom)
                                  _Pill(
                                    icon: Icons.meeting_room_rounded,
                                    text: room,
                                  ),
                                if (hasLocation)
                                  _Pill(
                                    icon: Icons.location_on_rounded,
                                    text: location,
                                  ),
                                _Pill(
                                  icon: statusGood
                                      ? Icons.verified_rounded
                                      : Icons.info_outline_rounded,
                                  text: statusText,
                                  tone: statusGood
                                      ? _PillTone.good
                                      : _PillTone.soft,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

                          // ===== Lokasi (lebih rapi, mirip mahasiswa) =====
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cs.surface.withOpacity(0.72),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: cs.outlineVariant),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lokasi',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: cs.onSurface.withOpacity(0.88),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _KVRow(
                                    label: 'Ruang',
                                    value: hasRoom ? room : '-'),
                                const SizedBox(height: 8),
                                _KVRow(
                                  label: 'Gedung',
                                  value: hasLocation ? location : '-',
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // ===== Info Banner (pro + jelas) =====
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cs.surface.withOpacity(0.72),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: cs.outlineVariant),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: statusGood
                                        ? cs.primary.withOpacity(0.14)
                                        : cs.onSurface.withOpacity(0.06),
                                    borderRadius: BorderRadius.circular(12),
                                    border:
                                        Border.all(color: cs.outlineVariant),
                                  ),
                                  child: Icon(
                                    statusGood
                                        ? Icons.verified_rounded
                                        : Icons.info_outline_rounded,
                                    color: statusGood
                                        ? cs.primary
                                        : cs.onSurface.withOpacity(0.75),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _statusText(s, todayState),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: cs.onSurface.withOpacity(0.82),
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // ===== CTA Button (full width, bawah) =====
                          SizedBox(
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: btnEnabled
                                  ? () async {
                                      if (hasOpenSession) {
                                        await _goQr();
                                      } else {
                                        await _openSessionThenGoQr();
                                      }
                                    }
                                  : null,
                              icon: loading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.qr_code_2),
                              label: Text(btnLabel),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cs.primary,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    cs.onSurface.withOpacity(0.12),
                                disabledForegroundColor:
                                    cs.onSurface.withOpacity(0.45),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                textStyle: const TextStyle(
                                    fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),

                          const SizedBox(height: 10),

                          // ===== Small helper text =====
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: cs.onSurface.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: cs.outlineVariant),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  beforeStartWindow
                                      ? Icons.timer_outlined
                                      : (isAfterEnd
                                          ? Icons.schedule_rounded
                                          : Icons.info_outline_rounded),
                                  size: 18,
                                  color: cs.onSurface.withOpacity(0.75),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    beforeStartWindow
                                        ? 'Tombol akan aktif ± $_allowBeforeMinutes menit sebelum mulai.'
                                        : (isAfterEnd
                                            ? 'Jadwal sudah selesai. Pantau rekap/riwayat untuk evaluasi presensi.'
                                            : 'Buka sesi 1x saja. QR dipantau di menu “Sesi”.'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: cs.onSurface.withOpacity(0.70),
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TodaySessionState {
  final String? openSessionId; // ada sesi OPEN
  final bool openedToday; // ada sesi hari ini (open/closed)

  const _TodaySessionState({
    required this.openSessionId,
    required this.openedToday,
  });
}

class _KVRow extends StatelessWidget {
  final String label;
  final String value;
  const _KVRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: cs.onSurface.withOpacity(0.68),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: cs.onSurface.withOpacity(0.86),
            ),
          ),
        ),
      ],
    );
  }
}

enum _PillTone { soft, good }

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
      _PillTone.good => cs.primary.withOpacity(0.14),
      _PillTone.soft => cs.surface.withOpacity(0.85),
    };

    final fg = switch (tone) {
      _PillTone.good => cs.primary,
      _PillTone.soft => cs.onSurface,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: cs.onSurface.withOpacity(0.84),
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
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
