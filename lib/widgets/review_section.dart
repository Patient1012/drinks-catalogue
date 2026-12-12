/// Widget for displaying and editing a reviewer's review of a drink.
///
/// Shows rating, comments, would-buy-again, and last updated timestamp.
library;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../models/review.dart';
import '../../models/reviewer.dart';
import 'rating_display.dart';

/// Displays a single review in a card format.
class ReviewSection extends StatelessWidget {
  /// The review to display.
  final Review review;

  /// The reviewer who wrote this review.
  final Reviewer reviewer;

  /// Whether this review belongs to the current user (enables editing).
  final bool isCurrentUser;

  /// Callback when the edit button is pressed.
  final VoidCallback? onEdit;

  /// Creates a [ReviewSection].
  const ReviewSection({
    super.key,
    required this.review,
    required this.reviewer,
    this.isCurrentUser = false,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: reviewer name and edit button
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: colourScheme.primaryContainer,
                  child: Text(
                    reviewer.name.isNotEmpty
                        ? reviewer.name[0].toUpperCase()
                        : '?',
                    style: textTheme.titleMedium?.copyWith(
                      color: colourScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reviewer.name,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Updated ${_formatDateTime(review.updatedAt)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colourScheme.onSurfaceVariant.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isCurrentUser && onEdit != null)
                  IconButton(
                    icon: Icon(
                      Icons.edit,
                      color: colourScheme.primary,
                      size: 20,
                    ),
                    onPressed: onEdit,
                    tooltip: 'Edit review',
                    constraints: const BoxConstraints(
                      minWidth: 40,
                      minHeight: 40,
                    ),
                    padding: EdgeInsets.zero,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            // Rating
            Row(
              children: [
                Text(
                  'Rating: ',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colourScheme.onSurfaceVariant,
                  ),
                ),
                RatingDisplay(
                  rating: review.rating,
                  starSize: 22,
                  showNumeric: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Would buy again
            Row(
              children: [
                Icon(
                  review.wouldBuyAgain ? Icons.check_circle : Icons.cancel,
                  color: review.wouldBuyAgain
                      ? colourScheme.secondary
                      : colourScheme.error,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  review.wouldBuyAgain
                      ? 'Would buy again'
                      : 'Would not buy again',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: review.wouldBuyAgain
                        ? colourScheme.secondary
                        : colourScheme.error,
                  ),
                ),
              ],
            ),
            // Comments
            if (review.comments.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Comments',
                style: textTheme.labelLarge?.copyWith(
                  color: colourScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(review.comments, style: textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }

  /// Formats a date time for display.
  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return 'just now';
        }
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'yesterday at ${DateFormat('HH:mm').format(dateTime)}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('d MMM yyyy, HH:mm').format(dateTime);
    }
  }
}

/// Widget for editing a review.
///
/// Provides interactive rating input, comments field, and would-buy-again toggle.
class ReviewEditor extends StatefulWidget {
  /// The existing review to edit, or null for a new review.
  final Review? existingReview;

  /// The reviewer ID for this review.
  final int reviewerId;

  /// The drink ID this review is for.
  final int drinkId;

  /// Callback when the review is saved.
  final Future<void> Function(Review review) onSave;

  /// Callback when editing is cancelled.
  final VoidCallback? onCancel;

  /// Creates a [ReviewEditor].
  const ReviewEditor({
    super.key,
    this.existingReview,
    required this.reviewerId,
    required this.drinkId,
    required this.onSave,
    this.onCancel,
  });

  @override
  State<ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends State<ReviewEditor> {
  late double _rating;
  late final TextEditingController _commentsController;
  late bool _wouldBuyAgain;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _rating = widget.existingReview?.rating ?? 3.0;
    _commentsController = TextEditingController(
      text: widget.existingReview?.comments ?? '',
    );
    _wouldBuyAgain = widget.existingReview?.wouldBuyAgain ?? true;
  }

  @override
  void dispose() {
    _commentsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return AlertDialog(
      title: Text(
        widget.existingReview == null ? 'Add Review' : 'Edit Review',
        style: textTheme.headlineSmall,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Rating input
            Text('Rating', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            RatingInput(
              initialRating: _rating,
              onRatingChanged: (value) => setState(() => _rating = value),
              starSize: 36,
            ),
            const SizedBox(height: 20),
            // Would buy again
            SwitchListTile(
              title: Text('Would buy again', style: textTheme.titleMedium),
              value: _wouldBuyAgain,
              onChanged: (value) => setState(() => _wouldBuyAgain = value),
              contentPadding: EdgeInsets.zero,
              activeThumbColor: colourScheme.secondary,
            ),
            const SizedBox(height: 20),
            // Comments
            Text('Comments (optional)', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _commentsController,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Your thoughts on this drink...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : widget.onCancel,
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _handleSave,
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);

    final review = Review(
      id: widget.existingReview?.id,
      drinkId: widget.drinkId,
      reviewerId: widget.reviewerId,
      rating: _rating,
      comments: _commentsController.text.trim(),
      wouldBuyAgain: _wouldBuyAgain,
      updatedAt: DateTime.now(),
    );

    try {
      await widget.onSave(review);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to save review: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

/// Compact review summary for list views.
class ReviewSummary extends StatelessWidget {
  final Review review;
  final Reviewer reviewer;

  const ReviewSummary({
    super.key,
    required this.review,
    required this.reviewer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colourScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colourScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: colourScheme.primaryContainer,
                child: Text(
                  reviewer.name.isNotEmpty
                      ? reviewer.name[0].toUpperCase()
                      : '?',
                  style: textTheme.labelMedium?.copyWith(
                    color: colourScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                reviewer.name,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              CompactRatingDisplay(rating: review.rating, starSize: 14),
            ],
          ),
          if (review.comments.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.comments,
              style: textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                review.wouldBuyAgain ? Icons.check_circle : Icons.cancel,
                size: 14,
                color: review.wouldBuyAgain
                    ? colourScheme.secondary
                    : colourScheme.error,
              ),
              const SizedBox(width: 4),
              Text(
                review.wouldBuyAgain
                    ? 'Would buy again'
                    : 'Would not buy again',
                style: textTheme.bodySmall?.copyWith(
                  color: review.wouldBuyAgain
                      ? colourScheme.secondary
                      : colourScheme.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
