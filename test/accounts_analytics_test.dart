import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/services/accounts.dart';
import 'package:fruit_atlas/services/analytics.dart';
import 'package:fruit_atlas/theme/app_theme.dart';
import 'package:fruit_atlas/widgets/save_jar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingSink extends AnalyticsSink {
  final events = <(String, Map<String, Object>)>[];
  final props = <String, String?>{};
  bool enabled = false;
  @override
  bool get available => true;
  @override
  Future<void> log(String name, Map<String, Object> params) async =>
      events.add((name, params));
  @override
  Future<void> setUserProperty(String name, String? value) async =>
      props[name] = value;
  @override
  Future<void> setEnabled(bool enabled) async => this.enabled = enabled;
}

class _FakeAccounts extends AccountBackend {
  JarAccount? signedIn;
  bool deleted = false;
  @override
  bool get available => true;
  @override
  JarAccount? get current => signedIn;
  @override
  Future<JarAccount?> signInWithGoogle() async =>
      signedIn = const JarAccount(email: 'asha@example.com');
  @override
  Future<JarAccount?> signInWithEmail(
    String email,
    String password, {
    bool create = false,
  }) async => null;
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> signOut() async => signedIn = null;
  @override
  Future<void> deleteAccount() async {
    deleted = true;
    signedIn = null;
  }
}

void main() {
  late _RecordingSink sink;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sink = _RecordingSink();
    Analytics.sink = sink;
    await Analytics.init();
    Accounts.backend = const NoAccounts();
    Accounts.user.value = null;
  });

  tearDown(() {
    Analytics.sink = const NoAnalytics();
    Accounts.backend = const NoAccounts();
    Accounts.user.value = null;
  });

  test('nothing is measured before consent, or after a no', () async {
    expect(Analytics.shouldAsk, isTrue);
    await Analytics.itemLogged('bird:bird_peacock');
    expect(sink.events, isEmpty);
    await Analytics.setConsent(false);
    await Analytics.itemLogged('bird:bird_peacock');
    expect(sink.events, isEmpty);
    expect(sink.enabled, isFalse);
    expect(Analytics.shouldAsk, isFalse);
  });

  test('with consent, events say the kind of thing, never the item', () async {
    await Analytics.setConsent(true);
    expect(sink.enabled, isTrue);
    await Analytics.itemLogged('film:film_sholay_1975');
    await Analytics.photoAdded('bird:bird_peacock');
    await Analytics.interestsChosen(['food', 'nature']);
    final names = sink.events.map((e) => e.$1).toList();
    expect(names, containsAll(['analytics_allowed', 'item_logged']));
    final logged = sink.events.firstWhere((e) => e.$1 == 'item_logged');
    expect(logged.$2, {'kind': 'film'});
    expect(sink.events.toString(), isNot(contains('sholay')));
    expect(sink.events.toString(), isNot(contains('peacock')));
    expect(sink.props['interests'], 'food,nature');
  });

  test('without analytics set up, the app never asks', () async {
    Analytics.sink = const NoAnalytics();
    await Analytics.init();
    expect(Analytics.shouldAsk, isFalse);
  });

  test('"Save your jar" waits for a few logs and respects "Later"', () async {
    expect(await Accounts.shouldPrompt(10), isFalse, reason: 'not set up');
    Accounts.backend = _FakeAccounts();
    expect(await Accounts.shouldPrompt(2), isFalse);
    expect(await Accounts.shouldPrompt(3), isTrue);
    final now = DateTime(2026, 12, 2);
    await Accounts.snooze(now: now);
    expect(
      await Accounts.shouldPrompt(5, now: now.add(const Duration(days: 3))),
      isFalse,
    );
    expect(
      await Accounts.shouldPrompt(5, now: now.add(const Duration(days: 8))),
      isTrue,
    );
    await Accounts.signInWithGoogle();
    expect(await Accounts.shouldPrompt(5), isFalse, reason: 'signed in');
  });

  testWidgets('sign-in needs the 18+ box, then Google signs in', (
    tester,
  ) async {
    final fake = _FakeAccounts();
    Accounts.backend = fake;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showSaveJarSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final google = find.byKey(const ValueKey('save-jar-google'));
    expect(tester.widget<FilledButton>(google).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('save-jar-adult')));
    await tester.pump();
    expect(tester.widget<FilledButton>(google).onPressed, isNotNull);
    await tester.runAsync(() async {
      await tester.tap(google);
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();
    expect(Accounts.user.value?.email, 'asha@example.com');
  });

  testWidgets('account card hides until sign-in is set up, then can delete', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: JarAccountCard()),
      ),
    );
    expect(find.byKey(const ValueKey('jar-account-card')), findsNothing);

    final fake = _FakeAccounts()
      ..signedIn = const JarAccount(email: 'asha@example.com');
    Accounts.backend = fake;
    Accounts.refresh();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: JarAccountCard()),
      ),
    );
    expect(find.text('Your jar is saved'), findsOneWidget);
    expect(find.text('asha@example.com'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('jar-account-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const ValueKey('account-delete-confirm')));
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();
    expect(fake.deleted, isTrue);
    expect(find.text('Save your jar'), findsOneWidget);
  });
}
