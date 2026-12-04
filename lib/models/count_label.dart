/// "1 book", "2 books": a count with the right form of its noun.
String countLabel(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : many ?? '${one}s'}';
