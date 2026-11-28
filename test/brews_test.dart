import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/achievement.dart';
import 'package:fruit_atlas/models/brew.dart';
import 'package:fruit_atlas/models/share_highlight.dart';
import 'package:fruit_atlas/screens/brews/brew_detail_page.dart';
import 'package:fruit_atlas/screens/brews/brew_share_card.dart';
import 'package:fruit_atlas/screens/brews/brews_page.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/services/brew_service.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/services/world_passport_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

BrewAtlas _atlas() => BrewAtlas.fromJson(
  jsonDecode(File('assets/data/brews.json').readAsStringSync())
      as Map<String, dynamic>,
);

Future<void> _settle(WidgetTester tester, Finder until) async {
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
    if (until.evaluate().isNotEmpty) return;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    BrewService.resetCache();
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

  group('Brew atlas', () {
    final atlas = _atlas();

    test('teas and coffees from every continent, no prices or dupes', () {
      expect(atlas.brews, hasLength(64));
      expect(atlas.of(Brew.tea), hasLength(35));
      expect(atlas.of(Brew.coffee), hasLength(29));
      expect({
        for (final b in atlas.brews) atlas.country(b.country).continent,
      }, containsAll(WorldCountry.continents));
      final names = atlas.brews.map((b) => b.name).toList();
      for (final n in ['Matcha', 'Rooibos', 'Espresso', 'Turkish Coffee']) {
        expect(names, contains(n));
      }
      // Indian classics live in Indian Drinks, not here.
      expect(names, isNot(contains('Masala Chai')));
      final text = File('assets/data/brews.json').readAsStringSync();
      expect(text, isNot(contains('₹')));
      expect(text.toLowerCase(), isNot(contains('price')));
    });

    test('every brew has a home, a style and a way to make it', () {
      for (final b in atlas.brews) {
        expect(atlas.countries, contains(b.country), reason: b.name);
        expect(
          b.isTea ? atlas.teaStyles : atlas.coffeeStyles,
          contains(b.style),
        );
        expect(atlas.caffeineLevels, contains(b.caffeine));
        expect(b.steps, isNotEmpty, reason: b.name);
        expect(b.fact, isNotEmpty, reason: b.name);
      }
      final rooibos = atlas.brews.singleWhere((b) => b.name == 'Rooibos');
      expect(rooibos.caffeineFree, isTrue);
      expect(rooibos.time, '5 min');
      expect(
        atlas.brews.where((b) => b.matches('dragon well')).single.name,
        'Longjing',
      );
    });

    test('the challenge is live with its own page and achievements', () async {
      final c = (await const AssetDataService().loadChallenges()).singleWhere(
        (c) => c.id == 'world_teas_coffees',
      );
      expect(c.presentationType, 'brew_atlas');
      expect(c.totalItems, 64);
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('- ${c.dataAsset}'),
      );
      expect(Achievement.forChallenge(c.id).first.threshold, 1);
    });
  });

  test('trying a cup is rewarded, noted, and reaches the passport and '
      'timeline', () async {
    await BrewService.setTried('brew_matcha', true);
    expect(
      await ProgressService.getRewardedEventIds(),
      contains('completion:brew:brew_matcha'),
    );
    await BrewService.setNote('brew_matcha', 'Tea house in Pune');

    final passport = await WorldPassportService.load();
    final japan = passport.countries.singleWhere((c) => c.country.code == 'JP');
    expect(japan.brews, ['Matcha']);
    expect(japan.summary, '1 cup');

    final moments = await LifeTimelineService().load();
    final m = moments.singleWhere((m) => m.reference == 'brew:brew_matcha');
    expect(m.title, 'Matcha');
    expect(m.note, 'Tea house in Pune');

    final map = BrewMap(
      await BrewService.atlas(),
      await BrewService.triedIds(),
      await BrewService.tastings(),
    );
    expect(map.shareText(), contains('1 tea and 0 coffees from 1 country'));

    await BrewService.setTried('brew_matcha', false);
    expect(await BrewService.triedIds(), isEmpty);
  });

  testWidgets('tabs, caffeine-free, search and the country view', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final challenge = (await tester.runAsync(
      () => const AssetDataService().loadChallenges(),
    ))!.singleWhere((c) => c.id == 'world_teas_coffees');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BrewsPage(challenge: challenge),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('brews-count')));
    expect(find.text('35 teas'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('brews-caffeine-free')));
    await tester.pump();
    final free = tester.widget<Text>(find.byKey(const ValueKey('brews-count')));
    expect(free.data, isNot('35 teas'));
    expect(find.byKey(const ValueKey('brew-brew_rooibos')), findsOneWidget);
    expect(find.byKey(const ValueKey('brew-brew_matcha')), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Coffees'));
    await tester.pump();
    expect(find.text('29 coffees'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('brews-search')), 'turk');
    await tester.pump();
    expect(find.text('1 coffee'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('brew-check-brew_turkish_coffee')),
    );
    await _settle(tester, find.textContaining('1 coffee · from 1 country'));
    expect(find.textContaining('0 teas · 1 coffee'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'By country'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('brew-country-ET')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('brew-country-title-ET')), findsOneWidget);
  });

  testWidgets('the brew timer counts down and says when it is ready', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BrewTimer(seconds: 3))),
    );
    expect(find.text('0:03'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('brew-timer-start')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:02'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('brew-timer-start')));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('0:02'), findsOneWidget, reason: 'paused');
    await tester.tap(find.byKey(const ValueKey('brew-timer-start')));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Ready! Enjoy your cup.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('brew-timer-reset')));
    await tester.pump();
    expect(find.text('0:03'), findsOneWidget);
  });

  testWidgets('the brew page shows the guide, timer, tried and photo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const BrewDetailPage(brewId: 'brew_sencha'),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('brew-guide')));
    expect(find.text('75°C water'), findsOneWidget);
    expect(find.text('1 min'), findsOneWidget);
    expect(find.byKey(const ValueKey('brew-timer-start')), findsOneWidget);
    expect(find.textContaining('Japan'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('brew-tried')));
    await _settle(tester, find.textContaining('First tried'));
    expect(find.byKey(const ValueKey('brew-note')), findsOneWidget);
    expect(find.text('Add a photo (optional)'), findsOneWidget);
  });

  testWidgets('the share card fits both formats', (tester) async {
    final map = BrewMap(
      _atlas(),
      {'brew_matcha', 'brew_espresso', 'brew_rooibos'},
      {'brew_matcha': BrewTasting(DateTime(2026, 11, 2), note: 'Pune')},
    );
    for (final format in ShareCardFormat.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: BrewMapCard(map: map, format: format),
              ),
            ),
          ),
        ),
      );
      expect(find.text('3 cups tried'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
