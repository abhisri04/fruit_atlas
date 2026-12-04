import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/book.dart';
import 'own_books_service.dart';
import 'progress_service.dart';

class BooksRepository {
  static const assetPath = 'assets/data/books.json';
  static const indexAssetPath = 'assets/data/book_index.json';
  static const featuredAuthorsAssetPath =
      'assets/data/featured_book_authors.json';
  static Future<BookCatalogue>? _cachedCatalogue;
  static Future<Set<String>>? _cachedIds;
  static Future<List<FeaturedAuthorConfig>>? _cachedFeaturedAuthors;
  const BooksRepository();

  /// The catalogue plus any books the person added themselves.
  Future<BookCatalogue> load() async {
    final base = await (_cachedCatalogue ??= _loadAsset());
    await (_migrated ??= ProgressService.migrateRetiredBooks(
      base.retiredBookIds,
    ));
    return base.withBooks(await OwnBooksService.load());
  }

  static Future<void>? _migrated;

  static Future<BookCatalogue> _loadAsset() async => BookCatalogue.fromJson(
    jsonDecode(await rootBundle.loadString(assetPath)) as Map<String, dynamic>,
  );

  /// Every trackable book id, the person's own books included.
  Future<Set<String>> loadCanonicalIds() async => {
    ...await (_cachedIds ??= _loadIds()),
    for (final book in await OwnBooksService.load()) book.id,
  };

  static Future<Set<String>> _loadIds() async {
    final data = jsonDecode(
      await rootBundle.loadString(indexAssetPath),
    ) as Map<String, dynamic>;
    return Set<String>.from(data['book_ids'] as List);
  }

  Future<List<FeaturedAuthorConfig>> loadFeaturedAuthors() =>
      _cachedFeaturedAuthors ??= _loadFeaturedAuthors();

  static Future<List<FeaturedAuthorConfig>> _loadFeaturedAuthors() async {
    final data = jsonDecode(
      await rootBundle.loadString(featuredAuthorsAssetPath),
    ) as Map<String, dynamic>;
    final values =
        (data['authors'] as List)
            .map(
              (value) =>
                  FeaturedAuthorConfig.fromJson(value as Map<String, dynamic>),
            )
            .toList()
          ..sort((a, b) => a.rank.compareTo(b.rank));
    return List.unmodifiable(values);
  }

  static List<Book> filter(
    List<Book> books, {
    String query = '',
    BookLanguage? language,
    String? genre,
    BookStatus? status,
    Map<String, BookProgress> progress = const {},
  }) {
    final normalized = query.trim().toLowerCase();
    return books.where((book) {
      final state = progress[book.id] ?? BookProgress(bookId: book.id);
      final searchable = [
        ...book.searchableTitles,
        book.primaryAuthorDisplay,
        book.primaryGenre,
        ...book.secondaryGenres,
        ...book.tags,
      ];
      return (normalized.isEmpty ||
              searchable.any((v) => v.toLowerCase().contains(normalized))) &&
          (language == null || book.availableLanguages.contains(language)) &&
          (genre == null || book.primaryGenre == genre) &&
          (status == null || state.status == status);
    }).toList();
  }
}
