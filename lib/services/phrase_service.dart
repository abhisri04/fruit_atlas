import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/phrase.dart';
import 'progress_service.dart';

/// Learn a Phrase: the phrase book and the phrases you know, on this device.
abstract final class PhraseService {
  static const progressKey = 'completed_phrase_ids';
  static const asset = 'assets/data/phrases.json';
  static final changes = ValueNotifier<int>(0);
  static PhraseBook? _book;

  static Future<PhraseBook> book() async => _book ??= PhraseBook.fromJson(
    jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>,
  );

  @visibleForTesting
  static void resetCache() => _book = null;

  static Future<Set<String>> learnedIds() =>
      ProgressService.getChallengeItemIds(progressKey);

  /// Mark a phrase learned, or not yet.
  static Future<void> setLearned(String id, bool learned) async {
    final ids = await learnedIds();
    learned ? ids.add(id) : ids.remove(id);
    await ProgressService.setChallengeItemIds(progressKey, ids);
    changes.value++;
  }
}
