import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analytics.dart';

/// Something a person said they're into. Each maps to the collections Home
/// and Explore show them first.
class Interest {
  final String id;
  final String label;

  /// What's inside, in a few words, so the choice is easy.
  final String blurb;
  final IconData icon;
  final List<String> challengeIds;
  const Interest(this.id, this.label, this.blurb, this.icon, this.challengeIds);
}

abstract final class Interests {
  static const all = <Interest>[
    Interest(
      'hobbies',
      'Trying hobbies',
      '150 easy ones to start this week',
      Icons.palette_outlined,
      ['try_easy_hobbies'],
    ),
    Interest(
      'food',
      'Food & drink',
      'Dishes, fruits, teas, spices, drinks',
      Icons.restaurant_outlined,
      [
        'explore_indian_dishes',
        'taste_fruits_of_india',
        'world_teas_coffees',
        'world_spices',
        'taste_world_nuts',
        'explore_indian_drinks',
        'mix_drinks',
      ],
    ),
    Interest(
      'travel',
      'Travel & places',
      'States, heritage sites, your India map',
      Icons.flight_takeoff_outlined,
      ['explore_indian_states', 'india_heritage_sites'],
    ),
    Interest(
      'nature',
      'Nature & stars',
      'Birds to spot, the night sky',
      Icons.forest_outlined,
      ['india_birds', 'night_sky'],
    ),
    Interest(
      'garden',
      'Plants & gardening',
      'Grow, care for, and visit gardens',
      Icons.local_florist_outlined,
      ['garden_hub'],
    ),
    Interest(
      'wellness',
      'Yoga & wellness',
      'Poses from easy to advanced',
      Icons.self_improvement_outlined,
      ['learn_yoga_poses'],
    ),
    Interest(
      'reading',
      'Reading',
      'Great books to read next',
      Icons.menu_book_outlined,
      ['explore_great_books'],
    ),
    Interest(
      'languages',
      'Languages',
      'Say hello in 14 languages',
      Icons.translate_outlined,
      ['learn_phrases'],
    ),
    Interest(
      'making',
      'DIY, art & journaling',
      'Make something with your hands',
      Icons.brush_outlined,
      ['make_something'],
    ),
    Interest(
      'watching',
      'Shows, festivals & films',
      'Dance, music, festivals, cinema',
      Icons.theater_comedy_outlined,
      ['watch_hub'],
    ),
    Interest(
      'games',
      'Games',
      'Classics to play with anyone',
      Icons.sports_esports_outlined,
      ['play_great_games'],
    ),
    Interest(
      'collecting',
      'Collecting',
      'Start and grow a collection',
      Icons.collections_bookmark_outlined,
      ['start_a_collection'],
    ),
    Interest(
      'scent',
      'Scent & perfume',
      'Notes, attars, iconic perfumes',
      Icons.spa_outlined,
      ['scent_hub'],
    ),
    Interest(
      'faith',
      'Pilgrimage',
      'The 12 Jyotirlingas',
      Icons.temple_hindu_outlined,
      ['visit_12_jyotirlingas'],
    ),
  ];

  /// What Home suggests when someone skipped the question.
  static const defaults = ['hobbies', 'travel', 'food'];

  static Interest? byId(String id) {
    for (final i in all) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Collections to suggest, in the order of the chosen interests.
  static List<String> challengeIdsFor(Iterable<String> interestIds) => [
    for (final id in interestIds) ...?byId(id)?.challengeIds,
  ];

  /// Collections taking turns across interests (the first of each, then the
  /// second of each...), so every interest shows up near the top instead of
  /// the first one filling the whole list.
  static List<String> interleaved(Iterable<String> interestIds) {
    final lists = [
      for (final id in interestIds)
        if (byId(id) case final i?) i.challengeIds,
    ];
    final out = <String>[];
    for (var round = 0; lists.any((l) => round < l.length); round++) {
      for (final l in lists) {
        if (round < l.length && !out.contains(l[round])) out.add(l[round]);
      }
    }
    return out;
  }
}

/// The small things the app remembers about the person: whether they've
/// seen the welcome, and what they're into. Stays on the device.
abstract final class UserProfileService {
  static const welcomeKey = 'welcome_done_v1';
  static const _interestsKey = 'interests_v1';

  /// Bumps when interests change, so Home and Explore can refresh.
  static final changes = ValueNotifier<int>(0);

  static Future<bool> welcomeDone() async =>
      (await SharedPreferences.getInstance()).getBool(welcomeKey) ?? false;

  static Future<void> finishWelcome(List<String> interests) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_interestsKey, interests);
    await prefs.setBool(welcomeKey, true);
    changes.value++;
    await Analytics.welcomeFinished(skipped: interests.isEmpty);
    if (interests.isNotEmpty) await Analytics.interestsChosen(interests);
  }

  /// Changes what you're into, any time after the welcome.
  static Future<void> setInterests(List<String> interests) async {
    await (await SharedPreferences.getInstance()).setStringList(
      _interestsKey,
      interests,
    );
    changes.value++;
    await Analytics.interestsChosen(interests);
  }

  /// What you picked, or gentle defaults if you skipped.
  static Future<List<String>> interests() async {
    final saved = await picked();
    return saved.isEmpty ? Interests.defaults : saved;
  }

  /// Only what you actually picked (empty if you skipped).
  static Future<List<String>> picked() async => [
    for (final id
        in (await SharedPreferences.getInstance()).getStringList(
              _interestsKey,
            ) ??
            const <String>[])
      if (Interests.byId(id) != null) id,
  ];
}
