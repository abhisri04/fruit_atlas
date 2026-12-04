/// One everyday phrase in one language.
class Phrase {
  final String id;
  final String key;
  final String english;
  final String text;
  final String said;
  final String languageId;
  final String languageName;
  const Phrase({
    required this.id,
    required this.key,
    required this.english,
    required this.text,
    required this.said,
    required this.languageId,
    required this.languageName,
  });
}

/// A language, with its script and its everyday phrases.
class PhraseLanguage {
  final String id;
  final String name;
  final String ownName;
  final String script;
  final String where;
  final String fact;
  final List<Phrase> phrases;
  const PhraseLanguage({
    required this.id,
    required this.name,
    required this.ownName,
    required this.script,
    required this.where,
    required this.fact,
    required this.phrases,
  });

  factory PhraseLanguage.fromJson(Map<String, dynamic> json) {
    final l = json['language'] as Map<String, dynamic>;
    final id = json['id'] as String;
    final name = json['name'] as String;
    return PhraseLanguage(
      id: id,
      name: name,
      ownName: l['own_name'] as String,
      script: l['script'] as String,
      where: l['where'] as String,
      fact: l['fact'] as String,
      phrases: [
        for (final p in l['phrases'] as List<dynamic>)
          Phrase(
            id: (p as Map<String, dynamic>)['id'] as String,
            key: p['key'] as String,
            english: p['english'] as String,
            text: p['script_text'] as String,
            said: p['said'] as String,
            languageId: id,
            languageName: name,
          ),
      ],
    );
  }
}

/// Every language and phrase.
class PhraseBook {
  final List<PhraseLanguage> languages;
  final List<(String, String)> keys;
  const PhraseBook({required this.languages, required this.keys});

  factory PhraseBook.fromJson(Map<String, dynamic> json) => PhraseBook(
    languages: (json['items'] as List<dynamic>)
        .map((e) => PhraseLanguage.fromJson(e as Map<String, dynamic>))
        .toList(growable: false),
    keys: [
      for (final k in json['phrase_keys'] as List<dynamic>)
        ((k as Map<String, dynamic>)['key'] as String, k['english'] as String),
    ],
  );

  List<Phrase> get phrases => [for (final l in languages) ...l.phrases];

  PhraseLanguage? language(String id) =>
      languages.where((l) => l.id == id).firstOrNull;

  /// The same phrase in every language: "Thank you" in all 14.
  List<Phrase> sayingAll(String key) => [
    for (final l in languages) ...l.phrases.where((p) => p.key == key),
  ];

  /// Languages you know at least one phrase in.
  List<PhraseLanguage> started(Set<String> learned) => [
    for (final l in languages)
      if (l.phrases.any((p) => learned.contains(p.id))) l,
  ];
}
