class District {
  final String id;
  final String name;
  final String stateId;
  final String stateName;
  final String description;
  final List<String> keywords;
  final String status;

  /// What the district is known for, things to see or do there, and one
  /// "did you know?" fact. Empty when not written yet.
  final List<String> famousFor;
  final List<String> explore;
  final String? trivia;

  const District({
    required this.id,
    required this.name,
    required this.stateId,
    required this.stateName,
    required this.description,
    this.keywords = const [],
    this.status = 'active',
    this.famousFor = const [],
    this.explore = const [],
    this.trivia,
  });

  factory District.fromJson(Map<String, dynamic> json) {
    return District(
      id: json['id'] as String,
      name: json['name'] as String,
      stateId: json['state_id'] as String,
      stateName: json['state_name'] as String,
      description: json['description'] as String,
      keywords: (json['keywords'] as List<dynamic>? ?? [])
          .map((value) => value.toString())
          .toList(),
      status: json['status'] as String? ?? 'active',
      famousFor: List<String>.from(json['famous_for'] as List? ?? const []),
      explore: List<String>.from(json['explore'] as List? ?? const []),
      trivia: json['trivia'] as String?,
    );
  }
}
