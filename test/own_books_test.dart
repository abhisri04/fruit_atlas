import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fruit_atlas/models/book.dart';
import 'package:fruit_atlas/screens/books/add_own_book.dart';
import 'package:fruit_atlas/services/books_repository.dart';
import 'package:fruit_atlas/services/jar_sync.dart';
import 'package:fruit_atlas/services/own_books_service.dart';
import 'package:fruit_atlas/services/progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('an own book joins the catalogue and a known author\'s page', () async {
    final base = await const BooksRepository().load();
    final author = base.authors.first;
    final book = await OwnBooksService.add(
      title: 'A Book Not Listed',
      author: author.name.toUpperCase(),
      language: BookLanguage.english,
      knownAuthors: base.authors,
    );
    expect(book.isOwn, isTrue);
    expect(book.authorIds, [author.id]);

    final merged = await const BooksRepository().load();
    expect(merged.books.length, base.books.length + 1);
    expect(
      merged.booksByAuthor[author.id]!.map((b) => b.id),
      contains(book.id),
    );
    expect(await const BooksRepository().loadCanonicalIds(), contains(book.id));
  });

  test('an unknown author still keeps the book, with no author page', () async {
    final book = await OwnBooksService.add(
      title: 'The Housemaid',
      author: ' Freida McFadden ',
      language: BookLanguage.english,
    );
    expect(book.authorIds, isEmpty);
    expect(book.primaryAuthorDisplay, 'Freida McFadden');
    expect(
      (await OwnBooksService.load()).single.canonicalTitle,
      'The Housemaid',
    );
  });

  test('own books are backed up with the jar', () {
    expect(JarSync.isSynced(OwnBooksService.key), isTrue);
  });

  testWidgets('adding from the tile saves the book as read', (tester) async {
    final catalogue = await tester.runAsync(
      () => const BooksRepository().load(),
    );
    Book? added;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddOwnBookTile(
            catalogue: catalogue!,
            title: 'The Housemaid',
            onAdded: (book) => added = book,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Not listed? Add your own'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('own-book-author')),
      'Freida McFadden',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('own-book-save')));
    await tester.pumpAndSettle();

    expect(added?.canonicalTitle, 'The Housemaid');
    final progress = await tester.runAsync(ProgressService.getBookProgress);
    expect(progress![added!.id]?.isRead, isTrue);
  });
}
