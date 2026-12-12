/// Represents a reviewer profile in the application.
///
/// There are two reviewers (family members) who can each review drinks.
/// Reviewer names are configurable in settings and stored locally.
class Reviewer {
  /// Unique identifier for the reviewer (1 or 2).
  final int id;

  /// Display name of the reviewer.
  final String name;

  /// Creates a new [Reviewer] instance.
  const Reviewer({required this.id, required this.name});

  /// Creates a [Reviewer] from a database row map.
  factory Reviewer.fromMap(Map<String, dynamic> map) {
    return Reviewer(id: map['id'] as int, name: map['name'] as String);
  }

  /// Converts this [Reviewer] to a map suitable for database storage.
  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name};
  }

  /// Creates a copy of this [Reviewer] with the given fields replaced.
  Reviewer copyWith({int? id, String? name}) {
    return Reviewer(id: id ?? this.id, name: name ?? this.name);
  }

  /// Default reviewer 1 (used for initial setup).
  static const Reviewer defaultReviewer1 = Reviewer(id: 1, name: 'Reviewer 1');

  /// Default reviewer 2 (used for initial setup).
  static const Reviewer defaultReviewer2 = Reviewer(id: 2, name: 'Reviewer 2');

  /// Returns both default reviewers.
  static List<Reviewer> get defaultReviewers => [
    defaultReviewer1,
    defaultReviewer2,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Reviewer &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name;

  @override
  int get hashCode => id.hashCode ^ name.hashCode;

  @override
  String toString() => 'Reviewer(id: $id, name: $name)';
}
