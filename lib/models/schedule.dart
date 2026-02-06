import 'package:cloud_firestore/cloud_firestore.dart';

class Schedule {
  final String id;

  /// WAJIB: kalau kosong bakal bikin student gak bisa read session (rules pakai classId)
  final String classId;
  final String className;

  final String courseCode;
  final String courseName;

  final String day; // "Senin"
  final int dayIndex; // ✅ normalized 1..7

  final String startTime; // "14:30"
  final String endTime; // "16:00"

  /// total menit (contoh 14:30 => 870)
  final int startMinute;
  final int endMinute;

  final bool isEnabled;

  final String lecturerId;
  final String lecturerName;

  final String? room;
  final String? location;

  final DateTime? createdAt;

  const Schedule({
    required this.id,
    required this.classId,
    required this.className,
    required this.courseCode,
    required this.courseName,
    required this.day,
    required this.dayIndex,
    required this.startTime,
    required this.endTime,
    required this.startMinute,
    required this.endMinute,
    required this.isEnabled,
    required this.lecturerId,
    required this.lecturerName,
    required this.createdAt,
    this.room,
    this.location,
  });

  // =========================================================
  // ✅ GETTER KOMPATIBILITAS (biar file lama gak error)
  // =========================================================
  int get startHour => startMinute ~/ 60;
  int get endHour => endMinute ~/ 60;

  int get startMinuteOfHour => startMinute % 60;
  int get endMinuteOfHour => endMinute % 60;

  // =========================================================
  // Helpers parsing / normalisasi
  // =========================================================

  static String _toStr(dynamic v, {String fallback = ''}) {
    if (v == null) return fallback;
    final s = v.toString().trim();
    return s.isEmpty ? fallback : s;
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

  static DateTime? _toDate(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  /// parse "HH:mm" → total menit
  static int _minuteFromHHmm(String hhmm, {int fallback = 0}) {
    final s = hhmm.trim();
    final parts = s.split(':');
    if (parts.length != 2) return fallback;

    final h = int.tryParse(parts[0]) ?? -1;
    final m = int.tryParse(parts[1]) ?? -1;

    if (h < 0 || h > 23 || m < 0 || m > 59) return fallback;
    return h * 60 + m;
  }

  /// normalize dayIndex to 1..7 (DateTime.weekday)
  static int _normalizeDayIndex(int idx) {
    if (idx >= 1 && idx <= 7) return idx; // already ok
    if (idx >= 0 && idx <= 6) return idx + 1; // maybe 0..6
    return DateTime.now().weekday; // safe fallback
  }

  static const Map<String, int> _dayNameToIndex = {
    'senin': 1,
    'selasa': 2,
    'rabu': 3,
    'kamis': 4,
    'jumat': 5,
    'sabtu': 6,
    'minggu': 7,
  };

  static int _dayIndexFromName(String dayName, {int fallback = 0}) {
    final k = dayName.trim().toLowerCase();
    return _dayNameToIndex[k] ?? fallback;
  }

  // =========================================================
  // Factory
  // =========================================================
  factory Schedule.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? <String, dynamic>{};

    final classId = _toStr(m['classId']);
    final className = _toStr(m['className']);
    final courseCode = _toStr(m['courseCode']);
    final courseName = _toStr(m['courseName']);

    final day = _toStr(m['day'], fallback: '-');
    final rawDayIndex = _toInt(m['dayIndex'], fallback: 0);

    // ✅ kalau dayIndex kosong, coba ambil dari nama hari
    final fromName = _dayIndexFromName(day, fallback: 0);
    final dayIndex =
        _normalizeDayIndex(rawDayIndex != 0 ? rawDayIndex : fromName);

    final startTime = _toStr(m['startTime'], fallback: '00:00');
    final endTime = _toStr(m['endTime'], fallback: '00:00');

    // ✅ lebih aman: kalau key ada, pakai key tsb (meski nilainya 0)
    final hasStartMinute = m.containsKey('startMinute');
    final hasEndMinute = m.containsKey('endMinute');

    final startMinute = hasStartMinute
        ? _toInt(m['startMinute'], fallback: _minuteFromHHmm(startTime))
        : _minuteFromHHmm(startTime, fallback: 0);

    final endMinute = hasEndMinute
        ? _toInt(m['endMinute'], fallback: _minuteFromHHmm(endTime))
        : _minuteFromHHmm(endTime, fallback: 0);

    final lecturerId = _toStr(m['lecturerId']);
    final lecturerName = _toStr(m['lecturerName'], fallback: 'Dosen');

    final roomStr = _toStr(m['room'], fallback: '');
    final locStr = _toStr(m['location'], fallback: '');

    return Schedule(
      id: doc.id,
      classId: classId,
      className: className,
      courseCode: courseCode,
      courseName: courseName,
      day: day,
      dayIndex: dayIndex,
      startTime: startTime,
      endTime: endTime,
      startMinute: startMinute,
      endMinute: endMinute,
      isEnabled: _toBool(m['isEnabled'], fallback: true),
      lecturerId: lecturerId,
      lecturerName: lecturerName,
      room: roomStr.isEmpty ? null : roomStr,
      location: locStr.isEmpty ? null : locStr,
      createdAt: _toDate(m['createdAt']),
    );
  }
}
