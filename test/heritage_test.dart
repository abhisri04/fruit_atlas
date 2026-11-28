import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/achievement.dart';
import 'package:fruit_atlas/models/heritage_site.dart';
import 'package:fruit_atlas/models/india_location_registry.dart';
import 'package:fruit_atlas/models/share_highlight.dart';
import 'package:fruit_atlas/models/state_travel_status.dart';
import 'package:fruit_atlas/screens/heritage/heritage_detail_page.dart';
import 'package:fruit_atlas/screens/heritage/heritage_page.dart';
import 'package:fruit_atlas/screens/heritage/heritage_share_card.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/services/heritage_service.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/services/state_travel_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

HeritageAtlas _atlas() => HeritageAtlas.fromJson(
  jsonDecode(File('assets/data/heritage_sites.json').readAsStringSync())
      as Map<String, dynamic>,
);

Future<TravelStatus> _status(String stateId) async {
  final travel = StateTravelService();
  try {
    await travel.load();
    return travel.statusFor(stateId);
  } finally {
    travel.dispose();
  }
}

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
    HeritageService.resetCache();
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

  group('Heritage atlas', () {
    final atlas = _atlas();

    test('all 44 sites, with states the India Passport knows', () {
      expect(atlas.sites, hasLength(44));
      expect(atlas.sites.where((s) => s.kind == 'Natural'), hasLength(7));
      expect(atlas.sites.where((s) => s.kind == 'Mixed'), hasLength(1));
      for (final s in atlas.sites) {
        for (final st in s.states) {
          expect(
            IndiaLocationRegistry.allLocationIds,
            contains(st),
            reason: s.name,
          );
        }
        expect(s.highlights, isNotEmpty, reason: s.name);
        expect(s.season, isNotEmpty, reason: s.name);
        expect(s.gateway, isNotEmpty, reason: s.name);
        expect(s.year, inInclusiveRange(1983, atlas.listedUpTo));
      }
      expect(
        atlas.sites.map((s) => s.name),
        containsAll([
          'Taj Mahal',
          'Kaziranga National Park',
          'Group of Monuments at Hampi',
        ]),
      );
      expect(atlas.inState('karnataka').length, greaterThanOrEqualTo(4));
      expect(
        atlas.sites.where((s) => s.matches('lal qila')).single.name,
        'Red Fort Complex',
      );
      final text = File('assets/data/heritage_sites.json').readAsStringSync();
      expect(text, isNot(contains('₹')));
      expect(text.toLowerCase(), isNot(contains('ticket')));
    });

    test('the challenge is live under travel', () async {
      final c = (await const AssetDataService().loadChallenges()).singleWhere(
        (c) => c.id == 'india_heritage_sites',
      );
      expect(c.presentationType, 'heritage_trail');
      expect(c.categoryId, 'travel_exploration');
      expect(c.totalItems, 44);
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('- ${c.dataAsset}'),
      );
      expect(Achievement.forChallenge(c.id).first.threshold, 1);
    });
  });

  test('visiting a site stamps its states and leaves them stamped', () async {
    await HeritageService.setWantToGo(
      'heritage_mountain_railways_of_india',
      true,
    );
    await HeritageService.setVisited(
      'heritage_mountain_railways_of_india',
      true,
    );
    for (final st in ['west_bengal', 'tamil_nadu', 'himachal_pradesh']) {
      expect(await _status(st), TravelStatus.visited, reason: st);
    }
    // Visiting takes it off the want-to-go list.
    expect(await HeritageService.wantToGo(), isEmpty);
    expect(
      await ProgressService.getRewardedEventIds(),
      contains('completion:heritage:heritage_mountain_railways_of_india'),
    );

    await HeritageService.setNote(
      'heritage_mountain_railways_of_india',
      'Toy train to Darjeeling',
    );
    final moments = await LifeTimelineService().load();
    final m = moments.singleWhere(
      (m) => m.reference == 'heritage:heritage_mountain_railways_of_india',
    );
    expect(m.note, 'Toy train to Darjeeling');
    expect(m.section, 'Heritage Sites');

    await HeritageService.setVisited(
      'heritage_mountain_railways_of_india',
      false,
    );
    expect(await HeritageService.visitedIds(), isEmpty);
    expect(await _status('west_bengal'), TravelStatus.visited);
  });

  testWidgets('search, filters, by state and the want-to-go list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final challenge = (await tester.runAsync(
      () => const AssetDataService().loadChallenges(),
    ))!.singleWhere((c) => c.id == 'india_heritage_sites');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HeritagePage(challenge: challenge),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('heritage-count')));
    expect(find.text('44 sites · listed up to 2025'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('heritage-search')),
      'assam',
    );
    await tester.pump();
    expect(find.text('3 sites · listed up to 2025'), findsOneWidget);
    await tester.tap(
      find.byKey(
        const ValueKey('heritage-check-heritage_kaziranga_national_park'),
      ),
    );
    await _settle(tester, find.textContaining('1 of 44 seen'));
    expect(find.textContaining('in 1 state'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Want to go'));
    await tester.pump();
    expect(find.byKey(const ValueKey('heritage-wish-empty')), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'By state'));
    await tester.pump();
    expect(find.byKey(const ValueKey('heritage-state-assam')), findsOneWidget);
  });

  testWidgets('the site page plans a visit and logs it', (tester) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const HeritageDetailPage(siteId: 'heritage_taj_mahal'),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('heritage-plan')));
    expect(find.textContaining('Agra', findRichText: true), findsOneWidget);
    expect(
      find.textContaining('Stamps Uttar Pradesh in your India Passport'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('heritage-want')));
    await _settle(tester, find.byIcon(Icons.bookmark));
    expect(await tester.runAsync(HeritageService.wantToGo), {
      'heritage_taj_mahal',
    });

    await tester.tap(find.byKey(const ValueKey('heritage-visited')));
    await _settle(tester, find.textContaining('Visited '));
    expect(find.byKey(const ValueKey('heritage-note')), findsOneWidget);
    expect(find.text('Add a photo (optional)'), findsOneWidget);
    expect(find.byKey(const ValueKey('heritage-want')), findsNothing);
  });

  testWidgets('the trail card fits both formats', (tester) async {
    final atlas = _atlas();
    final trail = HeritageTrail(
      atlas,
      {'heritage_taj_mahal', 'heritage_kaziranga_national_park'},
      {'heritage_taj_mahal': HeritageVisit(DateTime(2026, 10, 4))},
    );
    expect(trail.states, {'uttar_pradesh', 'assam'});
    expect(trail.shareText(), contains("2 of India's 44"));
    for (final format in ShareCardFormat.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: HeritageTrailCard(trail: trail, format: format),
              ),
            ),
          ),
        ),
      );
      expect(find.text('2 of 44'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
