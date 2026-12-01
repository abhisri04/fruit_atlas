import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/achievement.dart';
import 'package:fruit_atlas/services/challenge_groups.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/widgets/category_share_cards.dart';
import 'package:fruit_atlas/widgets/share_kit.dart';

Map<String, dynamic> _read(String file) =>
    jsonDecode(File('assets/data/$file').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final live = (_read('watch_live.json')['items'] as List)
      .cast<Map<String, dynamic>>();
  final films = (_read('watch_films.json')['items'] as List)
      .cast<Map<String, dynamic>>();
  final challenges = (_read('challenges.json')['challenges'] as List)
      .cast<Map<String, dynamic>>();

  test('Watch Live: complete, recurring, and money-free', () {
    expect(live.length, greaterThanOrEqualTo(50));
    expect(live.map((i) => i['id']).toSet(), hasLength(live.length));
    final kinds = (_read('watch_live.json')['kinds'] as List).cast<String>();
    for (final item in live) {
      expect(item['challenge_id'], 'watch_live');
      expect(kinds, contains(item['filter_group']), reason: item['id']);
      expect(item['about'], isNotEmpty, reason: item['id']);
      expect((item['howToSteps'] as List), isNotEmpty, reason: item['id']);
      final meta = item['metadata'] as Map<String, dynamic>;
      expect(meta['Where'], isNotEmpty, reason: item['id']);
      expect(meta['When'], isNotEmpty, reason: item['id']);
    }
    for (final kind in kinds) {
      expect(live.where((i) => i['filter_group'] == kind), isNotEmpty);
    }
  });

  test('Cinema Classics: facts only, no ratings or streaming services', () {
    expect(films.length, greaterThanOrEqualTo(50));
    expect(films.map((i) => i['id']).toSet(), hasLength(films.length));
    final languages = <String>{};
    for (final f in films) {
      final film = f['film'] as Map<String, dynamic>;
      expect(film['year'], inInclusiveRange(1950, 2026), reason: f['name']);
      expect(film['director'], isNotEmpty, reason: f['name']);
      expect(f['filter_group'], film['language']);
      languages.add(film['language'] as String);
    }
    expect(languages.length, greaterThanOrEqualTo(8));
    for (final file in ['watch_films.json', 'watch_live.json']) {
      final text = File('assets/data/$file').readAsStringSync().toLowerCase();
      for (final banned in [
        '₹',
        'price',
        'netflix',
        'prime video',
        'hotstar',
        'imdb',
        'rating',
        'rated',
        '/10',
      ]) {
        expect(text, isNot(contains(banned)), reason: '$file: $banned');
      }
    }
  });

  test('Watch is one hub with two collections that log to the timeline', () {
    final watch = [
      for (final c in challenges)
        if (c['category_id'] == watchCategoryId) c,
    ];
    expect(watch.map((c) => c['id']), ['watch_live', 'watch_films']);
    expect(watch[0]['total_items'], live.length);
    expect(watch[1]['total_items'], films.length);
    expect(categoryHubs[watchCategoryId]!.id, watchHubId);
    expect(
      ProgressService.completionPrefixFor('completed_watch_live_ids'),
      'live',
    );
    expect(ProgressService.completionPrefixFor('completed_film_ids'), 'film');
    expect(Achievement.forChallenge('watch_live'), isNotEmpty);
    expect(Achievement.forChallenge('watch_films'), isNotEmpty);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      allOf(
        contains('- assets/data/watch_live.json'),
        contains('- assets/data/watch_films.json'),
      ),
    );
  });

  testWidgets('ticket share card shows watched films as stubs', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TicketShareCard(
            title: 'My Cinema Classics',
            subtitle: 'Indian Cinema Classics',
            theme: themeFor(Colors.red, Icons.movie_outlined),
            done: const [
              ShareTicket('Pather Panchali', '1955 · Bengali'),
              ShareTicket('Sholay', '1975 · Hindi'),
            ],
            total: films.length,
            noun: 'film',
            nouns: 'films',
            kinds: 2,
            kindsLabel: 'Languages',
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Pather Panchali'), findsOneWidget);
    expect(find.text('1975 · HINDI'), findsOneWidget);
    expect(find.text('2 films watched'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
