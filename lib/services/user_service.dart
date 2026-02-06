import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

class UserService {
  final _db = FirebaseFirestore.instance;

  Future<AppUser> getUser(String uid) async {
    final snap = await _db.collection('users').doc(uid).get();
    final data = snap.data();
    if (data == null) {
      throw Exception('User doc tidak ditemukan di users/$uid');
    }
    return AppUser.fromMap(uid, data);
  }

  /// ✅ Aman: selalu cek keanggotaan untuk user yang sedang login.
  /// Sesuai rules: /classes/{classId}/members/{uid} allow get hanya utk uid sendiri.
  Future<bool> isCurrentUserMemberOfClass({
    required String classId,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isEmpty) return false;

    try {
      final doc = await _db
          .collection('classes')
          .doc(classId.trim())
          .collection('members')
          .doc(uid)
          .get();

      return doc.exists;
    } on FirebaseException catch (e) {
      // Kalau rules menolak (permission-denied), anggap bukan member.
      if (e.code == 'permission-denied') return false;
      rethrow;
    }
  }

  /// ✅ Kalau kamu tetap mau versi lama (pakai uid), pastikan uid == auth.uid.
  Future<bool> isMemberOfClass({
    required String classId,
    required String uid,
  }) async {
    final authUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (authUid.isEmpty) return false;

    // penting: cegah cek uid orang lain -> pasti permission denied di rules kamu
    if (uid.trim() != authUid) return false;

    try {
      final doc = await _db
          .collection('classes')
          .doc(classId.trim())
          .collection('members')
          .doc(authUid)
          .get();
      return doc.exists;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return false;
      rethrow;
    }
  }
}
