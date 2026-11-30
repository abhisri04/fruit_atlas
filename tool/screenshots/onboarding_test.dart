// ignore_for_file: invalid_use_of_visible_for_testing_member

// Renders what a brand-new person sees: the welcome and their first Home.
//
//   flutter test tool/screenshots/onboarding_test.dart --update-goldens
//
// Images land in tool/screenshots/shots/. Any overflow or other error is
// printed as "PROBLEM <screen>: ...".
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/screens/discover/discover_page.dart';
import 'package:fruit_atlas/screens/home/home_page.dart';
import 'package:fruit_atlas/screens/welcome/welcome_page.dart';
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

var fresh = <String, Object>{};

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

  testWidgets('first explore', (tester) async {
    fresh = {
      'welcome_done_v1': true,
      'interests_v1': ['food', 'wellness'],
    };
    SharedPreferences.setMockInitialValues(fresh);
    await shoot(
      tester,
      'onboard_explore',
      () async => const DiscoverPage(),
      height: 3000,
    );
  });

  testWidgets('welcome interests', (tester) async {
    fresh = {};
    await shoot(
      tester,
      'onboard_welcome',
      () async => WelcomePage(onDone: () {}),
      height: 844,
    );
    await tester.tap(find.byKey(const ValueKey('welcome-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('welcome-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('interest-food')));
    await tester.tap(find.byKey(const ValueKey('interest-wellness')));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('shots/onboard_interests.png'),
    );
  });

  testWidgets('first home', (tester) async {
    fresh = {
      'welcome_done_v1': true,
      'interests_v1': ['food', 'wellness'],
    };
    SharedPreferences.setMockInitialValues(fresh);
    await shoot(
      tester,
      'onboard_home',
      () async => const HomePage(isActive: true),
      height: 3000,
    );
  });
}
