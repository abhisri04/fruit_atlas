import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/achievement.dart';
import 'package:fruit_atlas/models/phrase.dart';
import 'package:fruit_atlas/models/share_highlight.dart';
import 'package:fruit_atlas/screens/phrases/phrase_share_card.dart';
import 'package:fruit_atlas/screens/phrases/phrases_page.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/services/global_search_service.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/phrase_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

PhraseBook _book() => PhraseBook.fromJson(
  jsonDecode(File('assets/data/phrases.json').readAsStringSync())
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
    PhraseService.resetCache();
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

  group('Phrase book', () {
    final book = _book();

    test('14 languages, the same 6 phrases in each, in their own script', () {
      expect(book.languages, hasLength(14));
      expect(book.phrases, hasLength(84));
      for (final l in book.languages) {
        expect(l.phrases.map((p) => p.key), book.keys.map((k) => k.$1));
        for (final p in l.phrases) {
          expect(p.text, isNotEmpty);
          expect(p.said, isNotEmpty);
          // The script text isn't just English letters.
          expect(
            RegExp(r'^[\x00-\x7F]+$').hasMatch(p.text),
            isFalse,
            reason: '${l.name} ${p.key}',
          );
        }
      }
      final thanks = book.sayingAll('thank_you').map((p) => p.said);
      expect(thanks, containsAll(['Nandri', 'Shukriya', 'Dhanyavaad']));
    });

    test('the challenge is live, and phrases are searchable', () async {
      final c = (await const AssetDataService().loadChallenges()).singleWhere(
        (c) => c.id == 'learn_phrases',
      );
      expect(c.presentationType, 'phrase_book');
      expect(c.totalItems, 84);
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('- ${c.dataAsset}'),
      );
      expect(Achievement.forChallenge(c.id).first.threshold, 1);
      final search = GlobalSearchService();
      await search.load();
      expect(
        search.search('vanakkam').map((r) => r.title),
        contains('Hello in Tamil'),
      );
    });
  });

  test('a learned phrase is rewarded and lands in the timeline', () async {
    await PhraseService.setLearned('phrase_tamil__thank_you', true);
    expect(
      await ProgressService.getRewardedEventIds(),
      contains('completion:phrase:phrase_tamil__thank_you'),
    );
    final m = (await LifeTimelineService().load()).singleWhere(
      (m) => m.reference == 'phrase:phrase_tamil__thank_you',
    );
    expect(m.title, 'Thank you in Tamil');
    expect(m.section, 'Phrases');
  });

  testWidgets('languages, one phrase in every language, and a language', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final challenge = (await tester.runAsync(
      () => const AssetDataService().loadChallenges(),
    ))!.singleWhere((c) => c.id == 'learn_phrases');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PhrasesPage(challenge: challenge, random: Random(1)),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('language-phrase_tamil')));
    expect(find.textContaining('6 phrases'), findsWidgets);

    await tester.tap(
      find.widgetWithText(ChoiceChip, 'One phrase, every language'),
    );
    await tester.pump();
    expect(find.text('வணக்கம்'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Thank you'));
    await tester.pump();
    expect(find.text('നന്ദി'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('phrase-check-phrase_malayalam__thank_you')),
    );
    await _settle(tester, find.textContaining('1 phrase in 1 language'));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Languages'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('language-phrase_punjabi')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('language-own-name')), findsOneWidget);
    expect(find.text('ਸਤ ਸ੍ਰੀ ਅਕਾਲ'), findsOneWidget);
  });

  testWidgets('flashcards reveal the answer and record what you knew', (
    tester,
  ) async {
    final book = _book();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PracticePage(
          phrases: book.language('phrase_hindi')!.phrases,
          rounds: 2,
          random: Random(3),
        ),
      ),
    );
    for (var i = 0; i < 2; i++) {
      expect(find.byKey(const ValueKey('practice-answer')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('practice-reveal')));
      await tester.pump();
      expect(find.byKey(const ValueKey('practice-answer')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('practice-knew')));
      await _settle(
        tester,
        find.byKey(ValueKey(i == 0 ? 'practice-card' : 'practice-done')),
      );
    }
    expect(find.text('You knew 2 phrases'), findsOneWidget);
    expect(await tester.runAsync(PhraseService.learnedIds), hasLength(2));
  });

  testWidgets('the share card fits both formats', (tester) async {
    final log = PhraseLog(_book(), {
      'phrase_tamil__hello',
      'phrase_hindi__thank_you',
      'phrase_bengali__hello',
    });
    expect(log.shareText(), contains('3 phrases in 3 Indian languages'));
    for (final format in ShareCardFormat.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: PhraseLogCard(log: log, format: format),
              ),
            ),
          ),
        ),
      );
      expect(find.text('3 languages'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
