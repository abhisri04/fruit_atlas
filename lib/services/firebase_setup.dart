import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';
import 'accounts.dart';
import 'analytics.dart';
import 'jar_sync.dart';

/// Connects TriJar to Firebase: analytics and crash reports (only after the
/// person allows them), optional sign-in, and the cloud copy of the jar.
/// If Firebase can't start (offline first launch, for example) the app
/// still works fully on the device.
Future<void> setupFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    return;
  }
  Analytics.sink = FirebaseAnalyticsSink();
  Accounts.backend = FirebaseAccounts();
  JarSync.cloud = const FirestoreJarCloud();
  Accounts.onSignedIn = (account) => JarSync.pullAndMerge(account.uid);
  Accounts.onDeleting = (account) => JarSync.deleteCloudCopy(account.uid);
  Accounts.start();
  if (!kIsWeb) {
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }
}

class FirebaseAnalyticsSink extends AnalyticsSink {
  final _analytics = FirebaseAnalytics.instance;

  @override
  bool get available => true;

  @override
  Future<void> log(String name, Map<String, Object> params) =>
      _analytics.logEvent(name: name, parameters: params);

  @override
  Future<void> setUserProperty(String name, String? value) =>
      _analytics.setUserProperty(name: name, value: value);

  @override
  Future<void> setEnabled(bool enabled) async {
    await _analytics.setAnalyticsCollectionEnabled(enabled);
    if (!kIsWeb) {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        enabled,
      );
    }
  }
}

class FirebaseAccounts extends AccountBackend {
  final _auth = FirebaseAuth.instance;

  static JarAccount? _from(User? user) => user == null
      ? null
      : JarAccount(
          uid: user.uid,
          email: user.email ?? '',
          name: user.displayName,
        );

  @override
  bool get available => true;

  @override
  JarAccount? get current => _from(_auth.currentUser);

  @override
  void listen(void Function(JarAccount?) onChange) =>
      _auth.authStateChanges().listen((user) => onChange(_from(user)));

  /// The "web client" Firebase made for Google sign-in; Android's account
  /// picker needs it to hand back a token Firebase accepts.
  static const _webClientId =
      '724078329247-1eq6r8grcbi8sf13c35oa2m6dfg7hrfi.apps.googleusercontent.com';

  static bool get _nativeGoogle =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void>? _googleReady;

  @override
  Future<JarAccount?> signInWithGoogle() async {
    try {
      if (_nativeGoogle) return _from((await _googleOnAndroid()).user);
      final provider = GoogleAuthProvider()..addScope('email');
      final result = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
      return _from(result.user);
    } on FirebaseAuthException catch (e) {
      throw AccountException(_message(e));
    } on GoogleSignInException catch (e) {
      throw AccountException(
        e.code == GoogleSignInExceptionCode.canceled
            ? 'Sign-in was cancelled.'
            : 'Couldn\'t sign in with Google. Please try again. '
                  '(${e.code.name})',
      );
    }
  }

  /// Android's own account sheet: pick an account and you're straight back
  /// in TriJar, with no browser page in between.
  Future<UserCredential> _googleOnAndroid() async {
    final google = GoogleSignIn.instance;
    try {
      await (_googleReady ??= google.initialize(serverClientId: _webClientId));
    } catch (_) {
      _googleReady = null;
      rethrow;
    }
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw FirebaseAuthException(code: 'missing-id-token');
    }
    return _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
  }

  @override
  Future<JarAccount?> signInWithEmail(
    String email,
    String password, {
    bool create = false,
  }) async {
    try {
      final result = create
          ? await _auth.createUserWithEmailAndPassword(
              email: email,
              password: password,
            )
          : await _auth.signInWithEmailAndPassword(
              email: email,
              password: password,
            );
      return _from(result.user);
    } on FirebaseAuthException catch (e) {
      throw AccountException(_message(e));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AccountException(_message(e));
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    // So the account picker asks again next time instead of reusing it.
    if (_nativeGoogle && _googleReady != null) {
      await GoogleSignIn.instance.signOut().catchError((_) {});
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _auth.currentUser?.delete();
    } on FirebaseAuthException catch (e) {
      throw AccountException(_message(e));
    }
  }

  static String _message(FirebaseAuthException e) => switch (e.code) {
    'invalid-email' => 'That email address doesn\'t look right.',
    'email-already-in-use' =>
      'There\'s already an account with this email. Sign in instead.',
    'weak-password' => 'Use a password of at least 6 characters.',
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Email or password is incorrect.',
    'too-many-requests' => 'Too many tries. Please wait a minute.',
    'network-request-failed' => 'No internet connection. Try again.',
    'requires-recent-login' =>
      'For your safety, sign out and sign in again, then delete.',
    'popup-closed-by-user' ||
    'web-context-canceled' => 'Sign-in was cancelled.',
    // The code helps work out what went wrong if someone reports it.
    _ => 'Couldn\'t sign in. Please try again. (${e.code})',
  };
}

/// One document per person: users/{uid}, readable only by them.
class FirestoreJarCloud extends JarCloud {
  const FirestoreJarCloud();

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  @override
  Future<Map<String, Object?>?> read(String uid) async {
    final snap = await _doc(uid).get();
    final prefs = snap.data()?['prefs'];
    return prefs is Map ? Map<String, Object?>.from(prefs) : null;
  }

  @override
  Future<void> write(String uid, Map<String, Object?> prefs) => _doc(uid).set({
    'prefs': prefs,
    'schema': 1,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> delete(String uid) => _doc(uid).delete();
}
