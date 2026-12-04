import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/services/accounts.dart';
import 'package:fruit_atlas/services/jar_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryCloud extends JarCloud {
  final docs = <String, Map<String, Object?>>{};
  @override
  Future<Map<String, Object?>?> read(String uid) async => docs[uid];
  @override
  Future<void> write(String uid, Map<String, Object?> prefs) async =>
      docs[uid] = Map.of(prefs);
  @override
  Future<void> delete(String uid) async => docs.remove(uid);
}

void main() {
  tearDown(() {
    JarSync.cloud = null;
    Accounts.user.value = null;
  });

  test('merging keeps everything from both phones', () {
    final merged = JarSync.merge(
      {
        'completed_bird_ids': ['bird_a', 'bird_b'],
        'xp': 40,
        'welcome_done_v1': false,
        'bird_notes_v1': jsonEncode({'bird_a': 'garden'}),
        'only_here': 'x',
      },
      {
        'completed_bird_ids': ['bird_b', 'bird_c'],
        'xp': 90,
        'welcome_done_v1': true,
        'bird_notes_v1': jsonEncode({'bird_a': 'old', 'bird_c': 'lake'}),
        'only_there': 'y',
      },
    );
    expect(merged['completed_bird_ids'], ['bird_a', 'bird_b', 'bird_c']);
    expect(merged['xp'], 90);
    expect(merged['welcome_done_v1'], isTrue);
    expect(jsonDecode(merged['bird_notes_v1']! as String), {
      'bird_a': 'garden',
      'bird_c': 'lake',
    });
    expect(merged['only_here'], 'x');
    expect(merged['only_there'], 'y');
  });

  test('photos and device settings stay on the phone', () {
    expect(JarSync.isSynced('completed_bird_ids'), isTrue);
    expect(JarSync.isSynced('log_photo_v1_bird:bird_a'), isFalse);
    expect(JarSync.isSynced('log_photo_refs_v1'), isFalse);
    expect(JarSync.isSynced('analytics_consent_v1'), isFalse);
  });

  test('a new phone gets the jar back after signing in', () async {
    final cloud = _MemoryCloud();
    JarSync.cloud = cloud;
    // Old phone: log some things, sign in, back up.
    SharedPreferences.setMockInitialValues({
      'completed_film_ids': ['film_sholay_1975'],
      'log_photo_v1_film:film_sholay_1975': 'BIG',
    });
    Accounts.user.value = const JarAccount(uid: 'u1', email: 'a@b.c');
    await JarSync.push();
    expect(cloud.docs['u1'], {
      'completed_film_ids': ['film_sholay_1975'],
    });
    // New phone: empty, then signs in.
    SharedPreferences.setMockInitialValues({
      'completed_bird_ids': ['bird_a'],
    });
    final before = JarSync.revision.value;
    await JarSync.pullAndMerge('u1');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('completed_film_ids'), ['film_sholay_1975']);
    expect(prefs.getStringList('completed_bird_ids'), ['bird_a']);
    expect(JarSync.revision.value, before + 1);
    expect(
      cloud.docs['u1']!.keys,
      containsAll(['completed_film_ids', 'completed_bird_ids']),
    );
  });

  test('nothing is sent when signed out', () async {
    final cloud = _MemoryCloud();
    JarSync.cloud = cloud;
    SharedPreferences.setMockInitialValues({'xp': 5});
    await JarSync.push();
    expect(cloud.docs, isEmpty);
  });
}
