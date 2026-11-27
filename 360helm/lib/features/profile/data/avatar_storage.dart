import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/providers/core_providers.dart';

/// Where profile photos are stored. Firebase Storage in the app; the web
/// preview and tests swap in an in-memory version.
abstract interface class AvatarStorage {
  /// Stores the photo and returns its URL.
  Future<String> upload(String uid, Uint8List jpegBytes);
  Future<void> delete(String uid);
}

class FirebaseAvatarStorage implements AvatarStorage {
  FirebaseAvatarStorage(this._storage);
  final FirebaseStorage _storage;

  Reference _ref(String uid) => _storage.ref('users/$uid/avatar.jpg');

  @override
  Future<String> upload(String uid, Uint8List jpegBytes) async {
    // putData works on iOS, Android and web (putFile needs dart:io).
    await _ref(uid).putData(jpegBytes, SettableMetadata(contentType: 'image/jpeg'));
    return _ref(uid).getDownloadURL();
  }

  @override
  Future<void> delete(String uid) async {
    try {
      await _ref(uid).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }
}

final avatarStorageProvider =
    Provider<AvatarStorage>((ref) => FirebaseAvatarStorage(ref.watch(firebaseStorageProvider)));

/// Opens the camera or the gallery and returns a small JPEG (≤ 512 px), or
/// null if the user cancelled. Replaceable in tests.
typedef PhotoPicker = Future<Uint8List?> Function(ImageSource source);

final photoPickerProvider = Provider<PhotoPicker>((ref) => (source) async {
      final x = await ImagePicker().pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.front,
      );
      return x?.readAsBytes();
    });
