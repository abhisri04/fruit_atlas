import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/share_highlight.dart';
import 'package:fruit_atlas/screens/my_life/year_review_page.dart';
import 'package:fruit_atlas/services/drink_mix_service.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/nut_service.dart';
import 'package:fruit_atlas/services/year_review.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:fruit_atlas/widgets/memories_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A year with a drink in March, two nuts in August and one in 2025.
Map<String, Object> _life() => {
  'meaningful_activity_events_v1': [
    '2025-06-01|nut:nut_pecan',
    '2026-03-03|mix:mix_virgin_mojito',
    '2026-08-02|nut:nut_cashew',
    '2026-08-20|nut:nut_almond',
  ],
  'completed_nut_ids': ['nut_cashew', 'nut_almond', 'nut_pecan'],
  'completed_mixed_drink_ids': ['mix_virgin_mojito'],
  'nut_tastings_v1': jsonEncode({
    'nut_pecan': {'at': '2025-06-01T10:00:00Z'},
    'nut_cashew': {'at': '2026-08-02T10:00:00Z'},
    'nut_almond': {'at': '2026-08-20T10:00:00Z'},
  }),
  'mixed_drinks_made_v1': jsonEncode({
    'mix_virgin_mojito': {'at': '2026-03-03T10:00:00Z'},
  }),
};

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
    SharedPreferences.setMockInitialValues(_life());
    NutService.resetCache();
    DrinkMixService.resetCache();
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

  test('a year: months, busiest month, firsts and new countries', () async {
    final r = await YearReview.load(2026);
    expect(r.moments, hasLength(3));
    expect(r.perMonth[2], 1);
    expect(r.perMonth[7], 2);
    expect(r.activeMonths, 2);
    expect(r.busiestMonth, (8, 2));
    // Nuts began in 2025, so only the drink is a first this year.
    expect(r.firsts.map((m) => m.title), ['Virgin Mojito']);
    // Cuba (the mojito) and India (cashew is from Brazil, almond from Iran).
    expect(r.newCountries, greaterThanOrEqualTo(2));
    expect(r.highlights.first, contains('August'));
    expect(r.shareText(), startsWith('My 2026: 3 moments, 1 first'));

    final all = await LifeTimelineService().load();
    expect(YearReview.years(all), [2026, 2025]);
    expect(YearReview.yearToOffer(all, DateTime(2026, 12, 20)), 2026);
    expect(YearReview.yearToOffer(all, DateTime(2027, 1, 10)), 2026);
    expect(YearReview.yearToOffer(all, DateTime(2026, 12, 3)), isNull);
    expect(YearReview.yearToOffer(all, DateTime(2026, 7, 1)), isNull);
  });

  testWidgets('the year page shows the strip, the firsts and a share', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const YearReviewPage(year: 2026),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('year-hero')));
    expect(find.text('3 moments'), findsOneWidget);
    expect(find.byType(MonthStrip), findsOneWidget);
    expect(find.text('Your year in firsts'), findsOneWidget);
    expect(find.byKey(const ValueKey('year-2025')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('year-share-button')));
    await _settle(tester, find.byKey(const ValueKey('card-share-action')));
    expect(find.text('My 2026'), findsWidgets);
  });

  testWidgets('late December offers the year on Home', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: MemoriesCard(
            today: DateTime(2026, 12, 20),
            startDelay: Duration.zero,
          ),
        ),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('memories-year')));
    expect(find.text('Your 2026 in review is ready'), findsOneWidget);
  });

  testWidgets('the year card fits both formats', (tester) async {
    final r = (await tester.runAsync(() => YearReview.load(2026)))!;
    for (final format in ShareCardFormat.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: YearCard(review: r, format: format),
              ),
            ),
          ),
        ),
      );
      expect(find.text('My 2026'), findsOneWidget);
      expect(find.text('3 moments'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
