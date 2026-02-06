import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/schedule.dart';
import '../models/session.dart';

class SessionService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // =========================================================
  // Helpers (safe parsing)
  // =========================================================
  String _toStr(dynamic v, {String fallback = ''}) {
    if (v == null) return fallback;
    return v.toString();
  }

  int _toInt(dynamic v, {int fallback = 0}) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  bool _toBool(dynamic v, {bool fallback = false}) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.toLowerCase().trim();
      if (s == 'true' || s == '1' || s == 'yes') return true;
      if (s == 'false' || s == '0' || s == 'no') return false;
    }
    return fallback;
  }

  DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  String _randomSecret({int len = 24}) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final r = Random.secure();
    return List.generate(len, (_) => chars[r.nextInt(chars.length)]).join();
  }

  int _nowMinute(DateTime dt) => dt.hour * 60 + dt.minute;

  bool _sameDayLocal(DateTime a, DateTime b) {
    final aa = a.toLocal();
    final bb = b.toLocal();
    return aa.year == bb.year && aa.month == bb.month && aa.day == bb.day;
  }

  // =========================================================
  // Day match
  // =========================================================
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

  bool _isNowWithinScheduleWindow(
    Schedule schedule,
    DateTime now, {
    int allowBeforeMinutes = 0,
    int allowAfterMinutes = 0,
    bool enforceDayMatch = true,
  }) {
    if (enforceDayMatch && !_dayMatchesSchedule(schedule.dayIndex, now)) {
      return false;
    }
    final m = _nowMinute(now);
    final start = schedule.startMinute - allowBeforeMinutes;
    final end = schedule.endMinute + allowAfterMinutes;
    return m >= start && m <= end;
  }

  DocumentReference<Map<String, dynamic>> _sessionRef({
    required String scheduleId,
    required String sessionId,
  }) {
    return _db
        .collection('schedules')
        .doc(scheduleId)
        .collection('sessions')
        .doc(sessionId);
  }

  DocumentReference<Map<String, dynamic>> _attendanceRef({
    required String scheduleId,
    required String sessionId,
    required String uid,
  }) {
    return _db
        .collection('schedules')
        .doc(scheduleId)
        .collection('sessions')
        .doc(sessionId)
        .collection('attendance')
        .doc(uid);
  }

  // =========================================================
  // ✅ COUNT ONLY MAHASISWA in class
  // =========================================================
  Future<int> _countMahasiswaInClass(String classId) async {
    final cid = classId.trim();
    if (cid.isEmpty) return 0;

    final col = _db.collection('classes').doc(cid).collection('members').where(
          'role',
          isEqualTo: 'mahasiswa',
        );

    try {
      final agg = await col.count().get();
      return agg.count ?? 0;
    } catch (_) {
      final snap = await col.get();
      return snap.size;
    }
  }

  // =========================================================
  // DOSEN - STREAM OPEN SESSIONS
  // =========================================================
  Stream<QuerySnapshot<Map<String, dynamic>>> streamOpenSessionsForLecturer(
    String lecturerId,
  ) {
    final lid = lecturerId.trim();
    if (lid.isEmpty) return const Stream.empty();

    return _db
        .collectionGroup('sessions')
        .where('lecturerId', isEqualTo: lid)
        .where('isOpen', isEqualTo: true)
        .orderBy('openedAt', descending: true)
        .snapshots();
  }

  // =========================================================
  // ✅ REKAP - CLOSED SESSIONS in DATE RANGE (for dosen recap)
  // Filter utama pakai closedAt (lebih akurat untuk rekap)
  // =========================================================
  Stream<List<Session>> streamClosedSessionsForLecturerInRange({
    required String lecturerId,
    required DateTime start,
    required DateTime end,
  }) {
    final lid = lecturerId.trim();
    if (lid.isEmpty) return const Stream.empty();

    final startDt = DateTime(start.year, start.month, start.day, 0, 0, 0);
    final endDt = DateTime(end.year, end.month, end.day, 23, 59, 59, 999);

    final q = _db
        .collectionGroup('sessions')
        .where('lecturerId', isEqualTo: lid)
        .where('isOpen', isEqualTo: false)
        .where('closedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDt))
        .where('closedAt', isLessThanOrEqualTo: Timestamp.fromDate(endDt))
        .orderBy('closedAt', descending: true);

    return q.snapshots().map((snap) {
      final out = <Session>[];
      for (final d in snap.docs) {
        try {
          out.add(Session.fromDoc(d));
        } catch (_) {}
      }
      return out;
    });
  }

  Future<List<Session>> fetchClosedSessionsForLecturerInRange({
    required String lecturerId,
    required DateTime start,
    required DateTime end,
  }) async {
    final lid = lecturerId.trim();
    if (lid.isEmpty) return const [];

    final startDt = DateTime(start.year, start.month, start.day, 0, 0, 0);
    final endDt = DateTime(end.year, end.month, end.day, 23, 59, 59, 999);

    final q = await _db
        .collectionGroup('sessions')
        .where('lecturerId', isEqualTo: lid)
        .where('isOpen', isEqualTo: false)
        .where('closedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDt))
        .where('closedAt', isLessThanOrEqualTo: Timestamp.fromDate(endDt))
        .orderBy('closedAt', descending: true)
        .get();

    return q.docs.map((d) => Session.fromDoc(d)).toList();
  }

  // =========================================================
  // GETTERS
  // =========================================================
  Future<Session> getSession({
    required String scheduleId,
    required String sessionId,
  }) async {
    final sid = scheduleId.trim();
    final sessId = sessionId.trim();
    if (sid.isEmpty || sessId.isEmpty) {
      throw Exception('Data sesi tidak valid.');
    }

    final snap = await _sessionRef(scheduleId: sid, sessionId: sessId).get();
    if (!snap.exists) throw Exception('Sesi tidak ditemukan.');
    return Session.fromDoc(snap);
  }

  /// Cari session OPEN (untuk scan/izin)
  Future<String?> findOpenSessionId(
    String scheduleId, {
    String? lecturerId,
  }) async {
    final sid = scheduleId.trim();
    if (sid.isEmpty) return null;

    Query<Map<String, dynamic>> base = _db
        .collection('schedules')
        .doc(sid)
        .collection('sessions')
        .where('isOpen', isEqualTo: true);

    final lid = (lecturerId ?? '').trim();
    if (lid.isNotEmpty) {
      base = base.where('lecturerId', isEqualTo: lid);
    }

    try {
      final res =
          await base.orderBy('openedAt', descending: true).limit(1).get();
      if (res.docs.isEmpty) return null;
      return res.docs.first.id;
    } on FirebaseException catch (e) {
      if (e.code != 'failed-precondition' && e.code != 'permission-denied') {
        rethrow;
      }

      final res = await base.limit(10).get();
      if (res.docs.isEmpty) return null;

      res.docs.sort((a, b) {
        final ad = a.data();
        final bd = b.data();
        final at = _toDate(ad['openedAt']) ??
            _toDate(ad['createdAt']) ??
            _toDate(ad['updatedAt']) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bt = _toDate(bd['openedAt']) ??
            _toDate(bd['createdAt']) ??
            _toDate(bd['updatedAt']) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return bt.compareTo(at);
      });

      return res.docs.first.id;
    }
  }

  Future<String?> getOpenSessionForSchedule(
    String scheduleId, {
    String? lecturerId,
  }) {
    return findOpenSessionId(scheduleId, lecturerId: lecturerId);
  }

  Future<Session?> getOpenSessionModelForSchedule(
    String scheduleId, {
    String? lecturerId,
  }) async {
    final id = await findOpenSessionId(scheduleId, lecturerId: lecturerId);
    if (id == null) return null;
    return getSession(scheduleId: scheduleId, sessionId: id);
  }

  Future<String?> findLatestSessionId(
    String scheduleId, {
    String? lecturerId,
  }) async {
    final sid = scheduleId.trim();
    if (sid.isEmpty) return null;

    Query<Map<String, dynamic>> q =
        _db.collection('schedules').doc(sid).collection('sessions');

    final lid = (lecturerId ?? '').trim();
    if (lid.isNotEmpty) {
      q = q.where('lecturerId', isEqualTo: lid);
    }

    final res = await q.orderBy('openedAt', descending: true).limit(1).get();
    if (res.docs.isEmpty) return null;
    return res.docs.first.id;
  }

  Future<Session?> getLatestSessionModelForSchedule(
    String scheduleId, {
    String? lecturerId,
  }) async {
    final id = await findLatestSessionId(scheduleId, lecturerId: lecturerId);
    if (id == null) return null;
    return getSession(scheduleId: scheduleId, sessionId: id);
  }

  // =========================================================
  // ✅ Helper: cek status attendance user pada sesi
  // =========================================================
  Future<String?> getMyAttendanceStatus({
    required String scheduleId,
    required String sessionId,
    required String uid,
  }) async {
    final sid = scheduleId.trim();
    final sessId = sessionId.trim();
    final u = uid.trim();
    if (sid.isEmpty || sessId.isEmpty || u.isEmpty) return null;

    final snap = await _attendanceRef(
      scheduleId: sid,
      sessionId: sessId,
      uid: u,
    ).get();

    if (!snap.exists) return null;
    final data = snap.data() ?? {};
    final st = _toStr(data['status']).toLowerCase().trim();
    return st.isEmpty ? null : st;
  }

  // =========================================================
  // DOSEN - OPEN / CLOSE
  // =========================================================
  Future<DocumentReference<Map<String, dynamic>>> openSession({
    required Schedule schedule,
    required String lecturerId,
    required String lecturerName,
    int lateAfterMinutes = 10,
    int allowBeforeMinutes = 0,
    int allowAfterMinutes = 0,
    bool enforceDayMatch = true,
  }) async {
    final scheduleId = schedule.id.trim();

    final authUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (authUid.isEmpty) throw Exception('Kamu belum login.');

    final lid = authUid;
    final lName = lecturerName.trim().isEmpty ? 'Dosen' : lecturerName.trim();

    if (scheduleId.isEmpty) throw Exception('Data jadwal tidak valid.');

    final now = DateTime.now();

    final ok = _isNowWithinScheduleWindow(
      schedule,
      now,
      allowBeforeMinutes: allowBeforeMinutes,
      allowAfterMinutes: allowAfterMinutes,
      enforceDayMatch: enforceDayMatch,
    );
    if (!ok) {
      throw Exception('Belum masuk jam presensi untuk jadwal ini.');
    }

    final existingOpenId = await findOpenSessionId(scheduleId, lecturerId: lid);
    if (existingOpenId != null) {
      return _sessionRef(scheduleId: scheduleId, sessionId: existingOpenId);
    }

    final latest = await getLatestSessionModelForSchedule(
      scheduleId,
      lecturerId: lid,
    );

    if (latest != null && _sameDayLocal(latest.openedAt, now)) {
      throw Exception(
        'Sesi untuk mata kuliah ini sudah dibuka hari ini.\n'
        'Silakan cek menu Rekap untuk melihat presensi mahasiswa.',
      );
    }

    final endAt = DateTime(
      now.year,
      now.month,
      now.day,
      schedule.endMinute ~/ 60,
      schedule.endMinute % 60,
    );

    final ref = _db
        .collection('schedules')
        .doc(scheduleId)
        .collection('sessions')
        .doc();

    final qrSecret = _randomSecret();

    await ref.set({
      'scheduleId': scheduleId,
      'sessionId': ref.id,
      'lecturerId': lid,
      'lecturerName': lName,
      'courseName': schedule.courseName,
      'courseCode': schedule.courseCode,
      'className': schedule.className,
      'classId': schedule.classId,
      'dayIndex': schedule.dayIndex,
      'day': schedule.day,
      'startMinute': schedule.startMinute,
      'endMinute': schedule.endMinute,
      'qrSecret': qrSecret,
      'isOpen': true,
      'status': 'open',
      'lateAfterMinutes': lateAfterMinutes,
      'openedAt': Timestamp.fromDate(now),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'endAt': Timestamp.fromDate(endAt),
      'autoCloseAt': Timestamp.fromDate(endAt),
      'countHadir': 0,
      'countTerlambat': 0,
      'countIzin': 0,
      // ✅ konsisten pakai countAlpha (dan juga countAlpa untuk compat)
      'countAlpha': 0,
      'countAlpa': 0,
    });

    return ref;
  }

  /// ✅ FINAL: Alpha = jumlah MAHASISWA - (Hadir + Terlambat + Izin)
  /// - karena collection members ada dosen juga, WAJIB filter role mahasiswa
  /// - pakai counter field (lebih cepat & konsisten)
  Future<void> closeSession({
    required String scheduleId,
    required String sessionId,
  }) async {
    final sid = scheduleId.trim();
    final sessId = sessionId.trim();
    if (sid.isEmpty || sessId.isEmpty) return;

    final ref = _sessionRef(scheduleId: sid, sessionId: sessId);
    final sessSnap = await ref.get();
    if (!sessSnap.exists) return;

    final s = sessSnap.data() ?? <String, dynamic>{};
    final classId = _toStr(s['classId']).trim();

    // ambil counter dari session
    final countHadir = _toInt(s['countHadir']);
    final countTerlambat = _toInt(s['countTerlambat']);
    final countIzin = _toInt(s['countIzin']);

    // hitung mahasiswa (role == mahasiswa)
    final totalMahasiswa =
        classId.isEmpty ? 0 : await _countMahasiswaInClass(classId);

    var alpha = totalMahasiswa - (countHadir + countTerlambat + countIzin);
    if (alpha < 0) alpha = 0;

    await ref.update({
      'isOpen': false,
      'status': 'closed',
      'closedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),

      // ✅ pakai 2 field biar page lama juga aman
      'countAlpha': alpha,
      'countAlpa': alpha,

      // optional debug
      'countMemberMahasiswa': totalMahasiswa,
    });
  }

  /// ✅ auto close juga panggil closeSession biar alpha benar
  Future<int> autoCloseExpiredOpenSessions({
    required String lecturerId,
  }) async {
    final lid = lecturerId.trim();
    if (lid.isEmpty) return 0;

    final now = DateTime.now();

    final q = await _db
        .collectionGroup('sessions')
        .where('lecturerId', isEqualTo: lid)
        .where('isOpen', isEqualTo: true)
        .get();

    int closed = 0;

    for (final doc in q.docs) {
      final data = doc.data();
      final ts = (data['autoCloseAt'] ?? data['endAt']);
      final endAt = _toDate(ts);
      if (endAt == null) continue;

      if (endAt.isBefore(now)) {
        final sessionId = doc.id;
        final scheduleId = doc.reference.parent.parent?.id ?? '';

        if (scheduleId.isEmpty) {
          await doc.reference.update({
            'isOpen': false,
            'status': 'closed',
            'closedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
            'closedBy': 'auto',
          });
          closed++;
          continue;
        }

        await closeSession(scheduleId: scheduleId, sessionId: sessionId);
        await doc.reference.update({'closedBy': 'auto'});
        closed++;
      }
    }

    return closed;
  }

  // =========================================================
  // ✅ MAHASISWA - SCAN (HANYA SEKALI)
  // =========================================================
  Future<String> submitScanAttendance({
    required String scheduleId,
    required String sessionId,
    required String uid,
    required String name,
    required String nim,
    String method = 'qr',
  }) async {
    final sid = scheduleId.trim();
    final sessId = sessionId.trim();
    final u = uid.trim();

    if (sid.isEmpty || sessId.isEmpty) throw Exception('QR tidak valid.');
    if (u.isEmpty) throw Exception('Akun tidak valid.');

    final sessionRef = _sessionRef(scheduleId: sid, sessionId: sessId);
    final attRef = _attendanceRef(scheduleId: sid, sessionId: sessId, uid: u);

    final sessionSnap = await sessionRef.get();
    if (!sessionSnap.exists) throw Exception('Sesi tidak ditemukan.');
    final s = sessionSnap.data() ?? <String, dynamic>{};

    final isOpen = _toBool(s['isOpen'], fallback: false) ||
        (_toStr(s['status']).toLowerCase() == 'open');
    if (!isOpen) throw Exception('Sesi sudah ditutup.');

    final classId = _toStr(s['classId']).trim();
    if (classId.isEmpty) throw Exception('Data kelas tidak valid.');

    final mem = await _db
        .collection('classes')
        .doc(classId)
        .collection('members')
        .doc(u)
        .get();
    if (!mem.exists) throw Exception('Kamu tidak terdaftar di kelas ini.');

    final endAt = _toDate(s['autoCloseAt'] ?? s['endAt']);
    if (endAt != null && endAt.isBefore(DateTime.now())) {
      throw Exception('Sesi sudah berakhir.');
    }

    final lecturerId = _toStr(s['lecturerId']);
    final lecturerName = _toStr(s['lecturerName']);
    final courseName = _toStr(s['courseName']);
    final courseCode = _toStr(s['courseCode']);
    final className = _toStr(s['className']);
    final dayIndex = _toInt(s['dayIndex']);
    final startMinute = _toInt(s['startMinute']);
    final endMinute = _toInt(s['endMinute']);
    final lateAfter = _toInt(s['lateAfterMinutes'], fallback: 10);

    final openedAt = _toDate(s['openedAt']) ?? DateTime.now();
    final diffMin = DateTime.now().difference(openedAt).inMinutes;
    final status = (diffMin <= lateAfter) ? 'hadir' : 'terlambat';

    return _db.runTransaction((tx) async {
      final attSnap = await tx.get(attRef);

      if (attSnap.exists) {
        final prev = attSnap.data() ?? <String, dynamic>{};
        final prevStatus = _toStr(prev['status']).toLowerCase().trim();
        final label =
            prevStatus.isEmpty ? 'presensi' : prevStatus.toUpperCase();
        throw Exception('Kamu sudah $label pada sesi ini.');
      }

      tx.set(attRef, {
        'uid': u,
        'name': name,
        'nim': nim,
        'classId': classId,
        'scheduleId': sid,
        'sessionId': sessId,
        'courseName': courseName,
        'courseCode': courseCode,
        'className': className,
        'lecturerId': lecturerId,
        'lecturerName': lecturerName,
        'dayIndex': dayIndex,
        'startMinute': startMinute,
        'endMinute': endMinute,
        'status': status,
        'method': method,
        'eventAt': FieldValue.serverTimestamp(),
        'scannedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'scanCount': 1,
      });

      final incHadir = (status == 'hadir') ? 1 : 0;
      final incTerlambat = (status == 'terlambat') ? 1 : 0;

      tx.set(
        sessionRef,
        {
          'countHadir': FieldValue.increment(incHadir),
          'countTerlambat': FieldValue.increment(incTerlambat),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      return status;
    });
  }

  // =========================================================
  // ✅ MAHASISWA - IZIN LANGSUNG (TANPA PENDING)
  // =========================================================
  Future<void> submitIzin({
    required String scheduleId,
    required String sessionId,
    required String uid,
    required String name,
    required String nim,
    required String reason,
    String method = 'izin',
    String? photoBase64,
    String? photoFormat,
  }) async {
    final sid = scheduleId.trim();
    final sessId = sessionId.trim();
    final u = uid.trim();
    final rs = reason.trim();

    if (sid.isEmpty || sessId.isEmpty) {
      throw Exception('Data sesi tidak valid.');
    }
    if (u.isEmpty) throw Exception('Akun tidak valid.');
    if (rs.length < 5) throw Exception('Alasan izin minimal 5 karakter.');

    final sessionRef = _sessionRef(scheduleId: sid, sessionId: sessId);
    final attRef = _attendanceRef(scheduleId: sid, sessionId: sessId, uid: u);

    final sessionSnap = await sessionRef.get();
    if (!sessionSnap.exists) throw Exception('Sesi tidak ditemukan.');
    final s = sessionSnap.data() ?? <String, dynamic>{};

    final isOpen = _toBool(s['isOpen'], fallback: false) ||
        (_toStr(s['status']).toLowerCase() == 'open');
    if (!isOpen) {
      throw Exception('Sesi presensi belum dibuka atau sudah ditutup.');
    }

    final endAt = _toDate(s['autoCloseAt'] ?? s['endAt']);
    if (endAt != null && endAt.isBefore(DateTime.now())) {
      throw Exception('Sesi sudah berakhir.');
    }

    final classId = _toStr(s['classId']).trim();
    if (classId.isEmpty) throw Exception('Data kelas tidak valid.');

    final mem = await _db
        .collection('classes')
        .doc(classId)
        .collection('members')
        .doc(u)
        .get();
    if (!mem.exists) throw Exception('Kamu tidak terdaftar di kelas ini.');

    final lecturerId = _toStr(s['lecturerId']);
    final lecturerName = _toStr(s['lecturerName']);
    final courseName = _toStr(s['courseName']);
    final courseCode = _toStr(s['courseCode']);
    final className = _toStr(s['className']);
    final dayIndex = _toInt(s['dayIndex']);
    final startMinute = _toInt(s['startMinute']);
    final endMinute = _toInt(s['endMinute']);

    final pb = (photoBase64 ?? '').trim();
    final pf = (photoFormat ?? '').trim();

    await _db.runTransaction((tx) async {
      final attSnap = await tx.get(attRef);

      if (attSnap.exists) {
        final prev = attSnap.data() ?? <String, dynamic>{};
        final prevStatus = _toStr(prev['status']).toLowerCase().trim();
        final label =
            prevStatus.isEmpty ? 'presensi' : prevStatus.toUpperCase();
        throw Exception('Izin ditolak. Kamu sudah $label pada sesi ini.');
      }

      final payload = <String, dynamic>{
        'uid': u,
        'name': name,
        'nim': nim,
        'classId': classId,
        'scheduleId': sid,
        'sessionId': sessId,
        'courseName': courseName,
        'courseCode': courseCode,
        'className': className,
        'lecturerId': lecturerId,
        'lecturerName': lecturerName,
        'dayIndex': dayIndex,
        'startMinute': startMinute,
        'endMinute': endMinute,
        'status': 'izin',
        'method': method,
        'reason': rs,
        'izinAt': FieldValue.serverTimestamp(),
        'eventAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'scanCount': 0,
      };

      if (pb.isNotEmpty) payload['photoBase64'] = pb;
      if (pf.isNotEmpty) payload['photoFormat'] = pf;

      tx.set(attRef, payload);

      tx.set(
        sessionRef,
        {
          'countIzin': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }

  // BACKWARD COMPAT
  Future<void> submitIzinRequest({
    required String scheduleId,
    required String sessionId,
    required String uid,
    required String name,
    required String nim,
    required String reason,
    String? photoBase64,
    String? photoFormat,
  }) {
    return submitIzin(
      scheduleId: scheduleId,
      sessionId: sessionId,
      uid: uid,
      name: name,
      nim: nim,
      reason: reason,
      photoBase64: photoBase64,
      photoFormat: photoFormat,
    );
  }
}
