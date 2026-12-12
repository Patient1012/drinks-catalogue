import 'package:flutter_test/flutter_test.dart';
import 'package:drinks_catalogue/models/drink.dart';

void main() {
  final createdAt = DateTime(2026, 1, 15, 10, 30);
  final updatedAt = DateTime(2026, 2, 20, 18, 0);

  Drink buildDrink() {
    return Drink(
      id: 7,
      name: 'Chardonnay',
      brand: 'Tesco Finest',
      category: 'Wine',
      volumeMl: 750,
      retailer: 'Tesco',
      pricePence: 1250,
      photoPath: '/tmp/chardonnay.jpg',
      createdAt: createdAt,
      updatedAt: updatedAt,
      isFavourite: true,
    );
  }

  group('Drink creation', () {
    test('stores all provided values', () {
      final drink = buildDrink();

      expect(drink.id, 7);
      expect(drink.name, 'Chardonnay');
      expect(drink.brand, 'Tesco Finest');
      expect(drink.category, 'Wine');
      expect(drink.volumeMl, 750);
      expect(drink.retailer, 'Tesco');
      expect(drink.pricePence, 1250);
      expect(drink.photoPath, '/tmp/chardonnay.jpg');
      expect(drink.createdAt, createdAt);
      expect(drink.updatedAt, updatedAt);
      expect(drink.isFavourite, true);
    });

    test('defaults isFavourite to false and photoPath to null', () {
      final drink = Drink(
        name: 'Lager',
        brand: 'Generic',
        category: 'Beer',
        volumeMl: 330,
        retailer: 'Aldi',
        pricePence: 99,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      expect(drink.isFavourite, false);
      expect(drink.photoPath, isNull);
    });
  });

  group('Drink serialisation', () {
    test('toMap produces database column names', () {
      final map = buildDrink().toMap();

      expect(map['id'], 7);
      expect(map['name'], 'Chardonnay');
      expect(map['volume_ml'], 750);
      expect(map['price_pence'], 1250);
      expect(map['photo_path'], '/tmp/chardonnay.jpg');
      expect(map['is_favourite'], 1);
      expect(map['created_at'], createdAt.toIso8601String());
      expect(map['updated_at'], updatedAt.toIso8601String());
    });

    test('fromMap reconstructs an equal drink', () {
      final original = buildDrink();
      final restored = Drink.fromMap(original.toMap());

      expect(restored, original);
    });

    test('fromMap handles a drink without a photo', () {
      final drink = Drink(
        name: 'Lager',
        brand: 'Generic',
        category: 'Beer',
        volumeMl: 330,
        retailer: 'Aldi',
        pricePence: 99,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      final restored = Drink.fromMap(drink.toMap());

      expect(restored.photoPath, isNull);
      expect(restored.isFavourite, false);
    });
  });

  group('Drink price and volume handling', () {
    test('formats whole-pound prices with two decimal places', () {
      final drink = buildDrink().copyWith(pricePence: 1200);

      expect(drink.formattedPrice, '£12.00');
    });

    test('formats pence below one pound correctly', () {
      final drink = buildDrink().copyWith(pricePence: 99);

      expect(drink.formattedPrice, '£0.99');
    });

    test('formats volumes in millilitres', () {
      final drink = buildDrink().copyWith(volumeMl: 750);

      expect(drink.formattedVolume, '750ml');
    });
  });

  group('Drink copyWith', () {
    test('replaces only the supplied fields', () {
      final original = buildDrink();
      final updated = original.copyWith(
        name: 'Sauvignon Blanc',
        isFavourite: false,
      );

      expect(updated.name, 'Sauvignon Blanc');
      expect(updated.isFavourite, false);
      expect(updated.brand, original.brand);
      expect(updated.pricePence, original.pricePence);
      expect(updated.id, original.id);
    });
  });
}
