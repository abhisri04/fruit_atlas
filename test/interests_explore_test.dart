// Separate from interests_test.dart: Explore must load in a fresh isolate,
// because some catalogues cache their first load in a static.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/daily_discovery.dart';
import 'package:fruit_atlas/screens/discover/discover_page.dart';
import 'package:fruit_atlas/services/daily_discovery_service.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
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

  testWidgets('Explore leads with a "Picked for you" group', (tester) async {
    SharedPreferences.setMockInitialValues({
      'interests_v1': ['nature'],
    });
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const DiscoverPage(dailyDiscoveryService: _NoDiscoveries()),
      ),
    );
    final group = find.byKey(const ValueKey('explore-group-Picked for you'));
    await _settle(tester, find.text('Explore by category'));
    await _settle(tester, group);
    expect(group, findsOneWidget);
    final first = tester.getTopLeft(group);
    final food = find.byKey(const ValueKey('explore-group-Food & Drink'));
    if (food.evaluate().isNotEmpty) {
      expect(first.dy, lessThan(tester.getTopLeft(food).dy));
    }
  });

  testWidgets('no "Picked for you" when someone skipped', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const DiscoverPage(dailyDiscoveryService: _NoDiscoveries()),
      ),
    );
    await _settle(tester, find.text('Explore by category'));
    expect(
      find.byKey(const ValueKey('explore-group-Picked for you')),
      findsNothing,
    );
  });
}
