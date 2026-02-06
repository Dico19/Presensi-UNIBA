class AppUser {
  final String uid;
  final String name;
  final String role; // admin | dosen | mahasiswa
  final String? nim; // mahasiswa
  final String? nidn; // dosen
  final String? classId; // ✅ NEW: relasi ke kelas

  AppUser({
    required this.uid,
    required this.name,
    required this.role,
    this.nim,
    this.nidn,
    this.classId,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      name: (data['name'] ?? '').toString(),
      role: (data['role'] ?? '').toString(),
      nim: data['nim']?.toString(),
      nidn: data['nidn']?.toString(),
      classId: data['classId']?.toString(), // ✅ NEW
    );
  }
}
