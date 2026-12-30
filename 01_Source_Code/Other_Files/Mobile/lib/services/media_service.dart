import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../models/demo_models.dart';

class MediaService {
  static final ImagePicker _picker = ImagePicker();
  static const _uuid = Uuid();

  static String _safeFilename(String rawName, String mimeType) {
    final lower = rawName.toLowerCase();
    if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp')) {
      return rawName;
    }
    if (mimeType.contains('png')) return 'evidence.png';
    if (mimeType.contains('webp')) return 'evidence.webp';
    return 'evidence.jpg';
  }

  static String _safeMime(XFile file) {
    final raw = (file.mimeType ?? '').toLowerCase();
    if (raw == 'image/png' || raw == 'image/webp' || raw == 'image/jpeg') {
      return raw;
    }
    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  static Future<AttachedPhoto?> _toAttachedPhoto(XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    final mime = _safeMime(file);
    return AttachedPhoto(
      id: _uuid.v4(),
      name: _safeFilename(file.name, mime),
      bytes: bytes,
      mimeType: mime,
    );
  }

  static Future<List<AttachedPhoto>> pickMultipleImages() async {
    final files = await _picker.pickMultiImage(
      imageQuality: 78,
      maxWidth: 1280,
      maxHeight: 1280,
    );
    final photos = <AttachedPhoto>[];
    for (final file in files) {
      final photo = await _toAttachedPhoto(file);
      if (photo != null) photos.add(photo);
    }
    return photos;
  }

  static Future<AttachedPhoto?> captureFromCamera() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 78,
      maxWidth: 1280,
      maxHeight: 1280,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (file == null) return null;
    return _toAttachedPhoto(file);
  }

  /// Recovers captured image(s) if Android killed and recreated MainActivity
  /// while the external Camera or Gallery activity was open.
  static Future<List<AttachedPhoto>> retrieveLostPhotos() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const [];
    }
    try {
      final response = await _picker.retrieveLostData();
      if (response.isEmpty || response.files == null) return const [];
      final photos = <AttachedPhoto>[];
      for (final file in response.files!) {
        final photo = await _toAttachedPhoto(file);
        if (photo != null) photos.add(photo);
      }
      return photos;
    } catch (_) {
      return const [];
    }
  }
}
