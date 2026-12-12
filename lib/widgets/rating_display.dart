/// Widgets for displaying and inputting star ratings.
///
/// Supports half-star increments (0.5 steps) from 1.0 to 5.0.
library;

import 'package:material_ui/material_ui.dart';

/// Displays a rating as a row of star icons.
///
/// Read-only display widget. For interactive rating input, use [RatingInput].
class RatingDisplay extends StatelessWidget {
  /// The rating value to display (1.0 to 5.0 in 0.5 increments).
  final double rating;

  /// Size of each star icon.
  final double starSize;

  /// Color of filled stars.
  final Color? filledColor;

  /// Color of empty stars.
  final Color? emptyColor;

  /// Color of half-star indicator.
  final Color? halfColor;

  /// Whether to show the numeric rating alongside stars.
  final bool showNumeric;

  /// Creates a [RatingDisplay].
  const RatingDisplay({
    super.key,
    required this.rating,
    this.starSize = 20,
    this.filledColor,
    this.emptyColor,
    this.halfColor,
    this.showNumeric = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;

    final filled = filledColor ?? colourScheme.primary;
    final empty = emptyColor ?? colourScheme.outlineVariant;
    final half = halfColor ?? colourScheme.primary;

    final fullStars = rating.floor();
    final hasHalfStar = (rating - fullStars) >= 0.5;
    final emptyStars = 5 - fullStars - (hasHalfStar ? 1 : 0);

    final stars = <Widget>[];

    // Full stars
    for (int i = 0; i < fullStars; i++) {
      stars.add(Icon(Icons.star, size: starSize, color: filled));
    }

    // Half star
    if (hasHalfStar) {
      stars.add(Icon(Icons.star_half, size: starSize, color: half));
    }

    // Empty stars
    for (int i = 0; i < emptyStars; i++) {
      stars.add(Icon(Icons.star_border, size: starSize, color: empty));
    }

    if (showNumeric) {
      stars.add(const SizedBox(width: 6));
      stars.add(
        Text(
          rating.toStringAsFixed(1),
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: filled,
          ),
        ),
      );
    }

    return Row(mainAxisSize: MainAxisSize.min, children: stars);
  }
}

/// Interactive widget for inputting a rating with half-star precision.
///
/// Allows tapping to set rating from 1.0 to 5.0 in 0.5 increments.
class RatingInput extends StatefulWidget {
  /// Current rating value.
  final double initialRating;

  /// Callback when rating changes.
  final ValueChanged<double> onRatingChanged;

  /// Size of each star icon.
  final double starSize;

  /// Color of filled stars.
  final Color? filledColor;

  /// Color of empty stars.
  final Color? emptyColor;

  /// Whether the input is enabled.
  final bool enabled;

  /// Creates a [RatingInput].
  const RatingInput({
    super.key,
    required this.initialRating,
    required this.onRatingChanged,
    this.starSize = 32,
    this.filledColor,
    this.emptyColor,
    this.enabled = true,
  });

  @override
  State<RatingInput> createState() => _RatingInputState();
}

class _RatingInputState extends State<RatingInput> {
  late double _currentRating;

  @override
  void initState() {
    super.initState();
    _currentRating = widget.initialRating.clamp(1.0, 5.0);
    // Snap to nearest 0.5
    _currentRating = (_currentRating * 2).round() / 2;
  }

  /// Sets the rating and notifies the parent, snapping to a half star.
  void _setRating(double value) {
    final snapped = (value.clamp(1.0, 5.0) * 2).round() / 2;
    if (snapped == _currentRating) {
      return;
    }
    setState(() => _currentRating = snapped);
    widget.onRatingChanged(snapped);
  }

  @override
  Widget build(BuildContext context) {
    final colourScheme = Theme.of(context).colorScheme;

    final filled = widget.filledColor ?? colourScheme.primary;
    final empty = widget.emptyColor ?? colourScheme.outlineVariant;

    // Five star positions. Each star is split into two tap halves so the user
    // can choose a whole or half star for that position.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starNumber = index + 1;
        final double threshold = starNumber.toDouble();

        final IconData iconData;
        final Color iconColor;
        if (_currentRating >= threshold) {
          iconData = Icons.star;
          iconColor = filled;
        } else if (_currentRating >= threshold - 0.5) {
          iconData = Icons.star_half;
          iconColor = filled;
        } else {
          iconData = Icons.star_border;
          iconColor = empty;
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: widget.enabled
              ? (details) {
                  // Left half of the star selects the half star, the right
                  // half selects the whole star. The minimum is 1.0 stars.
                  final isLeftHalf =
                      details.localPosition.dx < widget.starSize / 2;
                  final value = isLeftHalf ? threshold - 0.5 : threshold;
                  _setRating(value);
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Icon(iconData, size: widget.starSize, color: iconColor),
          ),
        );
      }),
    );
  }
}

/// Compact rating display for list items.
class CompactRatingDisplay extends StatelessWidget {
  final double rating;
  final double? starSize;
  final bool showValue;

  const CompactRatingDisplay({
    super.key,
    required this.rating,
    this.starSize = 14,
    this.showValue = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RatingDisplay(
          rating: rating,
          starSize: starSize!,
          filledColor: colourScheme.primary,
          emptyColor: colourScheme.outlineVariant,
        ),
        if (showValue) ...[
          const SizedBox(width: 4),
          Text(
            rating.toStringAsFixed(1),
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: colourScheme.primary,
            ),
          ),
        ],
      ],
    );
  }
}
