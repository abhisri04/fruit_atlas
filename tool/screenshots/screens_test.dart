// ignore_for_file: invalid_use_of_visible_for_testing_member

// Renders key screens at phone width with real fonts, for a visual check.
//
//   flutter test tool/screenshots/screens_test.dart --update-goldens
//
// Images land in tool/screenshots/shots/. Any overflow or other error is
// printed as "PROBLEM <screen>: ...".
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/screens/birds/bird_detail_page.dart';
import 'package:fruit_atlas/screens/birds/birds_page.dart';
import 'package:fruit_atlas/screens/brews/brew_detail_page.dart';
import 'package:fruit_atlas/screens/brews/brews_page.dart';
import 'package:fruit_atlas/screens/discover/discover_page.dart';
import 'package:fruit_atlas/screens/heritage/heritage_detail_page.dart';
import 'package:fruit_atlas/screens/heritage/heritage_page.dart';
import 'package:fruit_atlas/screens/my_life/life_timeline_view.dart';
import 'package:fruit_atlas/screens/my_life/world_passport_page.dart';
import 'package:fruit_atlas/screens/night_sky/night_sky_page.dart';
import 'package:fruit_atlas/screens/night_sky/sky_detail_page.dart';
import 'package:fruit_atlas/screens/phrases/phrases_page.dart';
import 'package:fruit_atlas/screens/spices/spice_detail_page.dart';
import 'package:fruit_atlas/screens/spices/spices_page.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _fonts =
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';

Future<void> _loadFonts() async {
  Future<ByteData> f(String name) async =>
      ByteData.sublistView(File('$_fonts/$name').readAsBytesSync());
  for (final family in ['Roboto', 'Georgia', 'Noto Serif']) {
    final loader = FontLoader(family);
    for (final w in [
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
      'roboto-black.ttf',
      'roboto-italic.ttf',
    ]) {
      loader.addFont(f(w));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(f('materialicons-regular.otf'));
  await icons.load();
}

Map<String, Object> _seed() => {
  'completed_brew_ids': ['brew_matcha', 'brew_espresso'],
  'completed_heritage_ids': ['heritage_taj_mahal'],
  'completed_bird_ids': ['bird_common_myna', 'bird_asian_koel'],
  'completed_sky_ids': ['sky_orion'],
  'completed_nut_ids': ['nut_cashew'],
  'completed_mixed_drink_ids': ['mix_virgin_mojito'],
  'meaningful_activity_events_v1': [
    '2026-10-03|mix:mix_virgin_mojito',
    '2026-11-02|nut:nut_cashew',
    '2026-11-20|brew:brew_matcha',
    '2026-11-21|heritage:heritage_taj_mahal',
    '2026-11-22|bird:bird_asian_koel',
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues(_seed());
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

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Future<Widget> Function() build, {
    double height = 2400,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(390 * 2, height * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final errors = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exceptionAsString());
    final page = (await tester.runAsync(build))!;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: Size(390, height),
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          home: page,
        ),
      ),
    );
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    FlutterError.onError = old;
    for (final e in errors.toSet()) {
      // ignore: avoid_print
      print('PROBLEM $name: ${e.split('\n').first}');
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('shots/$name.png'),
    );
  }

  Future<dynamic> challenge(String id) async =>
      (await const AssetDataService().loadChallenges()).singleWhere(
        (c) => c.id == id,
      );

  final today = DateTime(2026, 12, 1);

  testWidgets('screens', (tester) async {
    await shoot(tester, 'explore', () async => const DiscoverPage());
    await shoot(
      tester,
      'brews',
      () async => BrewsPage(challenge: await challenge('world_teas_coffees')),
    );
    await shoot(
      tester,
      'brew_detail',
      () async => const BrewDetailPage(brewId: 'brew_matcha'),
    );
    await shoot(
      tester,
      'heritage',
      () async =>
          HeritagePage(challenge: await challenge('india_heritage_sites')),
    );
    await shoot(
      tester,
      'heritage_detail',
      () async => const HeritageDetailPage(siteId: 'heritage_taj_mahal'),
    );
    await shoot(
      tester,
      'birds',
      () async =>
          BirdsPage(challenge: await challenge('india_birds'), today: today),
    );
    await shoot(
      tester,
      'bird_detail',
      () async => const BirdDetailPage(birdId: 'bird_great_hornbill'),
    );
    await shoot(
      tester,
      'night_sky',
      () async =>
          NightSkyPage(challenge: await challenge('night_sky'), today: today),
    );
    await shoot(
      tester,
      'sky_detail',
      () async => const SkyDetailPage(sightId: 'sky_geminids'),
    );
    await shoot(
      tester,
      'world_passport',
      () async => const WorldPassportPage(),
    );
    await shoot(
      tester,
      'timeline',
      () async => const Scaffold(
        body: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: LifeTimelineView(),
        ),
      ),
    );
    await shoot(
      tester,
      'spices',
      () async => SpicesPage(challenge: await challenge('world_spices')),
    );
    await shoot(
      tester,
      'spice_blend',
      () async => const SpiceDetailPage(spiceId: 'spice_garam_masala'),
    );
    await shoot(
      tester,
      'phrases',
      () async => PhrasesPage(challenge: await challenge('learn_phrases')),
    );
    await shoot(
      tester,
      'language',
      () async => const LanguagePage(languageId: 'phrase_tamil'),
    );
    // Large text: the same pages with text at 130%.
    await shoot(
      tester,
      'bird_detail_large_text',
      () async => const BirdDetailPage(birdId: 'bird_great_hornbill'),
      textScale: 1.3,
    );
    await shoot(
      tester,
      'night_sky_large_text',
      () async =>
          NightSkyPage(challenge: await challenge('night_sky'), today: today),
      textScale: 1.3,
    );
  });
}
