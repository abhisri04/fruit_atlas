import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/book.dart';

/// Books someone added themselves because they weren't in the catalogue.
///
/// Kept as a list of small JSON strings, so the jar backup can merge two
/// phones' lists without losing either.
abstract final class OwnBooksService {
  static const key = 'own_books_v1';
  static const genre = 'Added by you';

  static Future<List<Book>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return [
      for (final raw in prefs.getStringList(key) ?? const <String>[])
        ?_decode(raw),
    ];
  }

  /// Adds a book. If the author is already in the catalogue (same name,
  /// any case), the book joins their author page too.
  static Future<Book> add({
    required String title,
    required String author,
    required BookLanguage language,
    List<Author> knownAuthors = const [],
    DateTime? now,
  }) async {
    final cleanTitle = title.trim();
    final cleanAuthor = author.trim();
    final match = knownAuthors
        .where((a) => a.name.toLowerCase() == cleanAuthor.toLowerCase())
        .firstOrNull;
    final stamp = (now ?? DateTime.now()).microsecondsSinceEpoch;
    final book = Book(
      id: '${Book.ownBookPrefix}$stamp',
      canonicalTitle: cleanTitle,
      authorIds: [?match?.id],
      primaryAuthorDisplay: match?.name ?? cleanAuthor,
      availableLanguages: [language],
      primaryGenre: genre,
      classification: 'own',
      description: 'You added this book to your shelf.',
      contentStatus: 'own',
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, [
      ...?prefs.getStringList(key),
      jsonEncode(_encode(book)),
    ]);
    return book;
  }

  static Map<String, Object?> _encode(Book b) => {
    'id': b.id,
    'canonical_title': b.canonicalTitle,
    'author_ids': b.authorIds,
    'primary_author_display': b.primaryAuthorDisplay,
    'available_languages': [for (final l in b.availableLanguages) l.name],
    'primary_genre': b.primaryGenre,
    'classification': b.classification,
    'description': b.description,
    'content_status': b.contentStatus,
  };

  static Book? _decode(String raw) {
    try {
      return Book.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null; // A damaged entry shouldn't hide the rest of the shelf.
    }
  }
}
