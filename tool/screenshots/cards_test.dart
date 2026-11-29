// ignore_for_file: invalid_use_of_visible_for_testing_member

// Renders every category share card in story and square formats.
//
//   flutter test tool/screenshots/cards_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/bird.dart';
import 'package:fruit_atlas/models/my_garden.dart';
import 'package:fruit_atlas/models/trip.dart';
import 'package:fruit_atlas/screens/garden/my_garden_share_page.dart';
import 'package:fruit_atlas/screens/travel/trip_detail_page.dart';
import 'package:fruit_atlas/widgets/category_share_cards.dart';
import 'package:fruit_atlas/widgets/share_kit.dart';
import 'package:fruit_atlas/models/brew.dart';
import 'package:fruit_atlas/models/heritage_site.dart';
import 'package:fruit_atlas/models/mixed_drink.dart';
import 'package:fruit_atlas/models/night_sky.dart';
import 'package:fruit_atlas/models/nut.dart';
import 'package:fruit_atlas/models/phrase.dart';
import 'package:fruit_atlas/models/share_branding_config.dart';
import 'package:fruit_atlas/models/share_highlight.dart';
import 'package:fruit_atlas/models/spice.dart';
import 'package:fruit_atlas/screens/birds/bird_share_card.dart';
import 'package:fruit_atlas/screens/brews/brew_share_card.dart';
import 'package:fruit_atlas/screens/heritage/heritage_share_card.dart';
import 'package:fruit_atlas/screens/mixed_drinks/mix_share_page.dart';
import 'package:fruit_atlas/screens/my_life/month_recap_page.dart';
import 'package:fruit_atlas/screens/my_life/year_review_page.dart';
import 'package:fruit_atlas/services/year_review.dart';
import 'package:fruit_atlas/screens/my_life/world_passport_page.dart';
import 'package:fruit_atlas/screens/night_sky/sky_share_card.dart';
import 'package:fruit_atlas/screens/nuts/nut_share_page.dart';
import 'package:fruit_atlas/screens/phrases/phrase_share_card.dart';
import 'package:fruit_atlas/screens/spices/spice_share_card.dart';
import 'package:fruit_atlas/services/india_map_repository.dart';
import 'package:fruit_atlas/services/life_memories.dart';
import 'package:fruit_atlas/services/life_timeline_service.dart';
import 'package:fruit_atlas/services/world_passport_service.dart';

final _fonts =
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';

