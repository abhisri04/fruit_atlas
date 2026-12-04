// ignore_for_file: invalid_use_of_visible_for_testing_member

// Renders "Save your jar" and the analytics question with stand-in backends.
//
//   flutter test tool/screenshots/accounts_test.dart --update-goldens
//
// Images land in tool/screenshots/shots/. Any overflow or other error is
// printed as "PROBLEM <screen>: ...".
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/services/accounts.dart';
import 'package:fruit_atlas/services/analytics.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:fruit_atlas/widgets/save_jar.dart';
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

class _Accounts extends AccountBackend {
  @override
  bool get available => true;
  @override
  JarAccount? get current => null;
  @override
  Future<JarAccount?> signInWithGoogle() async => null;
  @override
  Future<JarAccount?> signInWithEmail(
    String email,
    String password, {
    bool create = false,
  }) async => null;
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<void> deleteAccount() async {}
}

class _Sink extends AnalyticsSink {
  @override
  bool get available => true;
  @override
  Future<void> log(String name, Map<String, Object> params) async {}
  @override
  Future<void> setUserProperty(String name, String? value) async {}
  @override
  Future<void> setEnabled(bool enabled) async {}
}

class _Opens extends StatefulWidget {
  final Future<void> Function(BuildContext) open;
  final Widget body;
  const _Opens(this.open, this.body);
  @override
  State<_Opens> createState() => _OpensState();
}

class _OpensState extends State<_Opens> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(context));
  }

  @override
  Widget build(BuildContext context) => Scaffold(body: widget.body);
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

  setUp(() {
    Accounts.backend = _Accounts();
    Analytics.sink = _Sink();
  });

  testWidgets('card', (tester) async {
    await shoot(
      tester,
      'jar_card',
      () async => Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              SaveJarCard(logged: 4, onLater: () {}),
              const SizedBox(height: 16),
              const JarAccountCard(),
            ],
          ),
        ),
      ),
      height: 520,
    );
  });

  testWidgets('sheet', (tester) async {
    await shoot(
      tester,
      'jar_sheet',
      () async => _Opens(showSaveJarSheet, const SizedBox()),
      height: 844,
    );
  });

  testWidgets('consent', (tester) async {
    await shoot(
      tester,
      'jar_consent',
      () async => _Opens(showAnalyticsConsentSheet, const SizedBox()),
      height: 844,
    );
  });
}
