import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/spice.dart';
import 'log_photo_service.dart';
import 'progress_service.dart';

/// When you first cooked with a spice, and a note ("Nani's rajma").
class SpiceUse {
  final DateTime at;
  final String? note;
  const SpiceUse(this.at, {this.note});

  Map<String, dynamic> toJson() => {
    'at': at.toUtc().toIso8601String(),
    if (note != null && note!.isNotEmpty) 'note': note,
  };

  factory SpiceUse.fromJson(Map<String, dynamic> json) => SpiceUse(
    DateTime.parse(json['at'] as String).toLocal(),
    note: json['note'] as String?,
  );
}

/// Spices of the World, what you've cooked with, and your spice box. All on
/// this device only.
abstract final class SpiceService {
  static const progressKey = 'completed_spice_ids';
  static const asset = 'assets/data/spices.json';
  static const _usesKey = 'spice_uses_v1';
  static const _boxKey = 'spice_box_v1';
  static final changes = ValueNotifier<int>(0);
  static SpiceAtlas? _atlas;

  static Future<SpiceAtlas> atlas() async => _atlas ??= SpiceAtlas.fromJson(
    jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>,
  );

  @visibleForTesting
  static void resetCache() => _atlas = null;

  static Future<Set<String>> usedIds() =>
      ProgressService.getChallengeItemIds(progressKey);

  static Future<Map<String, SpiceUse>> uses() async {
    final raw = (await SharedPreferences.getInstance()).getString(_usesKey);
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, SpiceUse.fromJson(v as Map<String, dynamic>)),
    );
  }

  static Future<void> _save(Map<String, SpiceUse> all) async {
    await (await SharedPreferences.getInstance()).setString(
      _usesKey,
      jsonEncode(all.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  /// One tap: mark a spice or blend cooked with, or untick it.
  static Future<void> setUsed(String id, bool used, {DateTime? at}) async {
    final ids = await usedIds();
    final all = await uses();
    if (used) {
      ids.add(id);
      all[id] = SpiceUse(
        at ?? all[id]?.at ?? DateTime.now(),
        note: all[id]?.note,
      );
    } else {
      ids.remove(id);
      all.remove(id);
      await LogPhotoService.remove('spice:$id');
    }
    await ProgressService.setChallengeItemIds(progressKey, ids);
    await _save(all);
    changes.value++;
  }

  static Future<void> setNote(String id, String note) async {
    final all = await uses();
    final current = all[id];
    if (current == null) return;
    all[id] = SpiceUse(current.at, note: note.trim());
    await _save(all);
    changes.value++;
  }

  /// The spices in your kitchen.
  static Future<Set<String>> box() async =>
      ((await SharedPreferences.getInstance()).getStringList(_boxKey) ??
              const [])
          .toSet();

  static Future<void> setInBox(String id, bool have) async {
    final ids = await box();
    have ? ids.add(id) : ids.remove(id);
    await (await SharedPreferences.getInstance()).setStringList(
      _boxKey,
      ids.toList()..sort(),
    );
    changes.value++;
  }
}
