// ignore_for_file: invalid_use_of_visible_for_testing_member

// Renders the Watch section: hub, Watch Live, Cinema Classics and the
// ticket share card. Run each test alone (--plain-name) to avoid cached loads.
//
//   flutter test tool/screenshots/watch_test.dart --update-goldens
//
// Images land in tool/screenshots/shots/. Any overflow or other error is
// printed as "PROBLEM <screen>: ...".
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/screens/challenge/generic_checklist_challenge_page.dart';
import 'package:fruit_atlas/screens/hubs/category_hub_page.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/widgets/category_share_cards.dart';
import 'package:fruit_atlas/widgets/share_kit.dart';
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

var fresh = <String, Object>{
  'completed_watch_live_ids': [
    'watch_ganga_aarti_in_varanasi',
    'watch_kathakali',
  ],
  'completed_film_ids': [
    'film_pather_panchali_1955',
    'film_sholay_1975',
    'film_lagaan_2001',
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues(fresh);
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

  testWidgets('hub', (tester) async {
    await shoot(
      tester,
      'watch_hub',
      () async => const CategoryHubPage(categoryId: 'watch'),
      height: 1100,
    );
  });

  testWidgets('live', (tester) async {
    await shoot(
      tester,
      'watch_live',
      () async => GenericChecklistChallengePage(
        challenge: await challenge('watch_live'),
      ),
      height: 1500,
    );
  });

  testWidgets('films', (tester) async {
    await shoot(
      tester,
      'watch_films',
      () async => GenericChecklistChallengePage(
        challenge: await challenge('watch_films'),
      ),
      height: 1500,
    );
  });

  testWidgets('ticket', (tester) async {
    await shoot(
      tester,
      'watch_ticket',
      () async => Center(
        child: SizedBox(
          width: 390,
          height: 693,
          child: FittedBox(
            child: SizedBox(
              width: 1080,
              height: 1920,
              child: TicketShareCard(
                title: 'My Cinema Classics',
                subtitle: 'Indian Cinema Classics',
                theme: themeFor(const Color(0xFFB4442F), Icons.movie_outlined),
                done: const [
                  ShareTicket('Lagaan', '2001 · Hindi'),
                  ShareTicket('Sholay', '1975 · Hindi'),
                  ShareTicket('Pather Panchali', '1955 · Bengali'),
                ],
                total: 53,
                noun: 'film',
                nouns: 'films',
                kinds: 2,
                kindsLabel: 'Languages',
              ),
            ),
          ),
        ),
      ),
      height: 720,
    );
  });
}
