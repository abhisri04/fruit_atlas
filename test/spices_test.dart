import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/achievement.dart';
import 'package:fruit_atlas/models/share_highlight.dart';
import 'package:fruit_atlas/models/spice.dart';
import 'package:fruit_atlas/screens/spices/spice_detail_page.dart';
import 'package:fruit_atlas/screens/spices/spice_share_card.dart';
import 'package:fruit_atlas/screens/spices/spices_page.dart';
import 'package:fruit_atlas/services/asset_data_service.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/services/spice_service.dart';
import 'package:fruit_atlas/services/world_passport_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

SpiceAtlas _atlas() => SpiceAtlas.fromJson(
  jsonDecode(File('assets/data/spices.json').readAsStringSync())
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
    SpiceService.resetCache();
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

  group('Spice atlas', () {
    final atlas = _atlas();

    test('38 spices and 8 blends, every blend made of known spices', () {
      expect(atlas.spices, hasLength(38));
      expect(atlas.blends, hasLength(8));
      for (final s in atlas.spices) {
        expect(atlas.parts, contains(s.part), reason: s.name);
        expect(s.native, isNotEmpty, reason: s.name);
        expect(s.tip, isNotEmpty, reason: s.name);
        for (final c in [...s.native, ...s.grown]) {
          expect(atlas.countries, contains(c), reason: '${s.name} $c');
        }
      }
      for (final b in atlas.blends) {
        expect(b.blendOf, isNotEmpty);
        for (final id in b.blendOf) {
          expect(atlas.byId(id), isNotNull, reason: '${b.name} $id');
        }
      }
      expect(
        atlas.spices.where((s) => s.matches('hing')).single.name,
        'Asafoetida',
      );
      final text = File('assets/data/spices.json').readAsStringSync();
      expect(text, isNot(contains('₹')));
      expect(text.toLowerCase(), isNot(contains('price')));
    });

    test('the spice box shows which blends you can mix', () {
      final panch = atlas.blends.singleWhere((b) => b.name == 'Panch phoron');
      final box = {
        'spice_fenugreek',
        'spice_nigella',
        'spice_cumin',
        'spice_mustard_seed',
      };
      expect(atlas.haveFor(panch, box), 4);
      expect(atlas.canMix(box), isEmpty);
      expect(
        atlas.canMix({...box, 'spice_fennel'}).map((b) => b.name),
        contains('Panch phoron'),
      );
      expect(atlas.blendsWith('spice_cumin').length, greaterThanOrEqualTo(5));
    });

    test('the challenge is live', () async {
      final c = (await const AssetDataService().loadChallenges()).singleWhere(
        (c) => c.id == 'world_spices',
      );
      expect(c.presentationType, 'spice_atlas');
      expect(c.totalItems, 46);
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('- ${c.dataAsset}'),
      );
      expect(Achievement.forChallenge(c.id).first.threshold, 1);
    });
  });

  test('cooking with a spice reaches the passport and the timeline', () async {
    await SpiceService.setUsed('spice_saffron', true);
    expect(
      await ProgressService.getRewardedEventIds(),
      contains('completion:spice:spice_saffron'),
    );
    await SpiceService.setNote('spice_saffron', 'Kesar kheer');
    final passport = await WorldPassportService.load();
    expect(
      passport.countries.singleWhere((c) => c.country.code == 'IR').spices,
      ['Saffron'],
    );
    final m = (await LifeTimelineService().load()).singleWhere(
      (m) => m.reference == 'spice:spice_saffron',
    );
    expect(m.note, 'Kesar kheer');
  });

  testWidgets('spices, blends and the spice box', (tester) async {
    tester.view.physicalSize = const Size(800, 3400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final challenge = (await tester.runAsync(
      () => const AssetDataService().loadChallenges(),
    ))!.singleWhere((c) => c.id == 'world_spices');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SpicesPage(challenge: challenge),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('spices-count')));
    expect(find.text('38 spices'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('spices-search')),
      'jeera',
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('spice-spice_cumin')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('spice-check-spice_cumin')));
    await _settle(tester, find.textContaining('1 cooked with'));

    await tester.tap(find.widgetWithText(ChoiceChip, 'My spice box'));
    await tester.pump();
    for (final id in [
      'spice_fenugreek',
      'spice_nigella',
      'spice_cumin',
      'spice_mustard_seed',
      'spice_fennel',
    ]) {
      await tester.tap(find.byKey(ValueKey('spice-box-$id')));
      await _settle(tester, find.byKey(const ValueKey('spice-box-summary')));
    }
    await _settle(tester, find.text('You can mix'));
    expect(find.textContaining('5 spices in your box'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('spice-spice_panch_phoron')),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Blends'));
    await tester.pump();
    expect(find.textContaining('you have 5 of 5 spices'), findsOneWidget);
  });

  testWidgets('a blend page shows its spices and your box', (tester) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => SpiceService.setInBox('spice_cumin', true));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const SpiceDetailPage(spiceId: 'spice_garam_masala'),
      ),
    );
    await _settle(tester, find.byKey(const ValueKey('blend-have')));
    expect(find.text('You have 1 of 9 in your spice box.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('blend-part-spice_cumin')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('spice-used')));
    await _settle(tester, find.textContaining('First cooked'));
    expect(find.text('Add a photo (optional)'), findsOneWidget);
  });

  testWidgets('the share card fits both formats', (tester) async {
    final rack = SpiceRack(
      _atlas(),
      {'spice_cumin', 'spice_saffron', 'spice_garam_masala'},
      {'spice_saffron': SpiceUse(DateTime(2026, 11, 2), note: 'Kheer')},
    );
    for (final format in ShareCardFormat.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: SpiceRackCard(rack: rack, format: format),
              ),
            ),
          ),
        ),
      );
      expect(find.text('3 spices cooked with'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
