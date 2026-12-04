import 'dart:convert';

import 'package:flutter/services.dart';

/// A bundled photo for an item, with its credit line.
typedef ItemPhoto = ({String image, String credit});

/// Bundled photos for items that need one to be recognised (birds,
/// heritage sites), from assets/data/item_photos.json.
abstract final class ItemPhotos {
  static Map<String, ItemPhoto>? _photos;
  static Future<Map<String, ItemPhoto>>? _loading;

  static void resetForTest() {
    _photos = null;
    _loading = null;
  }

  /// The photo if the list is already loaded, without waiting.
  static ItemPhoto? cached(String id) => _photos?[id];

  static Future<ItemPhoto?> photo(String id) async =>
      (await (_loading ??= _load()))[id];

  static Future<Map<String, ItemPhoto>> _load() async {
    try {
      final raw = jsonDecode(
        await rootBundle.loadString('assets/data/item_photos.json'),
      ) as Map<String, dynamic>;
      return _photos = {
        for (final e in raw.entries)
          e.key: (
            image: (e.value as Map)['image'] as String,
            credit: ((e.value as Map)['credit'] ?? '') as String,
          ),
      };
    } catch (_) {
      return _photos = const {};
    }
  }
}
