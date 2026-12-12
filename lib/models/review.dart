/// Represents a review of a drink by a specific reviewer.
///
/// Each drink can have up to two reviews (one per reviewer).
/// Reviews contain a rating, comments, purchase intent, and timestamp.
class Review {
  /// Unique identifier for the review.
  final int? id;

  /// Foreign key referencing the associated drink.
  final int drinkId;

  /// Foreign key referencing the reviewer who wrote this review.
  final int reviewerId;

  /// Rating from 1 to 5 stars, allowing half-star increments (0.5 steps).
  /// Valid values: 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0
  final double rating;

  /// Written comments about the drink.
  final String comments;

  /// Whether the reviewer would buy this drink again.
  final bool wouldBuyAgain;

  /// Timestamp when the review was last updated.
  final DateTime updatedAt;

  /// Creates a new [Review] instance.
  const Review({
    this.id,
    required this.drinkId,
    required this.reviewerId,
    required this.rating,
    required this.comments,
    required this.wouldBuyAgain,
    required this.updatedAt,
  });

  /// Creates a [Review] from a database row map.
  factory Review.fromMap(Map<String, dynamic> map) {
    return Review(
      id: map['id'] as int?,
      drinkId: map['drink_id'] as int,
      reviewerId: map['reviewer_id'] as int,
      rating: (map['rating'] as num).toDouble(),
      comments: map['comments'] as String,
      wouldBuyAgain: (map['would_buy_again'] as int) == 1,
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Converts this [Review] to a map suitable for database storage.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'drink_id': drinkId,
      'reviewer_id': reviewerId,
      'rating': rating,
      'comments': comments,
      'would_buy_again': wouldBuyAgain ? 1 : 0,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Creates a copy of this [Review] with the given fields replaced.
  Review copyWith({
    int? id,
    int? drinkId,
    int? reviewerId,
    double? rating,
    String? comments,
    bool? wouldBuyAgain,
    DateTime? updatedAt,
  }) {
    return Review(
      id: id ?? this.id,
      drinkId: drinkId ?? this.drinkId,
      reviewerId: reviewerId ?? this.reviewerId,
      rating: rating ?? this.rating,
      comments: comments ?? this.comments,
      wouldBuyAgain: wouldBuyAgain ?? this.wouldBuyAgain,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Validates that the rating is within the allowed range and step.
  ///
  /// Allowed values are 1.0 to 5.0 in 0.5 increments.
  static bool isValidRating(double rating) {
    if (rating < 1.0 || rating > 5.0) {
      return false;
    }
    // Check if it's a multiple of 0.5
    return (rating * 2).round() == rating * 2;
  }

  /// Returns the rating as a display string (e.g., "4.5 ★").
  String get ratingDisplay {
    return '${rating.toStringAsFixed(1)} ★';
  }

  /// Returns a list of star characters representing the rating visually.
  /// Full stars: ★, Half stars: ☆, Empty stars: ☆
  List<String> get starCharacters {
    final stars = <String>[];
    final fullStars = rating.floor();
    final hasHalfStar = (rating - fullStars) >= 0.5;

    for (int i = 0; i < fullStars; i++) {
      stars.add('★');
    }
    if (hasHalfStar) {
      stars.add('½');
    }
    final emptyStars = 5 - fullStars - (hasHalfStar ? 1 : 0);
    for (int i = 0; i < emptyStars; i++) {
      stars.add('☆');
    }
    return stars;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Review &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          drinkId == other.drinkId &&
          reviewerId == other.reviewerId &&
          rating == other.rating &&
          comments == other.comments &&
          wouldBuyAgain == other.wouldBuyAgain &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode =>
      id.hashCode ^
      drinkId.hashCode ^
      reviewerId.hashCode ^
      rating.hashCode ^
      comments.hashCode ^
      wouldBuyAgain.hashCode ^
      updatedAt.hashCode;

  @override
  String toString() {
    return 'Review(id: $id, drinkId: $drinkId, reviewerId: $reviewerId, '
        'rating: $rating, comments: $comments, wouldBuyAgain: $wouldBuyAgain, '
        'updatedAt: $updatedAt)';
  }
}
