import 'package:cloud_firestore/cloud_firestore.dart';

class Attendance {
  final String uid;
  final String name;
  final String nim;
  final String status;
  final DateTime? scannedAt;
  final String? note;

  Attendance({
    required this.uid,
    required this.name,
    required this.nim,
    required this.status,
    this.scannedAt,
    this.note,
  });

  factory Attendance.fromMap(String uid, Map<String, dynamic> d) {
    DateTime? toDt(dynamic v) => v is Timestamp ? v.toDate() : null;
    return Attendance(
      uid: uid,
      name: (d['name'] ?? '').toString(),
      nim: (d['nim'] ?? '').toString(),
      status: (d['status'] ?? '').toString(),
      scannedAt: toDt(d['scannedAt']),
      note: d['note']?.toString(),
    );
  }
}
