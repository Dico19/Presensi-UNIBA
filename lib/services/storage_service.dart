import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final _st = FirebaseStorage.instance;

  Future<String> uploadIzinProof({
    required String uid,
    required String sessionId,
    required File file,
  }) async {
    final name = DateTime.now().millisecondsSinceEpoch.toString();
    final ref = _st.ref('izin/$uid/$sessionId/$name.jpg');
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }
}
