/// Main screen displaying the drinks catalogue.
///
/// Provides search, filtering, and navigation to drink details and adding drinks.
library;

import 'package:material_ui/material_ui.dart';

import '../models/drink.dart';
import '../services/drink_service.dart';
import '../widgets/drink_card.dart';
import 'add_drink_screen.dart';
import 'drink_details_screen.dart';

/// Main catalogue screen showing all drinks.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DrinkService _drinkService = DrinkService.shared();
  final TextEditingController _searchController = TextEditingController();

  List<Drink> _drinks = [];
  List<String> _categories = [];
  String? _selectedCategory;
  bool _isLoading = true;
  String _sortBy = 'updated_at';
  bool _ascending = false;
  int _searchRequest = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _drinkService.getAllDrinks(
          searchQuery: _searchController.text,
          category: _selectedCategory,
          sortBy: _sortBy,
          ascending: _ascending,
        ),
        _drinkService.getCategories(),
      ]);
      if (mounted) {
        setState(() {
          _drinks = results[0] as List<Drink>;
          _categories = results[1] as List<String>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load drinks: $e')));
      }
    }
  }

  void _onSearchChanged() {
    // Debounce search so we do not query the database on every keystroke.
    // The request counter ensures only the most recent keystroke runs a query.
    final request = ++_searchRequest;
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted && request == _searchRequest) {
        _loadData();
      }
    });
  }

  void _onCategoryChanged(String? category) {
    setState(() => _selectedCategory = category);
    _loadData();
  }

  void _onSortChanged(String sortBy, bool ascending) {
    setState(() {
      _sortBy = sortBy;
      _ascending = ascending;
    });
    _loadData();
  }

  Future<void> _navigateToAddDrink() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddDrinkScreen()),
    );
    if (result == true && mounted) {
      _loadData();
    }
  }

  Future<void> _navigateToDrinkDetails(Drink drink) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => DrinkDetailsScreen(drink: drink)),
    );
    if (result == true && mounted) {
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Drinks Catalogue'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort',
            onSelected: (value) {
              final parts = value.split(':');
              _onSortChanged(parts[0], parts[1] == 'asc');
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'name:asc', child: Text('Name (A-Z)')),
              const PopupMenuItem(
                value: 'name:desc',
                child: Text('Name (Z-A)'),
              ),
              const PopupMenuItem(
                value: 'brand:asc',
                child: Text('Brand (A-Z)'),
              ),
              const PopupMenuItem(
                value: 'brand:desc',
                child: Text('Brand (Z-A)'),
              ),
              const PopupMenuItem(
                value: 'category:asc',
                child: Text('Category (A-Z)'),
              ),
              const PopupMenuItem(
                value: 'category:desc',
                child: Text('Category (Z-A)'),
              ),
              const PopupMenuItem(
                value: 'price_pence:asc',
                child: Text('Price (Low-High)'),
              ),
              const PopupMenuItem(
                value: 'price_pence:desc',
                child: Text('Price (High-Low)'),
              ),
              const PopupMenuItem(
                value: 'created_at:asc',
                child: Text('Oldest First'),
              ),
              const PopupMenuItem(
                value: 'created_at:desc',
                child: Text('Newest First'),
              ),
              const PopupMenuItem(
                value: 'updated_at:asc',
                child: Text('Least Recently Updated'),
              ),
              const PopupMenuItem(
                value: 'updated_at:desc',
                child: Text('Most Recently Updated'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search drinks...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadData();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          // Category filter chips
          if (_categories.isNotEmpty)
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _selectedCategory == null,
                    onSelected: (_) => _onCategoryChanged(null),
                  ),
                  const SizedBox(width: 8),
                  ..._categories.map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterChip(
                        label: category,
                        selected: _selectedCategory == category,
                        onSelected: (_) => _onCategoryChanged(category),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          // Drinks list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _drinks.isEmpty
                ? _EmptyState(
                    hasSearch: _searchController.text.isNotEmpty,
                    hasCategory: _selectedCategory != null,
                    onClearFilters: () {
                      _searchController.clear();
                      _onCategoryChanged(null);
                    },
                  )
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: _drinks.length,
                      itemBuilder: (context, index) {
                        final drink = _drinks[index];
                        return DrinkCard(
                          drink: drink,
                          onTap: () => _navigateToDrinkDetails(drink),
                          onFavouriteToggle: () => _toggleFavourite(drink),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddDrink,
        tooltip: 'Add drink',
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _toggleFavourite(Drink drink) async {
    try {
      await _drinkService.toggleFavourite(drink.id!, !drink.isFavourite);
      if (mounted) {
        setState(() {
          final index = _drinks.indexWhere((d) => d.id == drink.id);
          if (index != -1) {
            _drinks[index] = drink.copyWith(isFavourite: !drink.isFavourite);
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              drink.isFavourite
                  ? 'Removed from favourites'
                  : 'Added to favourites',
            ),
            duration: const Duration(seconds: 2),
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
}

/// Filter chip widget for category selection.
class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;

    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      selectedColor: colourScheme.primaryContainer,
      labelStyle: TextStyle(
        color: selected
            ? colourScheme.onPrimaryContainer
            : colourScheme.onSurface,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? colourScheme.primary : colourScheme.outlineVariant,
        ),
      ),
    );
  }
}

/// Empty state widget shown when no drinks match filters.
class _EmptyState extends StatelessWidget {
  final bool hasSearch;
  final bool hasCategory;
  final VoidCallback onClearFilters;

  const _EmptyState({
    required this.hasSearch,
    required this.hasCategory,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colourScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    String message;
    if (hasSearch && hasCategory) {
      message = 'No drinks match your search and category filter.';
    } else if (hasSearch) {
      message = 'No drinks match your search.';
    } else if (hasCategory) {
      message = 'No drinks in this category.';
    } else {
      message = 'No drinks recorded yet.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasSearch || hasCategory
                  ? Icons.search_off
                  : Icons.local_drink_outlined,
              size: 80,
              color: colourScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: textTheme.headlineSmall?.copyWith(
                color: colourScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (hasSearch || hasCategory) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onClearFilters,
                icon: const Icon(Icons.filter_alt_off),
                label: const Text('Clear filters'),
              ),
            ] else ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddDrinkScreen()),
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('Add your first drink'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
