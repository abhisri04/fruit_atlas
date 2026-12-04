import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where analytics events go. Firebase plugs in here once it is set up;
/// until then nothing is sent anywhere.
abstract class AnalyticsSink {
  const AnalyticsSink();

  /// False for the no-op sink: the app then never asks for consent.
  bool get available;
  Future<void> log(String name, Map<String, Object> params);
  Future<void> setUserProperty(String name, String? value);
  Future<void> setEnabled(bool enabled);
}

class NoAnalytics extends AnalyticsSink {
  const NoAnalytics();
  @override
  bool get available => false;
  @override
  Future<void> log(String name, Map<String, Object> params) async {}
  @override
  Future<void> setUserProperty(String name, String? value) async {}
  @override
  Future<void> setEnabled(bool enabled) async {}
}

/// Usage measurement, only with the person's consent. Events describe what
/// kind of thing happened ("logged a bird"), never personal content such as
/// notes or photos.
abstract final class Analytics {
  static AnalyticsSink sink = const NoAnalytics();
  static const consentKey = 'analytics_consent_v1';

  /// null until the person has been asked.
  static final consent = ValueNotifier<bool?>(null);

  static bool get available => sink.available;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    consent.value = prefs.getBool(consentKey);
    await sink.setEnabled(consent.value == true);
  }

  static Future<void> setConsent(bool allow) async {
    await (await SharedPreferences.getInstance()).setBool(consentKey, allow);
    consent.value = allow;
    await sink.setEnabled(allow);
    if (allow) await event('analytics_allowed');
  }

  /// Whether to ask now: analytics is set up and they haven't answered.
  static bool get shouldAsk => available && consent.value == null;

  static Future<void> event(String name, [Map<String, Object>? params]) async {
    if (consent.value != true || !available) return;
    try {
      await sink.log(name, params ?? const {});
    } catch (_) {
      // Analytics must never break the app.
    }
  }

  static Future<void> userProperty(String name, String? value) async {
    if (consent.value != true || !available) return;
    try {
      await sink.setUserProperty(name, value);
    } catch (_) {}
  }

  // ---- The events TriJar measures -------------------------------------

  /// Something was logged: "bird", "film", "fruit"... (the kind, not the item).
  static Future<void> itemLogged(String typedReference) {
    final colon = typedReference.indexOf(':');
    final kind = colon > 0 ? typedReference.substring(0, colon) : 'other';
    return event('item_logged', {'kind': kind});
  }

  static Future<void> shared(String card) =>
      event('share', {'content_type': 'card', 'item_id': card});

  static Future<void> photoAdded(String reference) {
    final colon = reference.indexOf(':');
    return event('photo_added', {
      'kind': colon > 0 ? reference.substring(0, colon) : 'other',
    });
  }

  static Future<void> interestsChosen(List<String> interests) async {
    await userProperty('interests', interests.take(6).join(','));
    await event('interests_set', {'count': interests.length});
  }

  static Future<void> welcomeFinished({required bool skipped}) =>
      event('onboarding_done', {'skipped': skipped ? 1 : 0});

  static Future<void> saveJarPrompt(String action) =>
      event('save_jar_prompt', {'action': action});

  static Future<void> signedUp(String method) =>
      event('sign_up', {'method': method});
}