Future<void> _loadFonts() async {
  Future<ByteData> f(String name) async =>
      ByteData.sublistView(File('$_fonts/$name').readAsBytesSync());
  for (final family in ['Roboto', '']) {
    final loader = FontLoader(family.isEmpty ? 'Roboto' : family);
    for (final w in [
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
      'roboto-black.ttf',
    ]) {
      loader.addFont(f(w));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(f('materialicons-regular.otf'));
  await icons.load();
}

Map<String, dynamic> _json(String name) =>
    jsonDecode(File('assets/data/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final name = utf8.decode(message!.buffer.asUint8List());
          final file = File(name);
          return file.existsSync()
              ? ByteData.sublistView(file.readAsBytesSync())
              : null;
        });
  });

  testWidgets('cards', (tester) async {
    final nuts = NutAtlas.fromJson(_json('nuts.json'));
    final mix = DrinkBook.fromJson(_json('mixed_drinks.json'));
    final brews = BrewAtlas.fromJson(_json('brews.json'));
    final spices = SpiceAtlas.fromJson(_json('spices.json'));
    final heritage = HeritageAtlas.fromJson(_json('heritage_sites.json'));
    final birds = BirdAtlas.fromJson(_json('birds.json'));
    final sky = SkyAtlas.fromJson(_json('night_sky.json'));
    final phrases = PhraseBook.fromJson(_json('phrases.json'));
    final regions = (await tester.runAsync(IndiaMapRepository.load))!;

    Set<String> first(Iterable<String> ids, int n) => ids.take(n).toSet();

    final cards = <String, Widget Function(ShareCardFormat)>{
      'nuts': (f) => NutPassportCard(
        format: f,
        passport: NutPassport(
          nuts,
          first(nuts.nuts.map((x) => x.id), 9),
          const {},
        ),
      ),
      'mix': (f) => MixBookCard(
        format: f,
        book: MixBook(mix, first(mix.drinks.map((x) => x.id), 7), const {}),
      ),
      'brews': (f) => BrewMapCard(
        format: f,
        map: BrewMap(brews, first(brews.brews.map((x) => x.id), 11), const {}),
      ),
      'spices': (f) => SpiceRackCard(
        format: f,
        rack: SpiceRack(
          spices,
          first(spices.all.map((x) => x.id), 8),
          const {},
        ),
      ),
      'heritage': (f) => HeritageTrailCard(
        format: f,
        regions: regions,
        trail: HeritageTrail(
          heritage,
          first(heritage.sites.map((x) => x.id), 12),
          const {},
        ),
      ),
      'birds': (f) => BirdListCard(
        format: f,
        list: BirdList(
          birds,
          first(birds.birds.map((x) => x.id), 23),
          const {},
        ),
      ),
      'sky': (f) => SkyLogCard(
        format: f,
        log: SkyLog(sky, first(sky.sights.map((x) => x.id), 14), const {}),
      ),
      'phrases': (f) => PhraseLogCard(
        format: f,
        log: PhraseLog(phrases, {
          for (final l in phrases.languages.take(6)) l.phrases.first.id,
          phrases.languages.first.phrases[1].id,
        }),
      ),
      'collection': (f) => CollectionShareCard(
        format: f,
        title: 'My Yoga Poses',
        subtitle: 'Learn Yoga Poses',
        theme: themeFor(const Color(0xFF7A5BD6), Icons.self_improvement),
        done: const [
          'Mountain Pose',
          'Tree Pose',
          'Cobra Pose',
          'Child Pose',
          'Downward-Facing Dog',
        ],
        total: 132,
        verb: 'learned',
        noun: 'pose',
        nouns: 'poses',
        kinds: 3,
      ),
      'fruits': (f) => IndiaMapShareCard(
        format: f,
        title: 'My Fruits of India',
        subtitle: 'Fruits I have tasted, and the states that grow them',
        theme: themeFor(const Color(0xFFEF8A2B), Icons.eco_outlined),
        regions: regions,
        states: const {
          'maharashtra',
          'kerala',
          'uttar_pradesh',
          'assam',
          'karnataka',
          'tamil_nadu',
          'gujarat',
        },
        ratio: 26 / 115,
        ringTitle: '26 fruits tasted',
        ringDetail: 'grown across 7 states',
        stats: const [
          ShareStat('26', 'Fruits'),
          ShareStat('9', 'Varieties'),
          ShareStat('7', 'States'),
        ],
      ),
      'books': (f) => BooksShareCard(
        format: f,
        titles: const [
          'Godaan',
          'Malgudi Days',
          'The Guide',
          'Gitanjali',
          'Train to Pakistan',
          'Pride and Prejudice',
          'The Little Prince',
          'Wings of Fire',
          'Raag Darbari',
        ],
        total: 1000,
        authors: 8,
        languages: 2,
      ),
      'garden': (f) => MyGardenShareCard(
        format: f,
        garden: MyGarden(
          plants: {
            for (final (i, n) in [
              'Tulsi',
              'Tomato',
              'Chilli',
              'Money plant',
              'Rose',
            ].indexed)
              '$i': GardenPlant(
                id: '$i',
                name: n,
                type: 'Herbs',
                addedAt: DateTime(2026, 6, 1),
              ),
          },
          logs: const [],
        ),
      ),
      'trip': (f) => TripShareCard(
        format: f,
        trip: Trip(
          id: 't',
          title: 'Kerala & Goa trip',
          stateIds: const ['kerala', 'goa'],
          start: DateTime(2026, 10, 3),
          days: 9,
        ),
      ),
      'world': (f) => WorldPassportCard(
        format: f,
        branding: const ShareBrandingConfig(),
        passport: WorldPassport([
          for (final c in brews.countries.values.take(13))
            PassportCountry(country: c, brews: const ['x']),
        ]),
      ),
      'year': (f) => YearCard(
        format: f,
        review: YearReview(
          year: 2026,
          newCountries: 5,
          moments: [
            for (final (i, b) in birds.birds.take(14).indexed)
              LifeMoment(
                date: DateTime(2026, 1 + (i * 7) % 12, 3),
                reference: 'bird:${b.id}',
                title: b.name,
                section: i.isEven ? 'Birds' : 'Night Sky',
                icon: 'bird',
                first: i % 3 == 0,
              ),
          ],
        ),
      ),
      'recap': (f) => MonthRecapCard(
        format: f,
        recap: LifeMemories.recap(
          [
            for (final (i, b) in birds.birds.take(7).indexed)
              LifeMoment(
                date: DateTime(2026, 11, 2 + i),
                reference: 'bird:${b.id}',
                title: b.name,
                section: i.isEven ? 'Birds' : 'Night Sky',
                icon: 'bird',
                first: i < 2,
              ),
          ],
          2026,
          11,
          newCountries: 2,
        ),
      ),
    };

    for (final MapEntry(key: name, value: build) in cards.entries) {
      for (final format in ShareCardFormat.values) {
        final story = format == ShareCardFormat.story;
        tester.view.physicalSize = Size(720, story ? 1280 : 720);
        tester.view.devicePixelRatio = 2;
        final errors = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) => errors.add(d.exceptionAsString());
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: Colors.grey,
              body: Center(child: build(format)),
            ),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
        }
        FlutterError.onError = old;
        for (final e in errors.toSet()) {
          // ignore: avoid_print
          print('PROBLEM $name ${format.name}: ${e.split('\n').first}');
        }
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('shots/card_${name}_${format.name}.png'),
        );
      }
    }
    tester.view.reset();
  });
}
