import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/screens/my_life/photo_credits_page.dart';
import 'package:fruit_atlas/services/photo_credits.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:fruit_atlas/widgets/photo_credit_line.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    rootBundle.clear();
    PhotoCredits.resetForTest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final name = utf8.decode(message!.buffer.asUint8List());
          final file = File(name);
          return file.existsSync()
              ? ByteData.sublistView(file.readAsBytesSync())
              : null;
        });
  });

  test('every bundled photo that needs credit has one', () {
    final credits = (jsonDecode(
      File('assets/data/photo_credits.json').readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    final credited = {for (final c in credits) c['item_id'] as String};
    // Fruits: every photo that ships is approved and credited.
    for (final file in Directory('assets/images/fruits').listSync()) {
      final name = file.uri.pathSegments.last;
      if (!name.endsWith('.webp')) continue;
      expect(credited, contains(name.replaceAll('.webp', '')), reason: name);
    }
    // Birds and heritage sites.
    final items = jsonDecode(
      File('assets/data/item_photos.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final id in items.keys) {
      expect(credited, contains(id), reason: id);
    }
    for (final c in credits) {
      expect(c['creator'], isNotEmpty, reason: c['item_id']);
      expect(c['license'], isNotEmpty, reason: c['item_id']);
      expect(
        (c['license_url'] as String).startsWith('https://'),
        isTrue,
        reason: c['item_id'],
      );
    }
  });

  Future<void> settle(WidgetTester tester, Finder until) async {
    for (var i = 0; i < 60 && until.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
    }
  }

  testWidgets('credits page lists and searches photographers', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const PhotoCreditsPage()),
    );
    await settle(tester, find.text('Fruits'));
    expect(find.text('Fruits'), findsOneWidget);
    expect(find.textContaining('Yoga pose images'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('credits-search')), 'taj');
    await tester.pump();
    expect(find.text('Taj Mahal'), findsOneWidget);
    expect(find.text('Heritage Sites'), findsOneWidget);
    expect(find.text('Fruits'), findsNothing);
  });

  testWidgets('a fruit photo shows its credit line', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PhotoCreditLine(itemId: 'FR001')),
      ),
    );
    final line = find.byKey(const ValueKey('photo-credit-FR001'));
    await settle(tester, line);
    expect(find.textContaining('Photo: '), findsOneWidget);
  });

  testWidgets('no credit line for a photo without one', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PhotoCreditLine(itemId: 'FR069')),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
    }
    expect(find.textContaining('Photo: '), findsNothing);
  });
}
