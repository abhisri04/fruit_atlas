import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/brew.dart';
import 'log_photo_service.dart';
import 'progress_service.dart';

/// When you first tried a tea or coffee, and where.
class BrewTasting {
  final DateTime at;
  final String? note;
  const BrewTasting(this.at, {this.note});

  Map<String, dynamic> toJson() => {
    'at': at.toUtc().toIso8601String(),
    if (note != null && note!.isNotEmpty) 'note': note,
  };

  factory BrewTasting.fromJson(Map<String, dynamic> json) => BrewTasting(
    DateTime.parse(json['at'] as String).toLocal(),
    note: json['note'] as String?,
  );
}

/// The tea and coffee atlas and what you've tried, on this device only.
abstract final class BrewService {
  static const progressKey = 'completed_brew_ids';
  static const asset = 'assets/data/brews.json';
  static const _tastingsKey = 'brew_tastings_v1';
  static final changes = ValueNotifier<int>(0);
  static BrewAtlas? _atlas;

  static Future<BrewAtlas> atlas() async => _atlas ??= BrewAtlas.fromJson(
    jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>,
  );

  @visibleForTesting
  static void resetCache() => _atlas = null;

  static Future<Set<String>> triedIds() =>
      ProgressService.getChallengeItemIds(progressKey);

  static Future<Map<String, BrewTasting>> tastings() async {
    final raw = (await SharedPreferences.getInstance()).getString(_tastingsKey);
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, BrewTasting.fromJson(v as Map<String, dynamic>)),
    );
  }

  static Future<void> _save(Map<String, BrewTasting> all) async {
    await (await SharedPreferences.getInstance()).setString(
      _tastingsKey,
      jsonEncode(all.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  /// One tap: mark a brew tried, or untick it.
  static Future<void> setTried(String id, bool tried, {DateTime? at}) async {
    final ids = await triedIds();
    final all = await tastings();
    if (tried) {
      ids.add(id);
      all[id] = BrewTasting(
        at ?? all[id]?.at ?? DateTime.now(),
        note: all[id]?.note,
      );
    } else {
      ids.remove(id);
      all.remove(id);
      await LogPhotoService.remove('brew:$id');
    }
    await ProgressService.setChallengeItemIds(progressKey, ids);
    await _save(all);
    changes.value++;
  }

  static Future<void> setNote(String id, String note) async {
    final all = await tastings();
    final current = all[id];
    if (current == null) return;
    all[id] = BrewTasting(current.at, note: note.trim());
    await _save(all);
    changes.value++;
  }
}
