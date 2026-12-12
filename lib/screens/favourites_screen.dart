/// Screen displaying favourite drinks.
///
/// Shows only drinks marked as favourites with the same functionality as the main catalogue.
library;

import 'package:material_ui/material_ui.dart';

import '../models/drink.dart';
import '../services/drink_service.dart';
import '../widgets/drink_card.dart';
import 'drink_details_screen.dart';

/// Screen showing all favourite drinks.
class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  final DrinkService _drinkService = DrinkService.shared();
  final TextEditingController _searchController = TextEditingController();

  List<Drink> _favourites = [];
  bool _isLoading = true;
  int _searchRequest = 0;

  @override
  void initState() {
    super.initState();
    _loadFavourites();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFavourites() async {
    setState(() => _isLoading = true);
    try {
      final drinks = await _drinkService.getAllDrinks(
        searchQuery: _searchController.text,
        favouritesOnly: true,
        sortBy: 'updated_at',
        ascending: false,
      );
      if (mounted) {
        setState(() {
          _favourites = drinks;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load favourites: $e')),
        );
      }
    }
  }

  void _onSearchChanged() {
    // Debounce search; only the most recent keystroke triggers a query.
    final request = ++_searchRequest;
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted && request == _searchRequest) {
        _loadFavourites();
      }
    });
  }

  Future<void> _navigateToDetails(Drink drink) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => DrinkDetailsScreen(drink: drink)),
    );
    if (result == true && mounted) {
      _loadFavourites();
    }
  }

  Future<void> _toggleFavourite(Drink drink) async {
    try {
      await _drinkService.toggleFavourite(drink.id!, !drink.isFavourite);
      if (mounted) {
        setState(() {
          _favourites.removeWhere((d) => d.id == drink.id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from favourites'),
            duration: Duration(seconds: 2),
          ),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favourites')),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search favourites...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadFavourites();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          // Favourites list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _favourites.isEmpty
                ? _EmptyFavourites(
                    hasSearch: _searchController.text.isNotEmpty,
                    onClearSearch: () {
                      _searchController.clear();
                      _loadFavourites();
                    },
                  )
                : RefreshIndicator(
                    onRefresh: _loadFavourites,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: _favourites.length,
                      itemBuilder: (context, index) {
                        final drink = _favourites[index];
                        return DrinkCard(
                          drink: drink,
                          onTap: () => _navigateToDetails(drink),
                          onFavouriteToggle: () => _toggleFavourite(drink),
                          showFavouriteButton: true,
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Empty state for favourites screen.
class _EmptyFavourites extends StatelessWidget {
  final bool hasSearch;
  final VoidCallback onClearSearch;

  const _EmptyFavourites({
    required this.hasSearch,
    required this.onClearSearch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasSearch ? Icons.search_off : Icons.favorite_border,
              size: 80,
              color: colourScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              hasSearch
                  ? 'No favourites match your search.'
                  : 'No favourites yet.',
              style: textTheme.headlineSmall?.copyWith(
                color: colourScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              hasSearch
                  ? 'Try a different search term.'
                  : 'Mark drinks as favourites from the main catalogue.',
              style: textTheme.bodyMedium?.copyWith(
                color: colourScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
            if (hasSearch) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onClearSearch,
                icon: const Icon(Icons.filter_alt_off),
                label: const Text('Clear search'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
