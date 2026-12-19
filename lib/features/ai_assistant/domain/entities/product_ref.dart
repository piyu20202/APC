/// A catalogue-backed product reference recommended by the assistant.
class ProductRef {
  final int productId;
  final String whyItFits;

  const ProductRef({
    required this.productId,
    required this.whyItFits,
  });
}

/// Compact, cacheable product summary used for cards and prompt grounding.
class ProductSummary {
  final int id;
  final String name;
  final String sku;
  final String? thumbnail;
  final String? shortDescription;
  final num price;
  final int showPrice;
  final int outOfStock;
  final List<String> features;
  final bool isDemo;

  /// True after a session [ProductService.getProductDetails] enrichment.
  final bool detailsHydrated;

  const ProductSummary({
    required this.id,
    required this.name,
    required this.sku,
    required this.thumbnail,
    required this.shortDescription,
    required this.price,
    required this.showPrice,
    required this.outOfStock,
    required this.features,
    this.isDemo = false,
    this.detailsHydrated = false,
  });

  bool get isOutOfStock => outOfStock == 1;

  ProductSummary copyWith({
    String? name,
    String? sku,
    String? thumbnail,
    String? shortDescription,
    num? price,
    int? showPrice,
    int? outOfStock,
    List<String>? features,
    bool? isDemo,
    bool? detailsHydrated,
  }) {
    return ProductSummary(
      id: id,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      thumbnail: thumbnail ?? this.thumbnail,
      shortDescription: shortDescription ?? this.shortDescription,
      price: price ?? this.price,
      showPrice: showPrice ?? this.showPrice,
      outOfStock: outOfStock ?? this.outOfStock,
      features: features ?? this.features,
      isDemo: isDemo ?? this.isDemo,
      detailsHydrated: detailsHydrated ?? this.detailsHydrated,
    );
  }
}
