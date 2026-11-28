import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/heritage_site.dart';
import '../models/state_travel_status.dart';
import 'log_photo_service.dart';
import 'progress_service.dart';
import 'state_travel_service.dart';

/// When you visited a site, and an optional note.
class HeritageVisit {
  final DateTime at;
  final String? note;
  const HeritageVisit(this.at, {this.note});

  Map<String, dynamic> toJson() => {
    'at': at.toUtc().toIso8601String(),
    if (note != null && note!.isNotEmpty) 'note': note,
  };

  factory HeritageVisit.fromJson(Map<String, dynamic> json) => HeritageVisit(
    DateTime.parse(json['at'] as String).toLocal(),
    note: json['note'] as String?,
  );
}

/// India's World Heritage Sites: what you've seen and want to see. Visiting
/// a site stamps its state in your India Passport. All on this device.
abstract final class HeritageService {
  static const progressKey = 'completed_heritage_ids';
  static const asset = 'assets/data/heritage_sites.json';
  static const _visitsKey = 'heritage_visits_v1';
  static const _wishKey = 'heritage_want_to_go_v1';
  static final changes = ValueNotifier<int>(0);
  static HeritageAtlas? _atlas;

  static Future<HeritageAtlas> atlas() async =>
      _atlas ??= HeritageAtlas.fromJson(
        jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>,
      );

  @visibleForTesting
  static void resetCache() => _atlas = null;

  static Future<Set<String>> visitedIds() =>
      ProgressService.getChallengeItemIds(progressKey);

  static Future<Map<String, HeritageVisit>> visits() async {
    final raw = (await SharedPreferences.getInstance()).getString(_visitsKey);
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, HeritageVisit.fromJson(v as Map<String, dynamic>)),
    );
  }

  static Future<void> _save(Map<String, HeritageVisit> all) async {
    await (await SharedPreferences.getInstance()).setString(
      _visitsKey,
      jsonEncode(all.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  /// Mark a site visited (stamping its states) or unmark it. Unmarking keeps
  /// the passport stamp: you were still in that state.
  static Future<void> setVisited(
    String id,
    bool visited, {
    DateTime? at,
  }) async {
    final ids = await visitedIds();
    final all = await visits();
    if (visited) {
      ids.add(id);
      final when = at ?? all[id]?.at ?? DateTime.now();
      all[id] = HeritageVisit(when, note: all[id]?.note);
      final wish = await wantToGo();
      if (wish.remove(id)) await _saveWish(wish);
      final site = (await atlas()).byId(id);
      if (site != null) await _stamp(site.states, when);
    } else {
      ids.remove(id);
      all.remove(id);
      await LogPhotoService.remove('heritage:$id');
    }
    await ProgressService.setChallengeItemIds(progressKey, ids);
    await _save(all);
    changes.value++;
  }

  static Future<void> setNote(String id, String note) async {
    final all = await visits();
    final current = all[id];
    if (current == null) return;
    all[id] = HeritageVisit(current.at, note: note.trim());
    await _save(all);
    changes.value++;
  }

  /// Sites you'd like to see one day.
  static Future<Set<String>> wantToGo() async =>
      ((await SharedPreferences.getInstance()).getStringList(_wishKey) ??
              const [])
          .toSet();

  static Future<void> _saveWish(Set<String> ids) async =>
      (await SharedPreferences.getInstance()).setStringList(
        _wishKey,
        ids.toList()..sort(),
      );

  static Future<void> setWantToGo(String id, bool want) async {
    final ids = await wantToGo();
    want ? ids.add(id) : ids.remove(id);
    await _saveWish(ids);
    changes.value++;
  }

  static Future<void> _stamp(List<String> stateIds, DateTime at) async {
    final travel = StateTravelService();
    try {
      await travel.load();
      for (final id in stateIds) {
        if (travel.statusFor(id) != TravelStatus.visited) {
          await travel.setStatus(id, TravelStatus.visited, at: at);
        }
      }
    } finally {
      travel.dispose();
    }
  }
}
