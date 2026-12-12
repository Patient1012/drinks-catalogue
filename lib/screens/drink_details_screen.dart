/// Screen displaying detailed information about a drink.
///
/// Shows all drink data, both reviews, and allows editing/deleting.
library;

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/drink.dart';
import '../models/review.dart';
import '../models/reviewer.dart';
import '../services/drink_service.dart';
import '../services/photo_service.dart';
import '../services/review_service.dart';
import '../widgets/review_section.dart';
import 'edit_drink_screen.dart';

/// Detail screen for a single drink.
class DrinkDetailsScreen extends StatefulWidget {
  final Drink drink;

  const DrinkDetailsScreen({super.key, required this.drink});

  @override
  State<DrinkDetailsScreen> createState() => _DrinkDetailsScreenState();
}

class _DrinkDetailsScreenState extends State<DrinkDetailsScreen> {
  final DrinkService _drinkService = DrinkService.shared();
  final ReviewService _reviewService = ReviewService.shared();
  final ReviewerService _reviewerService = ReviewerService.shared();
  final PhotoService _photoService = PhotoService();

  late Drink _drink;
  List<Review> _reviews = [];
  List<Reviewer> _reviewers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _drink = widget.drink;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _reviewService.getReviewsForDrink(_drink.id!),
        _reviewerService.getAllReviewers(),
        _drinkService.getDrink(_drink.id!),
      ]);
      if (mounted) {
        setState(() {
          _reviews = results[0] as List<Review>;
          _reviewers = results[1] as List<Reviewer>;
          // Reload the drink itself so edits made on the edit screen are
          // reflected here without needing to leave and re-enter the screen.
          final refreshedDrink = results[2] as Drink?;
          if (refreshedDrink != null) {
            _drink = refreshedDrink;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load details: $e')));
      }
    }
  }

  Reviewer? _getReviewer(int reviewerId) {
    try {
      return _reviewers.firstWhere((r) => r.id == reviewerId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _navigateToEdit() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditDrinkScreen(drink: _drink)),
    );
    if (result == true && mounted) {
      _loadData();
    }
  }

  Future<void> _showAddReviewDialog(int reviewerId) async {
    final reviewer = _getReviewer(reviewerId);
    if (reviewer == null) return;

    Review? existingReview;
    try {
      existingReview = _reviews.firstWhere((r) => r.reviewerId == reviewerId);
    } catch (_) {
      existingReview = null;
    }

    final reviewService = ReviewService.shared();

    await showDialog(
      context: context,
      builder: (context) => ReviewEditor(
        existingReview: existingReview,
        reviewerId: reviewerId,
        drinkId: _drink.id!,
        onSave: (review) async {
          await reviewService.upsertReview(review);
        },
        onCancel: () => Navigator.of(context).pop(),
      ),
    );

    _loadData();
  }

  Future<void> _deleteDrink() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Drink'),
        content: Text(
          'Are you sure you want to delete "${_drink.name}"? This will also delete all associated reviews.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _drinkService.deleteDrink(_drink.id!);
        // Remove the stored photo too; reviews are removed by the database
        // cascade constraint when the drink row is deleted.
        await _photoService.deletePhoto(_drink.photoPath);
        if (mounted) {
          Navigator.of(context)
              .pop(true); // Return true to indicate data changed
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to delete drink: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Drink Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_drink.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: Icon(
              _drink.isFavourite ? Icons.favorite : Icons.favorite_border,
            ),
            color: _drink.isFavourite ? colourScheme.error : null,
            onPressed: _toggleFavourite,
            tooltip: _drink.isFavourite
                ? 'Remove from favourites'
                : 'Add to favourites',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _navigateToEdit();
              } else if (value == 'delete') {
                _deleteDrink();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: ListTile(leading: Icon(Icons.edit), title: Text('Edit')),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete, color: Colors.red),
                  title: Text('Delete', style: TextStyle(color: Colors.red)),
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Photo
                    if (_drink.photoPath != null) ...[
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(_drink.photoPath!),
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              height: 200,
                              color: colourScheme.surfaceContainerHighest,
                              child: Icon(
                                Icons.image_not_supported,
                                size: 64,
                                color: colourScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    // Basic info card
                    _InfoCard(
                      title: 'Details',
                      children: [
                        _DetailRow(label: 'Brand', value: _drink.brand),
                        _DetailRow(label: 'Category', value: _drink.category),
                        _DetailRow(
                          label: 'Volume',
                          value: _drink.formattedVolume,
                        ),
                        _DetailRow(label: 'Retailer', value: _drink.retailer),
                        _DetailRow(
                          label: 'Price',
                          value: _drink.formattedPrice,
                        ),
                        _DetailRow(
                          label: 'Added',
                          value: DateFormat('d MMM yyyy, HH:mm')
                              .format(_drink.createdAt),
                        ),
                        _DetailRow(
                          label: 'Updated',
                          value: DateFormat('d MMM yyyy, HH:mm')
                              .format(_drink.updatedAt),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Reviews section
                    _ReviewsSection(
                      drink: _drink,
                      reviews: _reviews,
                      reviewers: _reviewers,
                      onAddReview: _showAddReviewDialog,
                      onRefresh: _loadData,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _toggleFavourite() async {
    try {
      await _drinkService.toggleFavourite(_drink.id!, !_drink.isFavourite);
      if (mounted) {
        setState(
          () => _drink = _drink.copyWith(isFavourite: !_drink.isFavourite),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update favourite: $e')),
        );
      }
    }
  }
}

/// Card widget for grouped information.
class _InfoCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _InfoCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Row widget for a label-value pair.
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: colourScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Section displaying reviews for a drink.
class _ReviewsSection extends StatelessWidget {
  final Drink drink;
  final List<Review> reviews;
  final List<Reviewer> reviewers;
  final void Function(int reviewerId) onAddReview;
  final Future<void> Function() onRefresh;

  const _ReviewsSection({
    required this.drink,
    required this.reviews,
    required this.reviewers,
    required this.onAddReview,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Reviews',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            if (reviewers.length > reviews.length)
              TextButton.icon(
                onPressed: () => _showReviewerSelector(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Review'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (reviews.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.rate_review_outlined,
                      size: 48,
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No reviews yet',
                      style: textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Be the first to review this drink!',
                      style: textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Column(
            children: reviews.map((review) {
              final reviewer = reviewers.firstWhere(
                (r) => r.id == review.reviewerId,
                orElse: () => Reviewer(
                  id: review.reviewerId,
                  name: 'Reviewer ${review.reviewerId}',
                ),
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ReviewSection(
                  review: review,
                  reviewer: reviewer,
                  isCurrentUser: true,
                  onEdit: () => onAddReview(review.reviewerId),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  void _showReviewerSelector(BuildContext context) {
    final reviewersWithoutReview = reviewers.where((r) {
      return !reviews.any((rev) => rev.reviewerId == r.id);
    }).toList();

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Select Reviewer',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            ...reviewersWithoutReview.map(
              (reviewer) => ListTile(
                leading: CircleAvatar(
                  child: Text(
                    reviewer.name.isNotEmpty
                        ? reviewer.name[0].toUpperCase()
                        : '?',
                  ),
                ),
                title: Text(reviewer.name),
                onTap: () {
                  Navigator.of(context).pop();
                  onAddReview(reviewer.id);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
