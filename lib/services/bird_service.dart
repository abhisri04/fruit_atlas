import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/bird.dart';
import 'log_photo_service.dart';
import 'progress_service.dart';

/// When and where you first saw a bird.
class BirdSighting {
  final DateTime at;
  final String? note;
  const BirdSighting(this.at, {this.note});

  Map<String, dynamic> toJson() => {
    'at': at.toUtc().toIso8601String(),
    if (note != null && note!.isNotEmpty) 'note': note,
  };

  factory BirdSighting.fromJson(Map<String, dynamic> json) => BirdSighting(
    DateTime.parse(json['at'] as String).toLocal(),
    note: json['note'] as String?,
  );
}

/// Birds of India and your own bird list, on this device only.
abstract final class BirdService {
  static const progressKey = 'completed_bird_ids';
  static const asset = 'assets/data/birds.json';
  static const _sightingsKey = 'bird_sightings_v1';
  static const _regionKey = 'birds_region_v1';
  static final changes = ValueNotifier<int>(0);
  static BirdAtlas? _atlas;

  static Future<BirdAtlas> atlas() async => _atlas ??= BirdAtlas.fromJson(
    jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>,
  );

  @visibleForTesting
  static void resetCache() => _atlas = null;

  static Future<Set<String>> seenIds() =>
      ProgressService.getChallengeItemIds(progressKey);

  static Future<Map<String, BirdSighting>> sightings() async {
    final raw = (await SharedPreferences.getInstance()).getString(
      _sightingsKey,
    );
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, BirdSighting.fromJson(v as Map<String, dynamic>)),
    );
  }

  static Future<void> _save(Map<String, BirdSighting> all) async {
    await (await SharedPreferences.getInstance()).setString(
      _sightingsKey,
      jsonEncode(all.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  /// One tap: add a bird to your list, or take it off.
  static Future<void> setSeen(String id, bool seen, {DateTime? at}) async {
    final ids = await seenIds();
    final all = await sightings();
    if (seen) {
      ids.add(id);
      all[id] = BirdSighting(
        at ?? all[id]?.at ?? DateTime.now(),
        note: all[id]?.note,
      );
    } else {
      ids.remove(id);
      all.remove(id);
      await LogPhotoService.remove('bird:$id');
    }
    await ProgressService.setChallengeItemIds(progressKey, ids);
    await _save(all);
    changes.value++;
  }

  static Future<void> setNote(String id, String note) async {
    final all = await sightings();
    final current = all[id];
    if (current == null) return;
    all[id] = BirdSighting(current.at, note: note.trim());
    await _save(all);
    changes.value++;
  }

  /// The part of India you look for birds in, for "Around now".
  static Future<String> region() async =>
      (await SharedPreferences.getInstance()).getString(_regionKey) ??
      Bird.allIndia;

  static Future<void> setRegion(String region) async {
    await (await SharedPreferences.getInstance()).setString(_regionKey, region);
    changes.value++;
  }
}
