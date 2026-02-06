import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/schedule.dart';

/// ScheduleService
/// - Query dosen WAJIB pakai filter lecturerId (biar lolos Firestore Rules kamu)
/// - Mahasiswa query pakai classId (Rules: member kelas)
class ScheduleService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('schedules');

  bool _enabledOrMissing(Map<String, dynamic> data) {
    // dokumen lama belum punya isEnabled -> anggap enabled
    final v = data['isEnabled'];
    if (v == null) return true;
    return v == true;
  }

  List<Schedule> _sort(List<Schedule> list) {
    list.sort((a, b) {
      final d = a.dayIndex.compareTo(b.dayIndex);
      if (d != 0) return d;
      return a.startMinute.compareTo(b.startMinute);
    });
    return list;
  }

  // =========================================================
  // MAHASISWA
  // =========================================================

  /// (MAHASISWA) Ambil jadwal berdasarkan classId (Future)
  Future<List<Schedule>> fetchSchedulesForClass(String classId) async {
    if (classId.trim().isEmpty) return [];

    final q = await _col.where('classId', isEqualTo: classId).get();

    final schedules = q.docs
        .where((doc) => _enabledOrMissing(doc.data()))
        .map((doc) => Schedule.fromDoc(doc))
        .toList();

    return _sort(schedules);
  }

  /// Alias kompatibel (kalau file lain manggil ini)
  Future<List<Schedule>> fetchSchedulesForClassId(String classId) =>
      fetchSchedulesForClass(classId);

  /// (MAHASISWA) Stream jadwal berdasarkan classId
  Stream<List<Schedule>> streamSchedulesForClass(String classId) {
    if (classId.trim().isEmpty) return Stream.value(const []);

    return _col.where('classId', isEqualTo: classId).snapshots().map((q) {
      final schedules = q.docs
          .where((doc) => _enabledOrMissing(doc.data()))
          .map((doc) => Schedule.fromDoc(doc))
          .toList();
      return _sort(schedules);
    });
  }

  // =========================================================
  // DOSEN (WAJIB FILTER lecturerId)
  // =========================================================

  /// (DOSEN) Stream semua jadwal milik dosen
  Stream<List<Schedule>> streamAllSchedulesForLecturer(String lecturerId) {
    if (lecturerId.trim().isEmpty) return Stream.value(const []);

    return _col.where('lecturerId', isEqualTo: lecturerId).snapshots().map((q) {
      final schedules = q.docs
          .where((doc) => _enabledOrMissing(doc.data()))
          .map((doc) => Schedule.fromDoc(doc))
          .toList();
      return _sort(schedules);
    });
  }

  /// (DOSEN) Stream jadwal dosen per hari (tab Senin..Minggu)
  /// WAJIB: where lecturerId (biar lolos rules)
  Stream<List<Schedule>> streamSchedulesForLecturerDay({
    required String lecturerId,
    required int dayIndex,
    bool onlyEnabled = true,
  }) {
    if (lecturerId.trim().isEmpty) return Stream.value(const []);

    Query<Map<String, dynamic>> q = _col
        .where('lecturerId', isEqualTo: lecturerId)
        .where('dayIndex', isEqualTo: dayIndex);

    if (onlyEnabled) {
      q = q.where('isEnabled', isEqualTo: true);
    }

    // Sorting dilakukan di client (tidak perlu orderBy -> minim index)
    return q.snapshots().map((snap) {
      final schedules = snap.docs
          .where((doc) => _enabledOrMissing(doc.data()))
          .map((doc) => Schedule.fromDoc(doc))
          .toList();
      return _sort(schedules);
    });
  }

  /// (DOSEN) Ambil jadwal dosen per hari (Future)
  Future<List<Schedule>> fetchSchedulesForLecturerDay({
    required String lecturerId,
    required int dayIndex,
    bool onlyEnabled = true,
  }) async {
    if (lecturerId.trim().isEmpty) return [];

    Query<Map<String, dynamic>> q = _col
        .where('lecturerId', isEqualTo: lecturerId)
        .where('dayIndex', isEqualTo: dayIndex);

    if (onlyEnabled) {
      q = q.where('isEnabled', isEqualTo: true);
    }

    final snap = await q.get();

    final schedules = snap.docs
        .where((doc) => _enabledOrMissing(doc.data()))
        .map((doc) => Schedule.fromDoc(doc))
        .toList();

    return _sort(schedules);
  }

  /// Alias lama (biar file kamu yang lama tetap aman)
  Stream<List<Schedule>> streamAllSchedulesForLecturerModel(String lecturerId) {
    return streamAllSchedulesForLecturer(lecturerId);
  }
}
