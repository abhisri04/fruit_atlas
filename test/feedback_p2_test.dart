import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/book.dart';
import 'package:fruit_atlas/services/book_discovery_service.dart';
import 'package:fruit_atlas/services/books_repository.dart';
import 'package:fruit_atlas/services/gamification_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:fruit_atlas/services/progress_summary_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a misspelt author name still finds the author', () async {
    final discovery = BookDiscoveryService(
      await const BooksRepository().load(),
    );
    List<String> names(String q) =>
        discovery.authors(q).map((a) => a.name).toList();
    expect(names('Frieda'), contains('Freida McFadden'));
    expect(names('frieda mcfaden'), contains('Freida McFadden'));
    expect(names('Chetan Bhagt'), contains('Chetan Bhagat'));
    // Exact matches win; no fuzzy extras when something matched.
    expect(names('Freida'), ['Freida McFadden']);
    expect(names('zzzzzz'), isEmpty);
  });

  test('swapped letters count as one slip', () {
    expect(BookDiscoveryService.editDistance('frieda', 'freida'), 1);
    expect(BookDiscoveryService.editDistance('bhagt', 'bhagat'), 1);
    expect(BookDiscoveryService.editDistance('abc', 'abc'), 0);
  });

  test('Chetan Bhagat has his best-known novels', () async {
    final catalogue = await const BooksRepository().load();
    final titles = catalogue.booksByAuthor['AUTH0077']!
        .map((b) => b.canonicalTitle)
        .toSet();
    expect(
      titles,
      containsAll([
        'Five Point Someone',
        'One Night at the Call Center',
        'The 3 Mistakes of My Life',
        '2 States',
        'Revolution 2020',
        'Half Girlfriend',
        'One Indian Girl',
        'The Girl in Room 105',
        'One Arranged Murder',
        '400 Days',
      ]),
    );
  });

  test('finishing a book ticks the visit, read, play quest task', () async {
    final now = DateTime(2026, 12, 4, 12);
    await ProgressService.recordMeaningfulCompletion('book:BK000001', now: now);
    final quest = (await const GamificationService().load(
      await const ProgressSummaryService().load(),
      now: now,
    )).quest;
    expect(quest.tasks.singleWhere((t) => t.id == 'world').completed, isTrue);
  });

  test(
    'catalogue titles and authors are readable, with no duplicates',
    () async {
      final catalogue = await const BooksRepository().load();
      // Cyrillic, Greek and CJK titles came in from the import; English
      // titles now (Hindi originals in Devanagari are fine).
      final foreign = RegExp(r'[Ͱ-ϿЀ-ӿ぀-鿿]');
      for (final b in catalogue.books) {
        expect(foreign.hasMatch(b.canonicalTitle), isFalse, reason: b.id);
        expect(foreign.hasMatch(b.primaryAuthorDisplay), isFalse, reason: b.id);
        expect(b.primaryAuthorDisplay, isNot(contains('et al.')), reason: b.id);
      }
      expect(
        catalogue.books.where((b) => b.canonicalTitle == 'Godaan'),
        hasLength(1),
      );
      expect(catalogue.retiredBookIds['BK000260'], 'BK000001');
    },
  );

  test('progress on a merged duplicate moves to the copy that stays', () async {
    SharedPreferences.setMockInitialValues({});
    await ProgressService.setBookStatus(
      book: const Book(
        id: 'BK000260',
        canonicalTitle: 'Godaan (duplicate)',
        authorIds: [],
        primaryAuthorDisplay: 'Premchand',
        availableLanguages: [BookLanguage.hindi],
        primaryGenre: 'Classics',
        classification: 'fiction',
        description: '',
      ),
      status: BookStatus.read,
    );
    await ProgressService.migrateRetiredBooks({
      'BK000260': 'BK000001',
      'BK000137': null,
    });
    final progress = await ProgressService.getBookProgress();
    expect(progress.containsKey('BK000260'), isFalse);
    expect(progress['BK000001']?.isRead, isTrue);
  });
}
