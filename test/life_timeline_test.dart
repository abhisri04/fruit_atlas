import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/screens/my_life/life_timeline_view.dart';
import 'package:fruit_atlas/screens/nuts/nut_detail_page.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/log_photo_service.dart';
import 'package:fruit_atlas/services/nut_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:fruit_atlas/widgets/log_photo_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

/// A small life: a drink in October, two nuts and a trip in November, one
/// nut later unticked, and one reference nothing knows about.
Map<String, Object> _life() => {
  'meaningful_activity_events_v1': [
    '2026-09-01|fruit:FR001',
    '2026-10-03|mix:mix_virgin_mojito',
    '2026-11-02|nut:nut_cashew',
    '2026-11-02|nut:nut_almond',
    '2026-11-05|nut:nut_pecan',
    '2026-11-06|trip:t1',
    '2026-11-07|unknown:zzz',
  ],
  'completed_fruit_ids': ['FR001'],
  'completed_nut_ids': ['nut_cashew', 'nut_almond'],
  'completed_mixed_drink_ids': ['mix_virgin_mojito'],
  'nut_tastings_v1': jsonEncode({
    'nut_cashew': {'at': '2026-11-02T10:00:00Z', 'note': 'Goa market'},
    'nut_almond': {'at': '2026-11-02T09:00:00Z'},
  }),
  'log_photo_refs_v1': ['nut:nut_cashew'],
  'log_photo_v1_nut:nut_cashew': base64Encode(_png),
};

Future<void> _settle(WidgetTester tester, Finder until) async {
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    if (until.evaluate().isNotEmpty) return;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LogPhotoService.resetCache();
    NutService.resetCache();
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

  test('a photo can be added, read back and removed', () async {
    await LogPhotoService.setPhoto('nut:nut_cashew', _png);
    LogPhotoService.resetCache();
    expect(await LogPhotoService.photo('nut:nut_cashew'), _png);
    expect(await LogPhotoService.references(), {'nut:nut_cashew'});
    await LogPhotoService.remove('nut:nut_cashew');
    expect(await LogPhotoService.photo('nut:nut_cashew'), isNull);
    expect(await LogPhotoService.references(), isEmpty);
  });

  test('unticking a nut takes its photo with it', () async {
    await NutService.setTried('nut_cashew', true);
    await LogPhotoService.setPhoto('nut:nut_cashew', _png);
    await NutService.setTried('nut_cashew', false);
    expect(await LogPhotoService.references(), isEmpty);
  });

  test('the timeline is newest first, with firsts, notes and photos', () async {
    SharedPreferences.setMockInitialValues(_life());
    final moments = await LifeTimelineService().load();
    expect(moments.map((m) => m.reference), [
      'trip:t1',
      'nut:nut_cashew',
      'nut:nut_almond',
      'mix:mix_virgin_mojito',
      'fruit:FR001',
    ]);
    final cashew = moments[1];
    expect(cashew.title, 'Cashew');
    expect(cashew.section, 'Nuts');
    expect(cashew.note, 'Goa market');
    expect(cashew.hasPhoto, isTrue);
    expect(cashew.first, isFalse);
    expect(moments[2].first, isTrue);
    expect(moments[3].first, isTrue);
    expect(moments[3].title, 'Virgin Mojito');
    expect(moments.last.title, 'Mango');
    expect(moments.first.section, 'Trips');
  });

  testWidgets('the timeline groups by month and filters firsts and photos', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(_life());
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: SingleChildScrollView(child: LifeTimelineView()),
        ),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('life-timeline')));
    expect(find.text('5 moments · 4 firsts'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('“Goa market”'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('life-filter-With photos')));
    await tester.pump();
    expect(find.text('Cashew'), findsOneWidget);
    expect(find.text('Almond'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('life-filter-Firsts')));
    await tester.pump();
    expect(find.byKey(const ValueKey('moment-first')), findsNWidgets(4));
  });

  testWidgets('an empty life shows a friendly start', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: SingleChildScrollView(child: LifeTimelineView()),
        ),
      ),
    );
    await _settle(tester, find.text('Your timeline starts here'));
    expect(find.text('Your timeline starts here'), findsOneWidget);
  });

  testWidgets('the photo tile adds, shows and removes a photo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LogPhotoTile(
            reference: 'mix:mix_mojito',
            pick: () async => _png,
          ),
        ),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('log-photo-add')));
    await tester.tap(find.byKey(const ValueKey('log-photo-add')));
    await _settle(tester, find.byKey(const ValueKey('log-photo')));
    expect(await tester.runAsync(LogPhotoService.references), {
      'mix:mix_mojito',
    });
    await tester.tap(find.byKey(const ValueKey('log-photo-remove')));
    await _settle(tester, find.byKey(const ValueKey('log-photo-add')));
    expect(find.byKey(const ValueKey('log-photo-add')), findsOneWidget);
  });

  testWidgets('a tasted nut offers an optional photo', (tester) async {
    SharedPreferences.setMockInitialValues(_life());
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const NutDetailPage(nutId: 'nut_almond'),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('log-photo-add')));
    expect(find.text('Add a photo (optional)'), findsOneWidget);
  });
}
