import '../models/book.dart';

class BookDiscoveryService {
  final BookCatalogue catalogue;
  late final Map<String, String> _authorSearch = {
    for (final author in catalogue.authors)
      author.id: _normalize(
        [
          author.name,
          author.nativeName,
          ...author.alternateNames,
        ].whereType<String>().join(' '),
      ),
  };
  late final Map<String, String> _genreSearch = {
    for (final genre in catalogue.genreEntities)
      genre.id: _normalize('${genre.name} ${genre.description ?? ''}'),
  };
  Map<String, String>? _collectionSearch;

  BookDiscoveryService(this.catalogue);

  void indexCollections(Iterable<TrackableBookCollection> collections) {
    _collectionSearch = {
      for (final collection in collections)
        collection.id: _normalize(
          '${collection.title} ${collection.description} '
          '${collection.type.name}',
        ),
    };
  }

  /// Authors matching [query]. If nothing matches exactly, a near miss
  /// still finds them, so "Frieda" finds Freida McFadden.
  List<Author> authors(String query, {BookLanguage? language}) {
    final needle = _normalize(query);
    bool inLanguage(Author author) =>
        language == null ||
        (catalogue.booksByAuthor[author.id] ?? const <Book>[]).any(
          (book) => book.availableLanguages.contains(language),
        );
    var found = catalogue.authors
        .where(
          (author) =>
              inLanguage(author) &&
              (needle.isEmpty || _authorSearch[author.id]!.contains(needle)),
        )
        .toList();
    if (found.isEmpty && needle.length >= 4) {
      found = catalogue.authors
          .where((author) => inLanguage(author) && _nearMiss(query, author))
          .toList();
    }
    return found
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Every word typed is close to the start of a word in the author's name:
  /// one slip allowed in short words, two in long ones.
  static bool _nearMiss(String query, Author author) {
    final typed = _words(query);
    if (typed.isEmpty) return false;
    final names = _words([author.name, ...author.alternateNames].join(' '));
    return typed.every(
      (word) => word.length < 3
          ? names.any((name) => name.startsWith(word))
          : names.any((name) {
              final allowed = word.length >= 7 ? 2 : 1;
              final start = name.length > word.length
                  ? name.substring(0, word.length)
                  : name;
              return editDistance(word, start) <= allowed ||
                  editDistance(word, name) <= allowed;
            }),
    );
  }

  static List<String> _words(String value) => value
      .toLowerCase()
      .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
      .where((w) => w.isNotEmpty)
      .toList();

  /// Edits to turn [a] into [b], counting a swap of two neighbouring
  /// letters ("ie" for "ei") as one.
  static int editDistance(String a, String b) {
    final d = List.generate(
      a.length + 1,
      (i) => List<int>.generate(b.length + 1, (j) => i == 0 ? j : 0),
    );
    for (var i = 1; i <= a.length; i++) {
      d[i][0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        var best = [
          d[i - 1][j] + 1,
          d[i][j - 1] + 1,
          d[i - 1][j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y);
        if (i > 1 &&
            j > 1 &&
            a[i - 1] == b[j - 2] &&
            a[i - 2] == b[j - 1] &&
            d[i - 2][j - 2] + 1 < best) {
          best = d[i - 2][j - 2] + 1;
        }
        d[i][j] = best;
      }
    }
    return d[a.length][b.length];
  }

  List<BookGenre> genres(String query) {
    final needle = _normalize(query);
    return catalogue.genreEntities
        .where(
          (genre) => needle.isEmpty || _genreSearch[genre.id]!.contains(needle),
        )
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  List<TrackableBookCollection> collections(
    Iterable<TrackableBookCollection> values,
    String query,
  ) {
    if (_collectionSearch == null) indexCollections(values);
    final needle = _normalize(query);
    return values
        .where(
          (collection) =>
              needle.isEmpty ||
              _collectionSearch![collection.id]!.contains(needle),
        )
        .toList()
      ..sort((a, b) => a.title.compareTo(b.title));
  }

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[\s\-_.،,]+'), '');
}
