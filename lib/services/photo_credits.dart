import 'dart:convert';

import 'package:flutter/services.dart';

/// Who took a bundled photo, and under which licence.
class PhotoCredit {
  final String section;
  final String itemId;
  final String name;
  final String creator;
  final String license;
  final String licenseUrl;
  final String source;
  final String platform;

  const PhotoCredit({
    required this.section,
    required this.itemId,
    required this.name,
    required this.creator,
    required this.license,
    required this.licenseUrl,
    required this.source,
    required this.platform,
  });

  /// "Jane Doe · CC BY-SA 4.0"
  String get line => '$creator · $license';

  factory PhotoCredit.fromJson(Map<String, dynamic> json) => PhotoCredit(
    section: json['section'] as String,
    itemId: json['item_id'] as String,
    name: json['name'] as String,
    creator: json['creator'] as String,
    license: json['license'] as String,
    licenseUrl: (json['license_url'] ?? '') as String,
    source: (json['source'] ?? '') as String,
    platform: (json['platform'] ?? '') as String,
  );
}

/// Credits for bundled photos, from assets/data/photo_credits.json (built by
/// tools/build_photo_credits.py from the photo manifests).
abstract final class PhotoCredits {
  static Future<List<PhotoCredit>>? _loading;

  static void resetForTest() => _loading = null;

  static Future<List<PhotoCredit>> all() => _loading ??= _load();

  static Future<PhotoCredit?> forItem(String itemId) async {
    for (final credit in await all()) {
      if (credit.itemId == itemId) return credit;
    }
    return null;
  }

  static Future<List<PhotoCredit>> _load() async {
    try {
      final raw = jsonDecode(
        await rootBundle.loadString('assets/data/photo_credits.json'),
      ) as List<dynamic>;
      return [
        for (final item in raw)
          PhotoCredit.fromJson(item as Map<String, dynamic>),
      ];
    } catch (_) {
      return const [];
    }
  }
}
