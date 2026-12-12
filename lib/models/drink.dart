/// Represents a drink entry in the catalogue.
///
/// Contains all the core information about a drink including its name,
/// brand, category, volume, retailer, price, and optional photo.
class Drink {
  /// Unique identifier for the drink.
  final int? id;

  /// Name of the drink (e.g., "Chardonnay", "IPA").
  final String name;

  /// Brand or producer of the drink.
  final String brand;

  /// Category of the drink (e.g., "Wine", "Beer", "Cider").
  final String category;

  /// Volume in millilitres.
  final int volumeMl;

  /// Retailer where the drink was purchased.
  final String retailer;

  /// Purchase price in pence (stored as integer to avoid floating-point issues).
  final int pricePence;

  /// Optional local file path to a photograph of the drink.
  final String? photoPath;

  /// Timestamp when the drink record was created.
  final DateTime createdAt;

  /// Timestamp when the drink record was last updated.
  final DateTime updatedAt;

  /// Whether this drink is marked as a favourite.
  final bool isFavourite;

  /// Creates a new [Drink] instance.
  const Drink({
    this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.volumeMl,
    required this.retailer,
    required this.pricePence,
    this.photoPath,
    required this.createdAt,
    required this.updatedAt,
    this.isFavourite = false,
  });

  /// Creates a [Drink] from a database row map.
  factory Drink.fromMap(Map<String, dynamic> map) {
    return Drink(
      id: map['id'] as int?,
      name: map['name'] as String,
      brand: map['brand'] as String,
      category: map['category'] as String,
      volumeMl: map['volume_ml'] as int,
      retailer: map['retailer'] as String,
      pricePence: map['price_pence'] as int,
      photoPath: map['photo_path'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      isFavourite: (map['is_favourite'] as int) == 1,
    );
  }

  /// Converts this [Drink] to a map suitable for database storage.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'brand': brand,
      'category': category,
      'volume_ml': volumeMl,
      'retailer': retailer,
      'price_pence': pricePence,
      'photo_path': photoPath,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_favourite': isFavourite ? 1 : 0,
    };
  }

  /// Creates a copy of this [Drink] with the given fields replaced.
  Drink copyWith({
    int? id,
    String? name,
    String? brand,
    String? category,
    int? volumeMl,
    String? retailer,
    int? pricePence,
    String? photoPath,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isFavourite,
  }) {
    return Drink(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      volumeMl: volumeMl ?? this.volumeMl,
      retailer: retailer ?? this.retailer,
      pricePence: pricePence ?? this.pricePence,
      photoPath: photoPath ?? this.photoPath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isFavourite: isFavourite ?? this.isFavourite,
    );
  }

  /// Returns the price formatted as pounds and pence (e.g., "£12.50").
  String get formattedPrice {
    final pounds = pricePence ~/ 100;
    final pence = pricePence % 100;
    return '£$pounds.${pence.toString().padLeft(2, '0')}';
  }

  /// Returns the volume formatted with units (e.g., "750ml").
  String get formattedVolume {
    return '${volumeMl}ml';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Drink &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          brand == other.brand &&
          category == other.category &&
          volumeMl == other.volumeMl &&
          retailer == other.retailer &&
          pricePence == other.pricePence &&
          photoPath == other.photoPath &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          isFavourite == other.isFavourite;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      brand.hashCode ^
      category.hashCode ^
      volumeMl.hashCode ^
      retailer.hashCode ^
      pricePence.hashCode ^
      photoPath.hashCode ^
      createdAt.hashCode ^
      updatedAt.hashCode ^
      isFavourite.hashCode;

  @override
  String toString() {
    return 'Drink(id: $id, name: $name, brand: $brand, category: $category, '
        'volumeMl: $volumeMl, retailer: $retailer, pricePence: $pricePence, '
        'photoPath: $photoPath, createdAt: $createdAt, updatedAt: $updatedAt, '
        'isFavourite: $isFavourite)';
  }
}
