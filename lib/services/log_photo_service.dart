import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analytics.dart';

/// One optional photo for anything you log ("nut:nut_cashew",
/// "mix:mix_mojito"), kept on this device only.
abstract final class LogPhotoService {
  static const _prefix = 'log_photo_v1_';
  static const _indexKey = 'log_photo_refs_v1';
  static final changes = ValueNotifier<int>(0);
  static final Map<String, Uint8List> _cache = {};

  @visibleForTesting
  static void resetCache() => _cache.clear();

  /// Every reference that has a photo.
  static Future<Set<String>> references() async =>
      ((await SharedPreferences.getInstance()).getStringList(_indexKey) ??
              const [])
          .toSet();

  /// The photo if it is already loaded, without waiting.
  static Uint8List? cached(String reference) => _cache[reference];

  static Future<Uint8List?> photo(String reference) async {
    final cached = _cache[reference];
    if (cached != null) return cached;
    final raw = (await SharedPreferences.getInstance()).getString(
      '$_prefix$reference',
    );
    if (raw == null) return null;
    try {
      return _cache[reference] = base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setPhoto(String reference, Uint8List bytes) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      '$_prefix$reference',
      base64Encode(bytes),
    );
    if (!saved) throw StateError('Could not save the photo');
    _cache[reference] = bytes;
    final refs = await references();
    if (refs.add(reference)) {
      await prefs.setStringList(_indexKey, refs.toList()..sort());
    }
    changes.value++;
    Analytics.photoAdded(reference).ignore();
  }

  static Future<void> remove(String reference) async {
    final prefs = await SharedPreferences.getInstance();
    _cache.remove(reference);
    await prefs.remove('$_prefix$reference');
    final refs = await references();
    if (refs.remove(reference)) {
      await prefs.setStringList(_indexKey, refs.toList()..sort());
      changes.value++;
    }
  }
}
