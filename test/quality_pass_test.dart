import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/daily_discovery.dart';
import 'package:fruit_atlas/screens/discover/discover_page.dart';
import 'package:fruit_atlas/screens/fruit/fruit_details_page.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/services/daily_discovery_service.dart';
import 'package:fruit_atlas/services/log_photo_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:fruit_atlas/widgets/category_progress_ring.dart';
import 'package:fruit_atlas/widgets/log_photo_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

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
    SharedPreferences.setMockInitialValues({});
    LogPhotoService.resetCache();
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

  testWidgets('a fruit can be tasted from its own page, with a photo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = (await tester.runAsync(
      () => const AssetDataService().loadFruitData(),
    ))!;
    final mango = data.fruits.firstWhere((f) => f.name == 'Mango');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: FruitDetailsPage(fruit: mango, states: data.states),
      ),
    );
    await _settle(tester, find.text('I tasted this'));
    expect(find.textContaining('to try'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('fruit-tasted')));
    await _settle(tester, find.text('Tasted'));
    expect(
      await tester.runAsync(ProgressService.getCompletedFruitIds),
      contains(mango.id),
    );
    expect(find.text('Add a photo (optional)'), findsOneWidget);
  });

  testWidgets('the compact photo tile shows a small thumbnail', (tester) async {
    await tester.runAsync(
      () => LogPhotoService.setPhoto('yoga:yoga_tadasana', _png),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LogPhotoTile(reference: 'yoga:yoga_tadasana', compact: true),
        ),
      ),
    );
    await _settle(tester, find.text('Your photo'));
    expect(find.byKey(const ValueKey('log-photo-compact')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('log-photo-remove')));
    await _settle(tester, find.text('Add a photo (optional)'));
    expect(await tester.runAsync(LogPhotoService.references), isEmpty);
  });

  testWidgets('progress rings start with what there is, not a zero', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              CategoryProgressRing(
                icon: Icons.book,
                label: 'Books',
                completed: 0,
                total: 1000,
                accent: Colors.brown,
              ),
              CategoryProgressRing(
                icon: Icons.book,
                label: 'Fruits',
                completed: 3,
                total: 115,
                accent: Colors.orange,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('1000 to explore'), findsOneWidget);
    expect(find.text('3 of 115'), findsOneWidget);
  });

  testWidgets('Explore groups collections and never shows "0 of"', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'completed_bird_ids': ['bird_common_myna'],
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const DiscoverPage(dailyDiscoveryService: _NoDiscoveries()),
      ),
    );
    await _settle(
      tester,
      find.byKey(const ValueKey('explore-count-explore_great_books')),
    );
    expect(
      find.byKey(const ValueKey('explore-group-Food & Drink')),
      findsOneWidget,
    );
    expect(find.text('1000 books'), findsOneWidget);
    expect(find.text('1 spotted'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^0 of ')), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('explore-shortcut-travel_exploration')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(const ValueKey('explore-group-Food & Drink')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('explore-category-india_birds')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('explore-category-explore_great_books')),
      findsNothing,
    );
  });
}
