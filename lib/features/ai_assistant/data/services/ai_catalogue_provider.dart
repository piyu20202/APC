import '../../../../data/models/homepage_model.dart';
import '../../../../data/models/product_detail_response.dart';
import '../../../../data/services/product_service.dart';
import '../../config/ai_config.dart';
import '../../domain/entities/product_ref.dart';
import 'demo_mock_catalogue.dart';

typedef ProductDetailsFetcher = Future<ProductDetailResponse> Function(int id);

/// Builds a compact catalogue summary and in-memory index for grounding.
///
/// Source (Q1): [HomepageProvider] latest + sale products only.
/// Mock (Q3): used only when live index is empty, or [AiConfig.forceDemoMockCatalogue].
class AiCatalogueProvider {
  AiCatalogueProvider({ProductDetailsFetcher? detailsFetcher})
      : _detailsFetcher = detailsFetcher ??
            ((id) => ProductService().getProductDetails(id));

  final ProductDetailsFetcher _detailsFetcher;
  final Map<int, ProductSummary> _byId = {};
  final Map<int, Future<void>> _detailInflight = {};
  bool _usingDemoOnly = false;

  bool get isUsingDemoData => _usingDemoOnly;

  int get length => _byId.length;

  Iterable<ProductSummary> get products => _byId.values;

  bool contains(int id) => _byId.containsKey(id);

  ProductSummary? byId(int id) => _byId[id];

  /// Rebuilds the index from homepage lists.
  ///
  /// Preserves already-hydrated detail fields when the same id reappears.
  void rebuildFromHomepage({
    required List<LatestProduct> latestProducts,
    required List<LatestProduct> saleProducts,
  }) {
    final previous = Map<int, ProductSummary>.from(_byId);
    _byId.clear();
    _usingDemoOnly = false;

    void ingest(LatestProduct p) {
      if (p.id <= 0) return;
      final fresh = _fromLatest(p);
      final old = previous[p.id];
      if (old != null && old.detailsHydrated) {
        _byId[p.id] = fresh.copyWith(
          shortDescription: old.shortDescription ?? fresh.shortDescription,
          features: old.features.isNotEmpty ? old.features : fresh.features,
          detailsHydrated: true,
        );
      } else {
        _byId[p.id] = fresh;
      }
    }

    for (final p in latestProducts) {
      ingest(p);
    }
    for (final p in saleProducts) {
      ingest(p);
    }

    if (_byId.isEmpty || AiConfig.forceDemoMockCatalogue) {
      for (final mock in DemoMockCatalogue.products()) {
        // Never overwrite a live product with mock.
        _byId.putIfAbsent(mock.id, () => mock);
      }
      _usingDemoOnly = latestProducts.isEmpty && saleProducts.isEmpty;
    }
  }

  /// Seed from an explicit summary list (tests / manual).
  void rebuildFromSummaries(List<ProductSummary> items) {
    _byId.clear();
    for (final item in items) {
      if (item.id <= 0) continue;
      _byId[item.id] = item;
    }
    _usingDemoOnly = items.isNotEmpty && items.every((e) => e.isDemo);
  }

  String toPromptSection({int? maxItems}) {
    final limit = maxItems ?? AiConfig.maxCatalogueItems;
    final buffer = StringBuffer();
    buffer.writeln(
      'APC CATALOGUE (use ONLY these productId values when recommending):',
    );
    if (_usingDemoOnly) {
      buffer.writeln(
        'NOTE: Catalogue is demo fallback data. Label recommendations as demo.',
      );
    }

    var count = 0;
    for (final p in _byId.values) {
      if (count >= limit) break;
      final line = _promptLine(p);
      buffer.writeln(line);
      count++;
    }

    if (count == 0) {
      buffer.writeln('No products available.');
    }
    return buffer.toString();
  }

  static ProductSummary _fromLatest(LatestProduct p) {
    return ProductSummary(
      id: p.id,
      name: p.name,
      sku: p.sku,
      thumbnail: p.thumbnail,
      shortDescription: p.shortDescription,
      price: p.price,
      showPrice: p.showPrice,
      outOfStock: p.outOfStock,
      features: stringifyFeatures(p.features),
      isDemo: false,
    );
  }

  static String _promptLine(ProductSummary p) {
    final parts = <String>[
      'id=${p.id}',
      'name=${p.name}',
      if (p.sku.isNotEmpty) 'sku=${p.sku}',
      if (p.shortDescription != null && p.shortDescription!.trim().isNotEmpty)
        'desc=${p.shortDescription!.trim()}',
      if (p.features.isNotEmpty) 'features=${p.features.take(4).join('; ')}',
      'stock=${p.isOutOfStock ? 'out' : 'in'}',
      if (p.isDemo) 'demo=true',
    ];
    final raw = parts.join(' | ');
    if (raw.length <= AiConfig.maxPromptCharsPerProduct) return '- $raw';
    return '- ${raw.substring(0, AiConfig.maxPromptCharsPerProduct - 1)}…';
  }

  /// Fetches product details for comparison (max [AiConfig.maxComparisonProducts]).
  ///
  /// Skips demo items and already-hydrated ids. Parallel fetches are deduped.
  Future<void> hydrateDetailsForComparison(List<int> productIds) async {
    final targets = productIds
        .where(contains)
        .where((id) {
          final p = byId(id);
          return p != null && !p.isDemo && !p.detailsHydrated;
        })
        .take(AiConfig.maxComparisonProducts)
        .toList();

    if (targets.isEmpty) return;

    await Future.wait(targets.map(_hydrateOne));
  }

  Future<void> _hydrateOne(int id) async {
    final existing = _detailInflight[id];
    if (existing != null) {
      await existing;
      return;
    }

    final future = _fetchAndUpsert(id);
    _detailInflight[id] = future;
    try {
      await future;
    } finally {
      _detailInflight.remove(id);
    }
  }

  Future<void> _fetchAndUpsert(int id) async {
    try {
      final response = await _detailsFetcher(id);
      final detail = response.product;
      final current = _byId[id];
      if (current == null) return;

      _byId[id] = current.copyWith(
        name: detail.name.isNotEmpty ? detail.name : current.name,
        sku: detail.sku.isNotEmpty ? detail.sku : current.sku,
        thumbnail: detail.thumbnail.isNotEmpty
            ? detail.thumbnail
            : current.thumbnail,
        shortDescription: (detail.shortDescription != null &&
                detail.shortDescription!.trim().isNotEmpty)
            ? detail.shortDescription
            : current.shortDescription,
        price: detail.price,
        showPrice: detail.showPrice ?? current.showPrice,
        outOfStock: detail.outOfStock,
        features: detail.features.isNotEmpty
            ? detail.features
            : stringifyFeatures(detail.tradeFeatures).isNotEmpty
                ? stringifyFeatures(detail.tradeFeatures)
                : current.features,
        detailsHydrated: true,
      );
    } catch (_) {
      // Keep list-level summary; comparison will show Information not available.
    }
  }

  /// Safely stringifies dynamic feature payloads from APC models.
  static List<String> stringifyFeatures(dynamic features) {
    if (features == null) return const [];
    if (features is List) {
      return features
          .map((e) => e?.toString().trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();
    }
    if (features is Map) {
      return features.entries
          .map((e) => '${e.key}: ${e.value}'.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    final s = features.toString().trim();
    if (s.isEmpty || s == 'null') return const [];
    return [s];
  }
}
