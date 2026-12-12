/// Widget for displaying a drink in a list or grid.
///
/// Shows key drink information in a card format with optional favourite button.
library;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../models/drink.dart';

/// A card widget displaying a drink summary.
class DrinkCard extends StatelessWidget {
  /// The drink to display.
  final Drink drink;

  /// Callback when the card is tapped.
  final VoidCallback? onTap;

  /// Callback when the favourite button is pressed.
  final VoidCallback? onFavouriteToggle;

  /// Whether to show the favourite button.
  final bool showFavouriteButton;

  /// Creates a [DrinkCard].
  const DrinkCard({
    super.key,
    required this.drink,
    this.onTap,
    this.onFavouriteToggle,
    this.showFavouriteButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: name and favourite button
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          drink.name,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          drink.brand,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colourScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (showFavouriteButton && onFavouriteToggle != null)
                    IconButton(
                      icon: Icon(
                        drink.isFavourite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: drink.isFavourite
                            ? colourScheme.error
                            : colourScheme.onSurfaceVariant,
                        size: 22,
                      ),
                      onPressed: onFavouriteToggle,
                      tooltip: drink.isFavourite
                          ? 'Remove from favourites'
                          : 'Add to favourites',
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // Category and volume row
              Row(
                children: [
                  _CategoryChip(category: drink.category),
                  const SizedBox(height: 8),
                  const SizedBox(width: 12),
                  Text(
                    drink.formattedVolume,
                    style: textTheme.bodySmall?.copyWith(
                      color: colourScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Retailer and price row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      drink.retailer,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colourScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    drink.formattedPrice,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colourScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Date added
              Text(
                'Added ${_formatDate(drink.createdAt)}',
                style: textTheme.bodySmall?.copyWith(
                  color: colourScheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Formats a date for display.
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date).inDays;

    if (difference == 0) {
      return 'today';
    } else if (difference == 1) {
      return 'yesterday';
    } else if (difference < 7) {
      return '$difference days ago';
    } else {
      return DateFormat('d MMM yyyy').format(date);
    }
  }
}

/// Small chip widget for displaying a drink category.
class _CategoryChip extends StatelessWidget {
  final String category;

  const _CategoryChip({required this.category});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;

    // Assign colours based on category for visual distinction
    final Color chipColour;
    switch (category.toLowerCase()) {
      case 'wine':
        chipColour = const Color(0xFF8B0000); // Dark red
        break;
      case 'beer':
        chipColour = const Color(0xFFB8860B); // Dark goldenrod
        break;
      case 'cider':
        chipColour = const Color(0xFF228B22); // Forest green
        break;
      case 'spirits':
        chipColour = const Color(0xFF4B0082); // Indigo
        break;
      default:
        chipColour = colourScheme.primary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: chipColour.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: chipColour.withValues(alpha: 0.5)),
      ),
      child: Text(
        category,
        style: theme.textTheme.labelSmall?.copyWith(
          color: chipColour,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
