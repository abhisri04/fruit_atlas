import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/share_highlight.dart';
import 'package:fruit_atlas/screens/my_life/month_recap_page.dart';
import 'package:fruit_atlas/screens/my_life/world_passport_page.dart';
import 'package:fruit_atlas/services/drink_mix_service.dart';
import 'package:fruit_atlas/services/life_memories.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/log_photo_service.dart';
import 'package:fruit_atlas/services/nut_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/services/world_passport_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:fruit_atlas/widgets/memories_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

/// Cashew last November and again this year, a mojito this November.
Map<String, Object> _life() => {
  'meaningful_activity_events_v1': [
    '2025-11-28|nut:nut_cashew',
    '2026-11-02|mix:mix_virgin_mojito',
    '2026-11-20|nut:nut_almond',
  ],
  'completed_nut_ids': ['nut_cashew', 'nut_almond'],
  'completed_mixed_drink_ids': ['mix_virgin_mojito'],
  'nut_tastings_v1': jsonEncode({
    'nut_cashew': {'at': '2025-11-28T10:00:00Z'},
    'nut_almond': {'at': '2026-11-20T10:00:00Z'},
  }),
  'mixed_drinks_made_v1': jsonEncode({
    'mix_virgin_mojito': {'at': '2026-11-02T10:00:00Z', 'note': 'Brunch'},
  }),
  'log_photo_refs_v1': ['mix:mix_virgin_mojito'],
  'log_photo_v1_mix:mix_virgin_mojito': base64Encode(_png),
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
    SharedPreferences.setMockInitialValues(_life());
    LogPhotoService.resetCache();
    NutService.resetCache();
    DrinkMixService.resetCache();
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

  test('recaps, on this day and the early-month nudge', () async {
    final moments = await LifeTimelineService().load();
    expect(LifeMemories.months(moments), [(2026, 11), (2025, 11)]);

    final nov = LifeMemories.recap(moments, 2026, 11, newCountries: 1);
    expect(nov.moments, hasLength(2));
    expect(nov.firsts, 1); // the mojito; nuts began a year earlier
    expect(nov.withPhotos.single.title, 'Virgin Mojito');
    expect(nov.sections.map((s) => s.$1), containsAll(['Nuts', 'Mix Drinks']));
    expect(
      nov.shareText(),
      'My November 2026: 2 moments, 1 first and 1 new country. '
      'Made with TriJar.',
    );

    final today = DateTime(2026, 11, 28);
    final ago = LifeMemories.onThisDay(moments, today);
    expect(ago.single.title, 'Cashew');
    expect(LifeMemories.yearsAgo(ago.single, today), '1 year ago');

    expect(LifeMemories.recapToOffer(moments, DateTime(2026, 12, 3)), (
      2026,
      11,
    ));
    expect(LifeMemories.recapToOffer(moments, DateTime(2026, 12, 20)), isNull);
    expect(LifeMemories.recapToOffer(moments, DateTime(2027, 2, 2)), isNull);
  });

  test('Home only loads the full timeline when there is something to show', () {
    final events = [(DateTime(2025, 11, 28), 'nut:nut_cashew')];
    // A year ago today: worth loading.
    expect(LifeMemories.worthLoading(events, DateTime(2026, 11, 28)), isTrue);
    // An ordinary day mid-month: skip the slow load.
    expect(LifeMemories.worthLoading(events, DateTime(2026, 11, 20)), isFalse);
    // Early in the month (recap) or late December (year): worth loading.
    expect(LifeMemories.worthLoading(events, DateTime(2026, 12, 3)), isTrue);
    expect(LifeMemories.worthLoading(events, DateTime(2026, 12, 20)), isTrue);
    // Nothing logged yet: never.
    expect(LifeMemories.worthLoading(const [], DateTime(2026, 12, 3)), isFalse);
  });

  test('the world passport gathers countries from nuts and drinks', () async {
    final p = await WorldPassportService.load();
    final codes = p.countries.map((c) => c.country.code).toSet();
    expect(codes, containsAll(['BR', 'CU']));
    final cuba = p.countries.singleWhere((c) => c.country.code == 'CU');
    expect(cuba.drinks, ['Virgin Mojito']);
    expect(cuba.summary, '1 drink');
    expect(p.newIn(2026, 11).map((c) => c.country.code), contains('CU'));
    expect(p.newIn(2026, 11).map((c) => c.country.code), isNot(contains('BR')));
    expect(p.shareText(), contains("I've explored ${p.count} countries"));
  });

  test('checklists know which prefix their photos use', () {
    expect(ProgressService.completionPrefixFor('completed_hobby_ids'), 'hobby');
    expect(ProgressService.completionPrefixFor(null), isNull);
  });

  testWidgets('the world passport page lists countries by continent', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const WorldPassportPage()),
    );
    await _settle(tester, find.byKey(const ValueKey('world-passport-count')));
    expect(find.byKey(const ValueKey('passport-CU')), findsOneWidget);
    expect(find.text('North America'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('world-passport-share')));
    await tester.pumpAndSettle();
    expect(find.text('My World Passport'), findsOneWidget);
  });

  testWidgets('the recap card fits both formats, with and without photos', (
    tester,
  ) async {
    final moments = await tester.runAsync(LifeTimelineService().load);
    final recap = LifeMemories.recap(moments!, 2026, 11, newCountries: 1);
    for (final photos in [
      <Uint8List>[],
      [_png, _png, _png],
    ]) {
      for (final format in ShareCardFormat.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 360,
                  child: MonthRecapCard(
                    recap: recap,
                    photos: photos,
                    format: format,
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('2 moments'), findsOneWidget);
        expect(find.text('My November 2026'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('on this day shows what you did a year ago', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: MemoriesCard(
            today: DateTime(2026, 11, 28),
            startDelay: Duration.zero,
          ),
        ),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('memories-on-this-day')));
    expect(find.textContaining('1 year ago'), findsOneWidget);
    expect(find.textContaining('Cashew'), findsOneWidget);
  });

  testWidgets('early in the month, last month\'s recap is one tap away', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: MemoriesCard(
            today: DateTime(2026, 12, 3),
            startDelay: Duration.zero,
          ),
        ),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('memories-recap')));
    expect(find.text('Your November recap is ready'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('memories-open-recap')));
    await _settle(tester, find.byKey(const ValueKey('recap-count')));
    expect(find.text('2 moments'), findsOneWidget);
    expect(find.byKey(const ValueKey('card-share-action')), findsOneWidget);
  });

  testWidgets('nothing to look back on shows nothing', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemoriesCard(
            today: DateTime(2026, 11, 28),
            startDelay: Duration.zero,
          ),
        ),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('never')));
    expect(find.byKey(const ValueKey('memories-on-this-day')), findsNothing);
    expect(find.byKey(const ValueKey('memories-recap')), findsNothing);
  });
}
