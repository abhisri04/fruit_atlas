import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/screens/my_life/privacy_page.dart';
import 'package:fruit_atlas/theme/app_theme.dart';

void main() {
  test('the privacy policy page ships with the web app', () {
    final html = File('web/privacy.html').readAsStringSync();
    expect(html, contains('<title>Privacy policy · TriJar</title>'));
    expect(html, contains('We don\'t'));
    expect(html, contains('trijar.app@gmail.com'));
    expect(
      PrivacyPage.policyUrl,
      'https://abhisri04.github.io/fruit_atlas/privacy.html',
    );
  });

  // The policy promises nothing leaves the device. If a package that can
  // send data is added, this fails so the policy is reviewed first.
  test('no network, analytics or ad packages without a policy update', () {
    // Line endings vary by checkout (CRLF on Windows), so compare LF.
    final pubspec = File('pubspec.yaml')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');
    final deps = RegExp(
      r'^dependencies:\n((?:  .*\n|\s*\n|  #.*\n)*)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1)!;
    final names = RegExp(
      r'^  ([a-z_]+):',
      multiLine: true,
    ).allMatches(deps).map((m) => m.group(1)!).toSet();
    // Firebase: accounts, backup, analytics and crash reports, all described
    // in web/privacy.html. Adding anything else that sends data must update
    // the policy (and this list).
    expect(names, {
      'flutter',
      'cupertino_icons',
      'shared_preferences',
      'share_plus',
      'image_picker',
      'firebase_core',
      'firebase_analytics',
      'firebase_auth',
      'cloud_firestore',
      'firebase_crashlytics',
      // Finds the app's private folder for photo files; sends nothing.
      'path_provider',
      // Android's own Google account picker for "Continue with Google";
      // hands the sign-in to Firebase Authentication, as the policy says.
      'google_sign_in',
    });
    // Collapse line breaks so wrapped phrases still match.
    final policy = File('web/privacy.html')
        .readAsStringSync()
        .replaceAll(RegExp(r'\s+'), ' ');
    for (final service in [
      'Firebase Authentication',
      'Cloud Firestore',
      'Google Analytics for Firebase',
      'Firebase Crashlytics',
    ]) {
      expect(policy, contains(service), reason: service);
    }
  });

  test('app icons are in place for every platform', () {
    for (final path in [
      'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png',
      'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png',
      'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
      'web/icons/Icon-512.png',
      'web/favicon.png',
      'docs/store/icon-512.png',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  testWidgets('privacy screen states the promise and the policy link', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const PrivacyPage()),
    );
    expect(find.text('TriJar and your data'), findsOneWidget);
    expect(find.text('Usage only if you allow it'), findsOneWidget);
    expect(find.text(PrivacyPage.policyUrl), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
