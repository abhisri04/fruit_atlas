import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accounts.dart';
import 'analytics.dart';
import 'photo_store.dart';

/// Where a signed-in person's jar is kept in the cloud (Firestore).
abstract class JarCloud {
  const JarCloud();
  Future<Map<String, Object?>?> read(String uid);
  Future<void> write(String uid, Map<String, Object?> prefs);
  Future<void> delete(String uid);
}

/// Keeps a signed-in person's jar backed up, and brings it back on a new
/// phone. Everything still works on the device; the cloud is a copy.
///
/// Photos stay on the device for now (they're large); everything else that
/// makes up the record (what was tried and when, notes, interests,
/// progress) is copied.
abstract final class JarSync {
  static JarCloud? cloud;

  /// Bumps after cloud data is merged in, so the app redraws with it.
  static final revision = ValueNotifier<int>(0);

  static const _deviceOnly = {
    Analytics.consentKey,
    'save_jar_snoozed_until_v1',
    'log_photo_refs_v1',
  };

  /// Photos (every kind) stay on the device; they're far too big to copy.
  static bool isSynced(String key) =>
      !_deviceOnly.contains(key) && !PhotoStore.isPhotoKey(key);

  static Future<Map<String, Object?>> localSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final key in prefs.getKeys())
        if (isSynced(key)) key: prefs.get(key),
    };
  }

  /// Combines this phone's jar with the cloud copy so nothing is lost.
  @visibleForTesting
  static Map<String, Object?> merge(
    Map<String, Object?> local,
    Map<String, Object?> remote,
  ) {
    final out = <String, Object?>{...remote, ...local};
    for (final key in local.keys.toSet().intersection(remote.keys.toSet())) {
      final a = local[key];
      final b = remote[key];
      out[key] = switch ((a, b)) {
        (final List<Object?> x, final List<Object?> y) => [
          ...x.cast<String>(),
          for (final v in y.cast<String>())
            if (!x.contains(v)) v,
        ],
        (final int x, final num y) => x >= y ? x : y.toInt(),
        (final double x, final num y) => x >= y ? x : y.toDouble(),
        (final bool x, final bool y) => x || y,
        (final String x, final String y) => _mergeText(x, y),
        _ => a ?? b,
      };
    }
    return out;
  }

  static String _mergeText(String local, String remote) {
    if (local.isEmpty) return remote;
    try {
      final a = jsonDecode(local);
      final b = jsonDecode(remote);
      if (a is Map && b is Map) return jsonEncode({...b, ...a});
    } catch (_) {}
    return local;
  }

  static Future<void> _apply(Map<String, Object?> values) async {
    final prefs = await SharedPreferences.getInstance();
    for (final MapEntry(:key, :value) in values.entries) {
      switch (value) {
        case final List<Object?> v:
          await prefs.setStringList(key, v.cast<String>());
        case final bool v:
          await prefs.setBool(key, v);
        case final int v:
          await prefs.setInt(key, v);
        case final double v:
          await prefs.setDouble(key, v);
        case final String v:
          await prefs.setString(key, v);
      }
    }
  }

  /// After signing in: bring in the cloud copy, merge, and save it back.
  static Future<void> pullAndMerge(String uid) async {
    final store = cloud;
    if (store == null) return;
    final local = await localSnapshot();
    final remote = await store.read(uid) ?? const {};
    final merged = merge(local, remote);
    if (!mapEquals(merged, local)) {
      await _apply(merged);
      revision.value++;
    }
    await store.write(uid, merged);
  }

  /// Saves this phone's jar to the cloud (on leaving the app, for example).
  static Future<void> push() async {
    final store = cloud;
    final account = Accounts.user.value;
    if (store == null || account == null || account.uid.isEmpty) return;
    try {
      await store.write(account.uid, await localSnapshot());
    } catch (_) {
      // Offline or busy: it will be saved next time.
    }
  }

  static Future<void> deleteCloudCopy(String uid) async => cloud?.delete(uid);
}
