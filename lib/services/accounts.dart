import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analytics.dart';

/// The person signed in to save their jar.
class JarAccount {
  final String uid;
  final String email;
  final String? name;
  const JarAccount({this.uid = '', required this.email, this.name});
}

/// Why a sign-in didn't work, in words people understand.
class AccountException implements Exception {
  final String message;
  const AccountException(this.message);
  @override
  String toString() => message;
}

/// Sign-in and cloud backup. Firebase plugs in here once it is set up;
/// until then [available] is false and the app shows no sign-in at all.
abstract class AccountBackend {
  const AccountBackend();
  bool get available;
  JarAccount? get current;

  /// Called with the signed-in account (or null) whenever it changes.
  void listen(void Function(JarAccount?) onChange) {}
  Future<JarAccount?> signInWithGoogle();

  /// Signs in, or creates the account when [create] is true.
  Future<JarAccount?> signInWithEmail(
    String email,
    String password, {
    bool create = false,
  });
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();

  /// Deletes the account and everything saved in the cloud for it.
  Future<void> deleteAccount();
}

class NoAccounts extends AccountBackend {
  const NoAccounts();
  @override
  bool get available => false;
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

/// Optional sign-in ("Save your jar"). Everything works without it.
abstract final class Accounts {
  static AccountBackend backend = const NoAccounts();
  static final user = ValueNotifier<JarAccount?>(null);
  static const _snoozeKey = 'save_jar_snoozed_until_v1';

  /// Runs after someone signs in (cloud sync hooks in here).
  static Future<void> Function(JarAccount account)? onSignedIn;

  /// Runs before an account is deleted (cloud data is removed here).
  static Future<void> Function(JarAccount account)? onDeleting;

  /// Ask to save after this many things are logged.
  static const promptAfter = 3;

  static bool get available => backend.available;
  static bool get signedIn => user.value != null;

  static void start() {
    user.value = backend.current;
    backend.listen((account) => user.value = account);
  }

  static void refresh() => user.value = backend.current;

  static Future<bool> _signedIn(JarAccount? account, String method) async {
    user.value = account;
    if (account == null) return false;
    await Analytics.signedUp(method);
    await onSignedIn?.call(account);
    return true;
  }

  static Future<bool> signInWithGoogle() async =>
      _signedIn(await backend.signInWithGoogle(), 'google');

  static Future<bool> signInWithEmail(
    String email,
    String password, {
    bool create = false,
  }) async => _signedIn(
    await backend.signInWithEmail(email.trim(), password, create: create),
    'email',
  );

  static Future<void> sendPasswordReset(String email) =>
      backend.sendPasswordReset(email.trim());

  static Future<void> signOut() async {
    await backend.signOut();
    user.value = null;
  }

  static Future<void> deleteAccount() async {
    final account = user.value;
    if (account != null) await onDeleting?.call(account);
    await backend.deleteAccount();
    user.value = null;
  }

  /// Whether to show the "Save your jar" card, given how many things the
  /// person has logged. A "Later" quietly hides it for a week.
  static Future<bool> shouldPrompt(int logged, {DateTime? now}) async {
    if (!available || signedIn || logged < promptAfter) return false;
    final until = (await SharedPreferences.getInstance()).getString(_snoozeKey);
    if (until == null) return true;
    return (now ?? DateTime.now()).isAfter(DateTime.parse(until));
  }

  static Future<void> snooze({DateTime? now}) async {
    final until = (now ?? DateTime.now()).add(const Duration(days: 7));
    await (await SharedPreferences.getInstance()).setString(
      _snoozeKey,
      until.toIso8601String(),
    );
    await Analytics.saveJarPrompt('later');
  }
}
