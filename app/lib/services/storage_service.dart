import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  StorageService._();

  static final StorageService instance = StorageService._();

  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _anonymousUser;

  Future<String> uploadProfilePhoto(
    Uint8List data, {
    String? fileExtension,
  }) async {
    final user = await _ensureUser();
    final ext = _sanitizeExtension(fileExtension);
    final ref = _storage
        .ref()
        .child('profiles')
        .child(user.uid)
        .child('profile_${DateTime.now().millisecondsSinceEpoch}.$ext');
    final metadata = SettableMetadata(contentType: _mimeFromExtension(ext));
    final task = await ref.putData(data, metadata);
    return task.ref.getDownloadURL();
  }

  Future<String> uploadMatchPhoto(
    Uint8List data, {
    String? fileExtension,
  }) async {
    final user = await _ensureUser();
    final ext = _sanitizeExtension(fileExtension);
    final ref = _storage
        .ref()
        .child('matches')
        .child(user.uid)
        .child('match_${DateTime.now().millisecondsSinceEpoch}.$ext');
    final metadata = SettableMetadata(contentType: _mimeFromExtension(ext));
    final task = await ref.putData(data, metadata);
    return task.ref.getDownloadURL();
  }

  Future<User> _ensureUser() async {
    final current = _auth.currentUser;
    if (current != null) return current;
    if (_anonymousUser != null) return _anonymousUser!;
    final credential = await _auth.signInAnonymously();
    final user = credential.user;
    if (user == null) {
      throw StateError('No se pudo autenticar para la subida de archivos.');
    }
    _anonymousUser = user;
    return user;
  }

  String _sanitizeExtension(String? ext) {
    if (ext == null || ext.trim().isEmpty) {
      return 'jpg';
    }
    final clean = ext.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    if (clean.isEmpty) {
      return 'jpg';
    }
    switch (clean) {
      case 'jpeg':
      case 'jpg':
        return 'jpg';
      case 'png':
        return 'png';
      case 'gif':
        return 'gif';
      case 'webp':
        return 'webp';
      default:
        return 'jpg';
    }
  }

  String _mimeFromExtension(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }
}
