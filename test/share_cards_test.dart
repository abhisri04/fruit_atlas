import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/share_highlight.dart';
import 'package:fruit_atlas/screens/challenge/generic_checklist_challenge_page.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:fruit_atlas/widgets/category_share_cards.dart';
import 'package:fruit_atlas/widgets/share_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _settle(WidgetTester tester, Finder until) async {
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    if (until.evaluate().isNotEmpty) return;
  }
}

Future<void> _pumpCard(WidgetTester tester, Widget card) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(child: SizedBox(width: 360, child: card)),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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

  test('stamp labels split only between words', () {
    expect(stampLines('CINDERELLA'), 'CINDERELLA');
    expect(stampLines('VIRGIN PINA COLADA'), 'VIRGIN\nPINA COLADA');
    expect(stampLines('ROSE RINGED PARAKEET'), 'ROSE RINGED\nPARAKEET');
  });

  testWidgets('collection, map and book cards fit both formats', (
    tester,
  ) async {
    final theme = themeFor(Colors.purple, Icons.self_improvement);
    for (final format in ShareCardFormat.values) {
      await _pumpCard(
        tester,
        CollectionShareCard(
          format: format,
          title: 'My Yoga Poses',
          subtitle: 'Learn Yoga Poses',
          theme: theme,
          done: const ['Tree Pose', 'Cobra Pose', 'Downward-Facing Dog'],
          total: 132,
          verb: 'learned',
          noun: 'pose',
          nouns: 'poses',
          kinds: 2,
        ),
      );
      expect(find.text('3 poses learned'), findsWidgets);
      expect(tester.takeException(), isNull);

      await _pumpCard(
        tester,
        IndiaMapShareCard(
          format: format,
          title: 'My Fruits of India',
          subtitle: 'Fruits I have tasted',
          theme: theme,
          regions: const [],
          states: const {'kerala'},
          ringTitle: '4 fruits tasted',
          fallback: const ['Mango', 'Jackfruit', 'Banana', 'Guava'],
          stats: const [ShareStat('4', 'Fruits'), ShareStat('1', 'States')],
        ),
      );
      expect(find.text('4 fruits tasted'), findsWidgets);
      expect(tester.takeException(), isNull);

      await _pumpCard(
        tester,
        BooksShareCard(
          format: format,
          titles: const [
            'Godaan', 'Malgudi Days', 'The Guide', 'Gitanjali', //
            'Train to Pakistan', 'Wings of Fire', 'Raag Darbari',
            'The Little Prince', 'Pride and Prejudice',
          ],
          total: 1000,
          authors: 9,
          languages: 2,
        ),
      );
      expect(find.text('9 books read'), findsWidgets);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('every collection page can share what you have done', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final challenge = (await tester.runAsync(
      () => const AssetDataService().loadChallenges(),
    ))!.singleWhere((c) => c.id == 'play_great_games');
    final items = (await tester.runAsync(
      () => const AssetDataService().loadChallengeItems(challenge),
    ))!;
    await tester.runAsync(
      () => ProgressService.setChallengeItemIds(challenge.progressKey, {
        items.first.id,
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: GenericChecklistChallengePage(challenge: challenge),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('collection-share')));
    await tester.tap(find.byKey(const ValueKey('collection-share')));
    await tester.pumpAndSettle();
    expect(find.text('My ${challenge.compactTitle}'), findsOneWidget);
    expect(find.byKey(const ValueKey('card-share-action')), findsOneWidget);
    expect(find.textContaining('1 game'), findsWidgets);
  });
}
