import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where photos the person adds are kept. On phones they are real files in
/// the app's private folder; on the web (no files) they stay in the
/// browser's storage. Either way they never leave the device.
abstract class PhotoBackend {
  const PhotoBackend();
  Future<bool> write(String key, Uint8List bytes);
  Future<Uint8List?> read(String key);
  Future<void> delete(String key);
}

/// Photos as text in app settings: used on the web and in tests.
class PrefsPhotoBackend extends PhotoBackend {
  const PrefsPhotoBackend();

  @override
  Future<bool> write(String key, Uint8List bytes) async =>
      (await SharedPreferences.getInstance()).setString(
        key,
        base64Encode(bytes),
      );

  @override
  Future<Uint8List?> read(String key) async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    if (raw == null) return null;
    try {
      return base64Decode(raw);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> delete(String key) async =>
      (await SharedPreferences.getInstance()).remove(key);
}

/// Photos as files: settings stay small, so the app starts fast.
class FilePhotoBackend extends PhotoBackend {
  final Directory dir;
  FilePhotoBackend(this.dir);

  File _file(String key) => File(
    '${dir.path}${Platform.pathSeparator}'
    '${base64Url.encode(utf8.encode(key)).replaceAll('=', '')}.img',
  );

  @override
  Future<bool> write(String key, Uint8List bytes) async {
    try {
      await dir.create(recursive: true);
      await _file(key).writeAsBytes(bytes, flush: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Uint8List?> read(String key) async {
    final file = _file(key);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> delete(String key) async {
    final file = _file(key);
    if (await file.exists()) await file.delete();
  }
}

abstract final class PhotoStore {
  static PhotoBackend backend = const PrefsPhotoBackend();

  /// Every settings key a photo has been saved under.
  static const prefixes = [
    'log_photo_v1_',
    'my_garden_photo_',
    'trip_photo_',
    'collection_photo_',
    'make_photo_',
  ];

  static bool isPhotoKey(String key) => prefixes.any(key.startsWith);

  static Future<bool> write(String key, Uint8List bytes) =>
      backend.write(key, bytes);
  static Future<Uint8List?> read(String key) => backend.read(key);
  static Future<void> delete(String key) => backend.delete(key);

  /// Moves photos saved in settings by older versions into files, once.
  /// Returns how many moved.
  static Future<int> moveOutOfSettings() async {
    if (backend is PrefsPhotoBackend) return 0;
    final prefs = await SharedPreferences.getInstance();
    var moved = 0;
    for (final key in prefs.getKeys().where(isPhotoKey).toList()) {
      final raw = prefs.getString(key);
      if (raw == null) continue;
      try {
        if (await backend.write(key, base64Decode(raw))) {
          await prefs.remove(key);
          moved++;
        }
      } on FormatException {
        // Leave anything unreadable where it is.
      }
    }
    return moved;
  }
}
