import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/night_sky.dart';
import 'log_photo_service.dart';
import 'progress_service.dart';

/// When and where you first saw something in the sky.
class SkySighting {
  final DateTime at;
  final String? note;
  const SkySighting(this.at, {this.note});

  Map<String, dynamic> toJson() => {
    'at': at.toUtc().toIso8601String(),
    if (note != null && note!.isNotEmpty) 'note': note,
  };

  factory SkySighting.fromJson(Map<String, dynamic> json) => SkySighting(
    DateTime.parse(json['at'] as String).toLocal(),
    note: json['note'] as String?,
  );
}

/// The night sky atlas and what you have seen, on this device only.
abstract final class SkyService {
  static const progressKey = 'completed_sky_ids';
  static const asset = 'assets/data/night_sky.json';
  static const _sightingsKey = 'sky_sightings_v1';
  static final changes = ValueNotifier<int>(0);
  static SkyAtlas? _atlas;

  static Future<SkyAtlas> atlas() async => _atlas ??= SkyAtlas.fromJson(
    jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>,
  );

  @visibleForTesting
  static void resetCache() => _atlas = null;

  static Future<Set<String>> seenIds() =>
      ProgressService.getChallengeItemIds(progressKey);

  static Future<Map<String, SkySighting>> sightings() async {
    final raw = (await SharedPreferences.getInstance()).getString(
      _sightingsKey,
    );
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, SkySighting.fromJson(v as Map<String, dynamic>)),
    );
  }

  static Future<void> _save(Map<String, SkySighting> all) async {
    await (await SharedPreferences.getInstance()).setString(
      _sightingsKey,
      jsonEncode(all.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  /// One tap: mark something seen, or untick it.
  static Future<void> setSeen(String id, bool seen, {DateTime? at}) async {
    final ids = await seenIds();
    final all = await sightings();
    if (seen) {
      ids.add(id);
      all[id] = SkySighting(
        at ?? all[id]?.at ?? DateTime.now(),
        note: all[id]?.note,
      );
    } else {
      ids.remove(id);
      all.remove(id);
      await LogPhotoService.remove('sky:$id');
    }
    await ProgressService.setChallengeItemIds(progressKey, ids);
    await _save(all);
    changes.value++;
  }

  static Future<void> setNote(String id, String note) async {
    final all = await sightings();
    final current = all[id];
    if (current == null) return;
    all[id] = SkySighting(current.at, note: note.trim());
    await _save(all);
    changes.value++;
  }
}
