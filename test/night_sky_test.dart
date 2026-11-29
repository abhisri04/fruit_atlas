import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/achievement.dart';
import 'package:fruit_atlas/models/night_sky.dart';
import 'package:fruit_atlas/models/share_highlight.dart';
import 'package:fruit_atlas/screens/night_sky/night_sky_page.dart';
import 'package:fruit_atlas/screens/night_sky/sky_detail_page.dart';
import 'package:fruit_atlas/screens/night_sky/sky_share_card.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/services/sky_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

SkyAtlas _atlas() => SkyAtlas.fromJson(
  jsonDecode(File('assets/data/night_sky.json').readAsStringSync())
      as Map<String, dynamic>,
);

Future<void> _settle(WidgetTester tester, Finder until) async {
  for (var i = 0; i < 100; i++) {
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
    SkyService.resetCache();
    rootBundle.clear();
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

  group('Moon phase', () {
    test('matches known full and new moons', () {
      // Full moon: 25 January 2024, 17:54 UTC.
      final full = MoonPhase.on(DateTime.utc(2024, 1, 25, 18));
      expect(full.name, 'Full Moon');
      expect(full.indianName, 'Purnima');
      expect(full.lit, greaterThan(.97));
      // New moon: 11 January 2024, 11:57 UTC.
      final fresh = MoonPhase.on(DateTime.utc(2024, 1, 11, 12));
      expect(fresh.name, 'New Moon');
      expect(fresh.indianName, 'Amavasya');
      expect(fresh.lit, lessThan(.03));
      expect(fresh.advice, contains('Dark night'));
      final waxing = MoonPhase.on(DateTime.utc(2024, 1, 15));
      expect(waxing.waxing, isTrue);
      expect(waxing.indianName, 'Shukla paksha');
    });
  });

  group('Sky atlas', () {
    final atlas = _atlas();

    test('40 sights with Indian names, seasons and seven showers', () {
      expect(atlas.sights, hasLength(40));
      expect(atlas.sights.where((s) => s.meteors != null), hasLength(7));
      for (final s in atlas.sights) {
        expect(atlas.kinds, contains(s.kind));
        expect(atlas.ease, contains(s.ease));
        expect(s.where, isNotEmpty, reason: s.name);
        expect(s.tip, isNotEmpty, reason: s.name);
      }
      expect(
        atlas.sights.where((s) => s.matches('dhruva')).single.name,
        'Polaris',
      );
      final orion = atlas.sights.singleWhere((s) => s.name == 'Orion');
      expect(orion.monthsLabel, 'December to March');
      expect(atlas.places, hasLength(6));
    });

    test('the calendar repeats every year and orders from today', () {
      final today = DateTime(2026, 11, 29);
      final soon = atlas.upcoming(today, withinDays: 30).map((e) => e.name);
      expect(soon, ['Geminids meteor shower peak', 'December solstice']);
      final geminids = atlas.upcoming(today).first;
      expect(geminids.daysFrom(today), 15);
      // After this year's peak, the next one is next year.
      expect(geminids.nextFrom(DateTime(2026, 12, 20)), DateTime(2027, 12, 14));
      expect(atlas.upThisMonth(1).first.ease, 'From a city');
      expect(atlas.upThisMonth(7).map((s) => s.name), contains('Scorpius'));
      expect(atlas.upThisMonth(7).map((s) => s.name), isNot(contains('Orion')));
    });

    test('the challenge is live', () async {
      final c = (await const AssetDataService().loadChallenges()).singleWhere(
        (c) => c.id == 'night_sky',
      );
      expect(c.presentationType, 'night_sky');
      expect(c.totalItems, 40);
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('- ${c.dataAsset}'),
      );
      expect(Achievement.forChallenge(c.id).first.threshold, 1);
    });
  });

  test('seeing something is rewarded, noted and in the timeline', () async {
    await SkyService.setSeen('sky_saptarishi', true);
    expect(
      await ProgressService.getRewardedEventIds(),
      contains('completion:sky:sky_saptarishi'),
    );
    await SkyService.setNote('sky_saptarishi', 'From the terrace');
    final m = (await LifeTimelineService().load()).singleWhere(
      (m) => m.reference == 'sky:sky_saptarishi',
    );
    expect(m.title, 'Saptarishi');
    expect(m.note, 'From the terrace');
  });

  testWidgets('tonight, the calendar, all sights and dark places', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final challenge = (await tester.runAsync(
      () => const AssetDataService().loadChallenges(),
    ))!.singleWhere((c) => c.id == 'night_sky');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: NightSkyPage(challenge: challenge, today: DateTime(2026, 12, 1)),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('sky-moon')));
    expect(find.text('Up in December'), findsOneWidget);
    expect(find.text('Coming up'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sky-event-Geminids meteor shower peak')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('sky-sky_orion')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sky-check-sky_orion')));
    await _settle(tester, find.text('1 of 40 seen'));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Sky calendar'));
    await tester.pump();
    expect(find.byKey(const ValueKey('sky-calendar-intro')), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'All sights'));
    await tester.pump();
    expect(find.text('40 sights'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Meteor showers'));
    await tester.pump();
    expect(find.text('7 sights'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Dark places'));
    await tester.pump();
    expect(find.byKey(const ValueKey('sky-place-ladakh')), findsOneWidget);
  });

  testWidgets('a meteor shower page shows its yearly peak', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const SkyDetailPage(sightId: 'sky_geminids'),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('sky-shower')));
    expect(find.text('Peaks around 14 December every year'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sky-seen')));
    await _settle(tester, find.textContaining('First seen'));
    expect(find.text('Add a photo (optional)'), findsOneWidget);
  });

  testWidgets('the moon card and share card render', (tester) async {
    for (final day in [11, 15, 18, 25]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MoonCard(phase: MoonPhase.on(DateTime.utc(2024, 1, day))),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
    final log = SkyLog(
      _atlas(),
      {'sky_the_moon', 'sky_venus', 'sky_geminids'},
      {'sky_venus': SkySighting(DateTime(2026, 11, 2))},
    );
    for (final format in ShareCardFormat.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: SkyLogCard(log: log, format: format),
              ),
            ),
          ),
        ),
      );
      expect(find.text('3 sights seen'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
