import '../models/search_result.dart';
import 'bird_service.dart';
import 'brew_service.dart';
import 'drink_mix_service.dart';
import 'heritage_service.dart';
import 'global_search_service.dart';
import 'log_photo_service.dart';
import 'nut_service.dart';
import 'progress_service.dart';
import 'sky_service.dart';
import 'spice_service.dart';

/// One thing you did on one day: tasted a nut, made a drink, read a book.
class LifeMoment {
  final DateTime date;
  final String reference;
  final String title;
  final String section;
  final String icon;
  final String? note;
  final bool hasPhoto;

  /// The first time you did anything in this section.
  final bool first;
  final SearchResult? result;

  const LifeMoment({
    required this.date,
    required this.reference,
    required this.title,
    required this.section,
    required this.icon,
    this.note,
    this.hasPhoto = false,
    this.first = false,
    this.result,
  });

  String get prefix => reference.split(':').first;
}

/// Turns your dated activity into one life record, newest first.
class LifeTimelineService {
  final GlobalSearchService search;
  LifeTimelineService({GlobalSearchService? search})
    : search = search ?? (_shared ??= GlobalSearchService());

  /// The catalogue index is the same every time, so load it once.
  static GlobalSearchService? _shared;

  /// Things you can untick: if you did, they leave the timeline too.
  static const _untickable = {
    'fruit': 'completed_fruit_ids',
    'nut': 'completed_nut_ids',
    'nutkind': 'completed_nut_kind_ids',
    'mix': 'completed_mixed_drink_ids',
    'brew': 'completed_brew_ids',
    'heritage': 'completed_heritage_ids',
    'bird': 'completed_bird_ids',
    'sky': 'completed_sky_ids',
    'live': 'completed_watch_live_ids',
    'film': 'completed_film_ids',
    'spice': 'completed_spice_ids',
    'phrase': 'completed_phrase_ids',
    'yoga': 'completed_yoga_pose_ids',
    'game': 'completed_game_ids',
    'perfume': 'completed_perfume_ids',
    'scent': 'completed_scent_family_ids',
    'note': 'completed_scent_note_ids',
    'attar': 'completed_attar_ids',
    'plant': 'completed_garden_plant_ids',
    'gardenskill': 'completed_garden_skill_ids',
  };

  /// Your own records that aren't catalogue items.
  static const _ownRecords = {
    'trip': ('A trip', 'Trips', 'garden_visit'),
    'make': ('Worked on something I made', 'DIY & Art', 'making'),
    'collect': ('Added to a collection', 'Collections', 'collecting'),
    'hobby:perfume_collection': (
      'Wore a perfume',
      'Scent & Perfume',
      'perfume',
    ),
    'hobby:my_garden': ('Looked after my garden', 'Garden & Plants', 'garden'),
  };

  Future<List<LifeMoment>> load() async {
    await search.load();
    final events = await ProgressService.getActivityEvents();
    final photos = await LogPhotoService.references();
    final nutNotes = await NutService.tastings();
    final mixNotes = await DrinkMixService.made();
    final brewNotes = await BrewService.tastings();
    final heritageNotes = await HeritageService.visits();
    final birdNotes = await BirdService.sightings();
    final skyNotes = await SkyService.sightings();
    final spiceNotes = await SpiceService.uses();
    final stillDone = <String, Set<String>>{};
    for (final MapEntry(:key, :value) in _untickable.entries) {
      stillDone[key] = await ProgressService.getChallengeItemIds(value);
    }

    final seen = <String>{};
    final moments = <LifeMoment>[];
    for (final (date, ref) in events) {
      final split = ref.indexOf(':');
      if (split < 0) continue;
      final prefix = ref.substring(0, split);
      final id = ref.substring(split + 1);
      if (stillDone[prefix] case final done? when !done.contains(id)) continue;

      final String title;
      final String section;
      final String icon;
      SearchResult? result;
      if (_ownRecords[ref] ?? _ownRecords[prefix] case final own?) {
        (title, section, icon) = own;
      } else {
        result = search.resolveReference(ref);
        if (result == null) continue;
        final challenge = search.challenges
            .where((c) => c.id == result!.challengeId)
            .firstOrNull;
        title = result.title;
        section = challenge == null
            ? result.subtitle.split(' · ').first
            : challenge.shortTitle.isNotEmpty
            ? challenge.shortTitle
            : challenge.name;
        icon = challenge?.iconIdentifier ?? prefix;
      }
      final note = switch (prefix) {
        'nut' => nutNotes[id]?.note,
        'mix' => mixNotes[id]?.note,
        'brew' => brewNotes[id]?.note,
        'heritage' => heritageNotes[id]?.note,
        'bird' => birdNotes[id]?.note,
        'sky' => skyNotes[id]?.note,
        'spice' => spiceNotes[id]?.note,
        _ => null,
      };
      moments.add(
        LifeMoment(
          date: date,
          reference: ref,
          title: title,
          section: section,
          icon: icon,
          note: note == null || note.isEmpty ? null : note,
          hasPhoto: photos.contains(ref),
          first: seen.add(section),
          result: result,
        ),
      );
    }
    return moments.reversed.toList();
  }
}
