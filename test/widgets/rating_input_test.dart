import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:drinks_catalogue/widgets/rating_display.dart';

void main() {
  Future<List<double>> pumpInput(
    WidgetTester tester, {
    double initialRating = 3.0,
  }) async {
    final values = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: RatingInput(
              initialRating: initialRating,
              onRatingChanged: values.add,
            ),
          ),
        ),
      ),
    );
    return values;
  }

  Finder starIcons() => find.descendant(
    of: find.byType(RatingInput),
    matching: find.byType(Icon),
  );

  testWidgets('renders exactly five stars', (tester) async {
    await pumpInput(tester);

    expect(starIcons(), findsNWidgets(5));
  });

  testWidgets('tapping the right half of a star selects a whole star', (
    tester,
  ) async {
    final values = await pumpInput(tester);

    final fifthStar = tester.getRect(starIcons().at(4));
    await tester.tapAt(
      Offset(fifthStar.left + fifthStar.width * 0.75, fifthStar.center.dy),
    );
    await tester.pump();

    expect(values.last, 5.0);
  });

  testWidgets('tapping the left half of a star selects a half star', (
    tester,
  ) async {
    final values = await pumpInput(tester);

    final secondStar = tester.getRect(starIcons().at(1));
    await tester.tapAt(
      Offset(secondStar.left + secondStar.width * 0.25, secondStar.center.dy),
    );
    await tester.pump();

    expect(values.last, 1.5);
  });

  testWidgets('the lowest possible rating is one star, never zero', (
    tester,
  ) async {
    final values = await pumpInput(tester);

    final firstStar = tester.getRect(starIcons().at(0));
    await tester.tapAt(
      Offset(firstStar.left + firstStar.width * 0.25, firstStar.center.dy),
    );
    await tester.pump();

    expect(values.last, 1.0);
  });

  testWidgets('initial rating snaps to the nearest half star', (tester) async {
    await pumpInput(tester, initialRating: 3.3);

    // 3.3 snaps to 3.5: three full stars, one half star, one empty star.
    expect(find.byIcon(Icons.star), findsNWidgets(3));
    expect(find.byIcon(Icons.star_half), findsOneWidget);
    expect(find.byIcon(Icons.star_border), findsOneWidget);
  });
}
