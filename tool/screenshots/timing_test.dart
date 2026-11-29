// ignore_for_file: invalid_use_of_visible_for_testing_member, avoid_print

// Times the loads that Home's memories card triggers.
//
//   flutter test tool/screenshots/timing_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/services/global_search_service.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'meaningful_activity_events_v1': [
        for (var d = 1; d < 28; d++)
          '2026-11-${'$d'.padLeft(2, '0')}|nut:nut_cashew',
      ],
      'completed_nut_ids': ['nut_cashew'],
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final name = utf8.decode(message!.buffer.asUint8List());
          if (name == 'AssetManifest.bin') {
            return const StandardMessageCodec().encodeMessage(
              <String, Object>{},
            );
          }
          final file = File(name);
          return file.existsSync()
              ? ByteData.sublistView(file.readAsBytesSync())
              : null;
        });
  });

  test('timings', () async {
    var w = Stopwatch()..start();
    await ProgressService.getActivityEvents();
    print('activity events only: ${w.elapsedMilliseconds} ms');
    w = Stopwatch()..start();
    await GlobalSearchService().load();
    print('search catalogue: ${w.elapsedMilliseconds} ms');
    w = Stopwatch()..start();
    await LifeTimelineService(search: GlobalSearchService()).load();
    print('full timeline (fresh): ${w.elapsedMilliseconds} ms');
  });
}
