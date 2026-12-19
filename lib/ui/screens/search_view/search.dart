import 'package:flutter/material.dart';
import 'dart:async';
import '../widget/listing_product_card.dart';
import '../../../data/repositories/homepage_repository.dart';
import '../../../core/utils/logger.dart';
import '../../../services/analytics_service.dart';
import '../../../services/navigation_service.dart';
import '../drawer_view/drawer.dart';
import '../../layout/app_layout.dart';
import '../../../features/ai_assistant/presentation/screens/ai_assistant_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final HomepageRepository _repository = HomepageRepository();
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearching = false;
  bool _isLoading = false;
  String? _error;
  Timer? _debounceTimer;

  // Pagination state
  int _currentPage = 1;
  int _lastPage = 1;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  /// Safely parse features which can be a String, List or other Iterable.
  List<String> _parseFeatures(dynamic jsonValue) {
    if (jsonValue == null) return [];
    if (jsonValue is String) {
      final s = jsonValue.trim();
      return s.isEmpty ? [] : [s];
    }
    if (jsonValue is List) {
      return jsonValue
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (jsonValue is Iterable) {
      return jsonValue
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [];
  }

  void _onSearchChanged() {
    // Cancel previous timer
    _debounceTimer?.cancel();

    final query = _searchController.text.trim();

    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
        _isLoading = false;
        _error = null;
      });
      return;
    }

    // Don't search until at least 3 characters are typed
    if (query.length < 3) {
      setState(() {
        _searchResults = [];
        _isSearching = true;
        _isLoading = false;
        _error = null;
      });
      return;
    }

    // Set loading state immediately for better UX
    setState(() {
      _isSearching = true;
      _isLoading = true;
      _error = null;
    });

    // Debounce: Wait 600ms after user stops typing before making API call
    _debounceTimer = Timer(const Duration(milliseconds: 600), () {
      _currentPage = 1; // Reset to page 1 for new search
      _performSearch(query, page: 1);
    });
  }

  void _performSearch(String query, {int page = 1}) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
        _isLoading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _isLoading = true;
      _error = null;
    });

    try {
      Logger.info('Searching products with keyword: $query, page: $page');
      final result = await _repository.searchProducts(
        searchKeyword: query,
        page: page.toString(),
        perPage: '40',
      );

      final List<dynamic> products = result['products'];
      final int currentPage = result['currentPage'];
      final int lastPage = result['lastPage'];

      // Map API products to ListingProductCard expected format (same as product list view)
      final mappedResults = products.map((product) {
        // Map features/trade_features into a single display_features list.
        // Product may be a LatestProduct instance which doesn't have
        // `trade_features` property, so access safely.
        dynamic rawFeatures;
        dynamic rawTradeFeatures;
        try {
          rawTradeFeatures = (product as dynamic).trade_features;
        } catch (_) {
          rawTradeFeatures = null;
        }
        try {
          rawFeatures = (product as dynamic).features;
        } catch (_) {
          rawFeatures = null;
        }
        // If still null, try to pull from toJson() map
        if ((rawFeatures == null || rawTradeFeatures == null)) {
          try {
            final m = (product as dynamic).toJson();
            rawFeatures ??= m['features'];
            rawTradeFeatures ??= m['trade_features'];
          } catch (_) {}
        }

        final displayFeaturesList = _parseFeatures(rawTradeFeatures).isNotEmpty
            ? _parseFeatures(rawTradeFeatures)
            : _parseFeatures(rawFeatures);

        // Tag features with color hints for ListingProductCard (search-page only)
        // First, flatten any comma-separated items inside each feature entry
        final List<String> flattened = [];
        for (final item in displayFeaturesList) {
          final parts = item.toString().split(',');
          for (final p in parts) {
            final t = p.trim();
            if (t.isNotEmpty) flattened.add(t);
          }
        }

        // Apply index-based coloring: index 0 -> ORANGE, index 1 -> GREEN
        final transformedFeatures = flattened.asMap().entries.map((e) {
          final idx = e.key;
          final s = e.value;
          if (idx == 0) return 'ORANGE::${s}';
          if (idx == 1) return 'GREEN::${s}';
          return s;
        }).toList();

        return {
          'id': product.id,
          'image': product.thumbnail,
          'thumbnail': product.thumbnail,
          'name': product.name,
          'sku': product.sku,
          'description':
              product.shortDescription ?? 'Product description not available',
          'currentPrice': product.price.toString(),
          'originalPrice': product.previousPrice.toString(),
          'price': product.price,
          'previous_price': product.previousPrice,
          'onSale':
              !product.isSpecialProduct &&
              product.previousPrice > 0 &&
              product.previousPrice > product.price,
          'out_of_stock': product.outOfStock,
          'show_freight_cost_icon': product.showFreightCostIcon,
          'show_free_shipping_icon': product.showFreeShippingIcon,
          'show_price': product.showPrice,
          'show_add_to_cart': product.showAddToCart,
          'onsale_line': product.onSaleLine,
          'special_product': product.specialProduct,
          'display_features': transformedFeatures,
        };
      }).toList();

      if (page == 1 && query.trim().length >= 3) {
        AnalyticsService.logSearch(
          query.trim(),
          resultsCount: mappedResults.length,
        );
      }

      setState(() {
        _searchResults = mappedResults;
        _isLoading = false;
        _isSearching = false;
        _currentPage = currentPage;
        _lastPage = lastPage;
        _error = null;
      });

      // Scroll to top when page changes
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      Logger.error('Failed to search products', e);
      setState(() {
        _searchResults = [];
        _isLoading = false;
        _isSearching = false;
        _error = 'Failed to search products. Please try again.';
      });
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text(
          'Search',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: const Color(0xFFF2F0EF),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            tooltip: 'AI Assistant',
            icon: const Icon(Icons.auto_awesome),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AiAssistantScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: AppLayout.constrainWidth(
        child: Column(
          children: [
            // Search Bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search products by name, and SKU',
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.grey),
                          onPressed: () {
                            _debounceTimer?.cancel();
                            _searchController.clear();
                            setState(() {
                              _searchResults = [];
                              _isSearching = false;
                              _isLoading = false;
                              _error = null;
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF151D51)),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                onSubmitted: (value) {
                  _debounceTimer?.cancel();
                  _performSearch(value.trim());
                },
              ),
            ),

            // Search Results or Empty State
            Expanded(child: _buildSearchContent()),
          ],
        ),
      ),
      bottomNavigationBar: _searchResults.isNotEmpty
          ? AppLayout.constrainWidth(child: _buildPagination())
          : null,
    );
  }

  Widget _buildPagination() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey[200]!)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Previous Button
            TextButton.icon(
              onPressed: _currentPage > 1
                  ? () => _performSearch(
                      _searchController.text,
                      page: _currentPage - 1,
                    )
                  : null,
              icon: const Icon(Icons.chevron_left),
              label: const Text('Prev'),
              style: TextButton.styleFrom(
                foregroundColor: _currentPage > 1
                    ? const Color(0xFF151D51)
                    : Colors.grey,
              ),
            ),

            // Page Info
            Text(
              'Page $_currentPage of $_lastPage',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),

            // Next Button
            TextButton(
              onPressed: _currentPage < _lastPage
                  ? () => _performSearch(
                      _searchController.text,
                      page: _currentPage + 1,
                    )
                  : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [const Text('Next'), const Icon(Icons.chevron_right)],
              ),
              style: TextButton.styleFrom(
                foregroundColor: _currentPage < _lastPage
                    ? const Color(0xFF151D51)
                    : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchContent() {
    if (!_isSearching && _searchController.text.isEmpty) {
      return _buildEmptyState();
    }

    // Show hint when typing but less than 3 characters
    if (_isSearching &&
        _searchController.text.trim().length < 3 &&
        !_isLoading) {
      return Center(
        child: Text(
          'Type at least 3 characters to search...',
          style: TextStyle(fontSize: 14, color: Colors.grey[500]),
        ),
      );
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 80, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              'Error',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _error!,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _performSearch(_searchController.text),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_isSearching && _searchResults.isEmpty) {
      return _buildNoResultsState();
    }

    return _buildSearchResults();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Search Products',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Search products by name, and SKU',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              // "Browse all products" should return the user to the Home tab
              // (catalog/categories live there in this app).
              NavigationService.instance.switchToTab(0);

              // If SearchScreen is on a pushed navigation stack (not inside the
              // main tab scaffold), unwind back to the root.
              final navigator = Navigator.of(context);
              if (navigator.canPop()) {
                navigator.popUntil((route) => route.isFirst);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF151D51),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Browse All Products'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No Results Found',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try different keywords or browse all products',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Found ${_searchResults.length} result${_searchResults.length != 1 ? 's' : ''}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF151D51),
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = AppLayout.productColumnsOf(
                context,
                width: constraints.maxWidth,
              );
              return GridView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  childAspectRatio: 0.60,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: _searchResults.length,
                itemBuilder: (context, index) {
                  final product = _searchResults[index];
                  return ListingProductCard(product: product);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
