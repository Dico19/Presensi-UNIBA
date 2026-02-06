import 'package:cloud_firestore/cloud_firestore.dart';
import 'schedule.dart';

class Session {
  final String id;
  final String scheduleId;

  final String classId;
  final String className;

  final String courseName;
  final String courseCode;

  final String lecturerId;
  final String lecturerName;

  final String qrSecret;

  final bool isOpen;
  final String status; // open/closed

  final int dayIndex; // 0..6 atau 1..7
  final int startMinute;
  final int endMinute;

  final DateTime openedAt;
  final DateTime? endAt;
  final DateTime? closedAt;

  final int lateAfterMinutes;

  final int countHadir;
  final int countTerlambat;
  final int countIzin;
  final int countAlpa;

  const Session({
    required this.id,
    required this.scheduleId,
    required this.classId,
    required this.className,
    required this.courseName,
    required this.courseCode,
    required this.lecturerId,
    required this.lecturerName,
    required this.qrSecret,
    required this.isOpen,
    required this.status,
    required this.dayIndex,
    required this.startMinute,
    required this.endMinute,
    required this.openedAt,
    required this.endAt,
    required this.closedAt,
    required this.lateAfterMinutes,
    required this.countHadir,
    required this.countTerlambat,
    required this.countIzin,
    required this.countAlpa,
  });

  // =========================
  // Helpers
  // =========================
  static DateTime? _asDate(dynamic x) {
    if (x == null) return null;
    if (x is Timestamp) return x.toDate();
    if (x is DateTime) return x;
    return null;
  }

  static int _toInt(dynamic v, {int fallback = 0}) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  static bool _toBool(dynamic v, {bool fallback = false}) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.trim().toLowerCase();
      if (s == 'true' || s == '1' || s == 'yes') return true;
      if (s == 'false' || s == '0' || s == 'no') return false;
    }
    return fallback;
  }

  static String _toStr(dynamic v, {String fallback = ''}) {
    if (v == null) return fallback;
    final s = v.toString();
    return s.trim().isEmpty ? fallback : s;
  }

  static String _normStatus(String s, {required bool isOpen}) {
    final v = s.trim().toLowerCase();
    if (v == 'open' || v == 'opened') return 'open';
    if (v == 'closed' || v == 'close') return 'closed';
    return isOpen ? 'open' : 'closed';
  }

  int get dayIndexNormalized {
    if (dayIndex >= 1 && dayIndex <= 7) return dayIndex;
    if (dayIndex >= 0 && dayIndex <= 6) return dayIndex + 1;
    return DateTime.now().weekday;
  }

  static const Map<int, String> _hari = {
    1: 'Senin',
    2: 'Selasa',
    3: 'Rabu',
    4: 'Kamis',
    5: 'Jumat',
    6: 'Sabtu',
    7: 'Minggu',
  };

  String get dayName => _hari[dayIndexNormalized] ?? 'Hari';

  static String _fmtHHmmFromMinute(int m) {
    final h = (m ~/ 60).toString().padLeft(2, '0');
    final mm = (m % 60).toString().padLeft(2, '0');
    return '$h:$mm';
  }

  String get startTime => _fmtHHmmFromMinute(startMinute);
  String get endTime => _fmtHHmmFromMinute(endMinute);

  factory Session.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};

    final opened = _asDate(d['openedAt']) ??
        _asDate(d['createdAt']) ??
        _asDate(d['updatedAt']) ??
        DateTime.fromMillisecondsSinceEpoch(0);

    final rawStatus = _toStr(d['status']);
    final openFlag = _toBool(d['isOpen'], fallback: false);
    final open = openFlag || rawStatus.toLowerCase().trim() == 'open';
    final status = _normStatus(rawStatus, isOpen: open);

    // ✅ endAt: prioritas autoCloseAt (yang paling logis untuk expired)
    final endAt = _asDate(d['autoCloseAt']) ?? _asDate(d['endAt']);

    return Session(
      id: doc.id,
      scheduleId: _toStr(d['scheduleId']),
      classId: _toStr(d['classId']),
      className: _toStr(d['className']),
      courseName: _toStr(d['courseName']),
      courseCode: _toStr(d['courseCode']),
      lecturerId: _toStr(d['lecturerId']),
      lecturerName: _toStr(d['lecturerName']),
      qrSecret: _toStr(d['qrSecret']),
      isOpen: open,
      status: status,
      dayIndex: _toInt(d['dayIndex'], fallback: DateTime.now().weekday),
      startMinute: _toInt(d['startMinute'], fallback: 0),
      endMinute: _toInt(d['endMinute'], fallback: 0),
      openedAt: opened,
      endAt: endAt,
      closedAt: _asDate(d['closedAt']),
      lateAfterMinutes: _toInt(d['lateAfterMinutes'], fallback: 10),
      countHadir: _toInt(d['countHadir'], fallback: 0),
      countTerlambat: _toInt(d['countTerlambat'], fallback: 0),
      countIzin: _toInt(d['countIzin'], fallback: 0),
      countAlpa: _toInt(d['countAlpa'], fallback: 0),
    );
  }

  Schedule toSchedule({bool isEnabled = true}) {
    return Schedule(
      id: scheduleId,
      classId: classId,
      className: className,
      courseCode: courseCode,
      courseName: courseName,
      day: dayName,
      dayIndex: dayIndexNormalized,
      startTime: startTime,
      endTime: endTime,
      startMinute: startMinute,
      endMinute: endMinute,
      isEnabled: isEnabled,
      lecturerId: lecturerId,
      lecturerName: lecturerName,
      createdAt: openedAt,
      room: null,
      location: null,
    );
  }
}
