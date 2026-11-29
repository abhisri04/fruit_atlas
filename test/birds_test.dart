import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/achievement.dart';
import 'package:fruit_atlas/models/bird.dart';
import 'package:fruit_atlas/models/share_highlight.dart';
import 'package:fruit_atlas/screens/birds/bird_detail_page.dart';
import 'package:fruit_atlas/screens/birds/bird_share_card.dart';
import 'package:fruit_atlas/screens/birds/birds_page.dart';
import 'package:fruit_atlas/screens/heritage/heritage_detail_page.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/services/bird_service.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

BirdAtlas _atlas() => BirdAtlas.fromJson(
  jsonDecode(File('assets/data/birds.json').readAsStringSync())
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
    BirdService.resetCache();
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

  group('Bird atlas', () {
    final atlas = _atlas();

    test('87 birds, every one with a name, a call and a season', () {
      expect(atlas.birds, hasLength(87));
      expect(atlas.birds.map((b) => b.id).toSet(), hasLength(87));
      for (final b in atlas.birds) {
        expect(b.local, isNotEmpty, reason: b.name);
        expect(b.call, isNotEmpty, reason: b.name);
        expect(b.identify, isNotEmpty, reason: b.name);
        expect(atlas.groups, contains(b.group));
        expect(atlas.seasons, contains(b.season));
        expect(atlas.statuses, contains(b.status));
        expect(b.months, isNotEmpty);
      }
      for (final n in ['House Sparrow', 'Indian Peafowl', 'Great Hornbill']) {
        expect(atlas.birds.map((b) => b.name), contains(n));
      }
      expect(
        atlas.birds.where((b) => b.matches('koyal')).single.name,
        'Asian Koel',
      );
      expect(
        atlas.birds.where((b) => b.isThreatened).length,
        greaterThanOrEqualTo(10),
      );
    });

    test('around now follows the season and the region', () {
      final pintail = atlas.birds.singleWhere(
        (b) => b.name == 'Northern Pintail',
      );
      expect(pintail.monthsLabel, 'October to March');
      final january = atlas.aroundNow(Bird.allIndia, 1).map((b) => b.name);
      final june = atlas.aroundNow(Bird.allIndia, 6).map((b) => b.name);
      expect(january, contains('Northern Pintail'));
      expect(june, isNot(contains('Northern Pintail')));
      expect(june, contains('Indian Pitta'));
      final hills = atlas.aroundNow('Himalayas', 5).map((b) => b.name);
      expect(hills, contains('Himalayan Monal'));
      expect(hills, contains('House Sparrow'));
      expect(
        atlas.aroundNow('South', 5).map((b) => b.name),
        isNot(contains('Himalayan Monal')),
      );
    });

    test('the challenge is live under travel', () async {
      final c = (await const AssetDataService().loadChallenges()).singleWhere(
        (c) => c.id == 'india_birds',
      );
      expect(c.presentationType, 'bird_list');
      expect(c.totalItems, 87);
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('- ${c.dataAsset}'),
      );
      expect(Achievement.forChallenge(c.id).first.threshold, 1);
    });
  });

  test('spotting a bird is rewarded, noted and in the timeline', () async {
    await BirdService.setSeen('bird_asian_koel', true);
    expect(
      await ProgressService.getRewardedEventIds(),
      contains('completion:bird:bird_asian_koel'),
    );
    await BirdService.setNote('bird_asian_koel', 'Mango tree at Nani');
    final moments = await LifeTimelineService().load();
    final m = moments.singleWhere((m) => m.reference == 'bird:bird_asian_koel');
    expect(m.title, 'Asian Koel');
    expect(m.note, 'Mango tree at Nani');
    await BirdService.setRegion('South');
    expect(await BirdService.region(), 'South');
    await BirdService.setSeen('bird_asian_koel', false);
    expect(await BirdService.seenIds(), isEmpty);
  });

  testWidgets('around now, region, search and my list', (tester) async {
    tester.view.physicalSize = const Size(800, 2800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final challenge = (await tester.runAsync(
      () => const AssetDataService().loadChallenges(),
    ))!.singleWhere((c) => c.id == 'india_birds');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BirdsPage(challenge: challenge, today: DateTime(2026, 6, 10)),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('birds-around-intro')));
    expect(find.textContaining('Birds you could see in June'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('bird-bird_northern_pintail')),
      findsNothing,
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Himalayas'));
    await tester.pump();
    expect(find.textContaining('in the Himalayas'), findsOneWidget);
    expect(await tester.runAsync(BirdService.region), 'Himalayas');

    await tester.tap(find.widgetWithText(ChoiceChip, 'All birds'));
    await tester.pump();
    expect(find.text('87 birds'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('birds-search')), 'myna');
    await tester.pump();
    expect(find.text('1 bird'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('bird-check-bird_common_myna')));
    await _settle(tester, find.textContaining('1 bird spotted'));

    await tester.enterText(find.byKey(const ValueKey('birds-search')), '');
    await tester.tap(find.widgetWithText(ChoiceChip, 'My list'));
    await tester.pump();
    expect(find.text('1 bird'), findsOneWidget);
    expect(find.byKey(const ValueKey('bird-bird_common_myna')), findsOneWidget);
  });

  testWidgets('a bird page shows its call, places and protection note', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const BirdDetailPage(birdId: 'bird_great_hornbill'),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('bird-seen')));
    expect(find.byKey(const ValueKey('bird-threatened')), findsOneWidget);
    expect(find.text('Listen for'), findsOneWidget);
    expect(find.textContaining('Watch from a distance'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('bird-seen')));
    await _settle(tester, find.textContaining('First spotted'));
    expect(find.text('Add a photo (optional)'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('bird-place-heritage_western_ghats')),
    );
    await _settle(tester, find.byType(HeritageDetailPage));
    expect(find.byType(HeritageDetailPage), findsOneWidget);
  });

  testWidgets('the bird list card fits both formats', (tester) async {
    final list = BirdList(
      _atlas(),
      {'bird_house_sparrow', 'bird_asian_koel', 'bird_osprey'},
      {'bird_osprey': BirdSighting(DateTime(2026, 1, 4))},
    );
    expect(list.habitats.length, 2);
    for (final format in ShareCardFormat.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: BirdListCard(list: list, format: format),
              ),
            ),
          ),
        ),
      );
      expect(find.text('3 birds spotted'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
