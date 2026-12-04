import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/daily_discovery.dart';
import 'package:fruit_atlas/screens/home/home_page.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/services/challenge_groups.dart';
import 'package:fruit_atlas/services/daily_discovery_service.dart';
import 'package:fruit_atlas/services/user_profile_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:fruit_atlas/widgets/quest_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoDiscoveries extends DailyDiscoveryService {
  const _NoDiscoveries();

  @override
  Future<List<DailyDiscovery>> buildEligiblePool() async => const [];
}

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

  test('every interest points at real, active collections', () async {
    final active = {
      for (final c in await const AssetDataService().loadChallenges())
        if (c.status == 'active') c.id,
      gardenHubId,
      scentHubId,
      watchHubId,
    };
    final covered = <String>{};
    for (final interest in Interests.all) {
      expect(interest.challengeIds, isNotEmpty, reason: interest.id);
      for (final id in interest.challengeIds) {
        expect(active, contains(id), reason: '${interest.id} -> $id');
        covered.add(id);
      }
    }
    // Every top-level collection (except garden visits, reached from the
    // passport and the garden) belongs to some interest.
    final hubbed = {
      for (final c in await const AssetDataService().loadChallenges())
        if (isHubbedChallenge(c)) c.id,
    };
    for (final id in active.difference(hubbed)) {
      if (id == 'explore_garden_visits') continue;
      expect(covered, contains(id), reason: '$id has no interest');
    }
  });

  test('interests take turns, so the second one is not crowded out', () {
    final ids = Interests.interleaved(['food', 'wellness', 'nature']);
    expect(ids.take(4), [
      'explore_indian_dishes',
      'learn_yoga_poses',
      'india_birds',
      'taste_fruits_of_india',
    ]);
    expect(ids.toSet().length, ids.length);
    expect(Interests.interleaved(['nope']), isEmpty);
  });

  test('picked ignores unknown ids; skipping falls back to defaults', () async {
    SharedPreferences.setMockInitialValues({
      'interests_v1': ['food', 'retired_interest'],
    });
    expect(await UserProfileService.picked(), ['food']);
    SharedPreferences.setMockInitialValues({});
    expect(await UserProfileService.picked(), isEmpty);
    expect(await UserProfileService.interests(), Interests.defaults);
  });

  testWidgets('a new person sees their interests first, and can edit them', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'welcome_done_v1': true,
      'interests_v1': ['food', 'wellness'],
    });
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const HomePage(dailyDiscoveryService: _NoDiscoveries()),
      ),
    );
    await _settle(
      tester,
      find.byKey(const ValueKey('quick-explore-learn_yoga_poses')),
    );
    // Yoga shows even though Food has seven collections.
    expect(
      find.byKey(const ValueKey('quick-explore-explore_indian_dishes')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('quick-explore-learn_yoga_poses')),
      findsOneWidget,
    );
    expect(find.text('Start here'), findsOneWidget);
    expect(
      find.textContaining('For you: Food & drink · Yoga & wellness'),
      findsOneWidget,
    );
    // Above the quest, so it's the first thing a new person sees.
    final forYou = tester.getTopLeft(
      find.byKey(const ValueKey('home-for-you')),
    );
    final quest = tester.getTopLeft(find.byType(QuestCard));
    expect(forYou.dy, lessThan(quest.dy));

    // Change interests from Home.
    await tester.tap(find.byKey(const ValueKey('edit-interests')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('interest-food')));
    await tester.tap(find.byKey(const ValueKey('interest-nature')));
    await tester.pump();
    expect(find.text('Save (2 picked)'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const ValueKey('interests-save')));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await _settle(
      tester,
      find.byKey(const ValueKey('quick-explore-india_birds')),
    );
    expect(
      find.byKey(const ValueKey('quick-explore-india_birds')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('quick-explore-explore_indian_dishes')),
      findsNothing,
    );
    await tester.runAsync(() async {
      expect(await UserProfileService.picked(), ['wellness', 'nature']);
    });
  });
}
