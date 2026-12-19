import '../../config/ai_config.dart';
import '../../domain/entities/comparison_table.dart';
import '../../domain/entities/product_ref.dart';

/// Builds comparison tables with deterministic local spec rows.
///
/// Gemini may supply narrative useCases/pros/cons only. Spec values always
/// come from hydrated [ProductSummary] data (or "Information not available").
class ComparisonBuilder {
  ComparisonBuilder._();

  static ComparisonTable build({
    required List<ProductSummary> products,
    List<String> useCases = const [],
    List<ComparisonProsCons> pros = const [],
    List<ComparisonProsCons> cons = const [],
  }) {
    final capped = products.take(AiConfig.maxComparisonProducts).toList();
    return ComparisonTable(
      products: capped,
      useCases: useCases,
      pros: pros
          .where((p) => capped.any((prod) => prod.id == p.productId))
          .toList(),
      cons: cons
          .where((p) => capped.any((prod) => prod.id == p.productId))
          .toList(),
      specRows: buildSpecRows(capped),
    );
  }

  static List<ComparisonSpecRow> buildSpecRows(List<ProductSummary> products) {
    if (products.isEmpty) return const [];

    String cell(String? value) {
      final v = value?.trim();
      if (v == null || v.isEmpty) return AiConfig.informationNotAvailable;
      return v;
    }

    return [
      ComparisonSpecRow(
        label: 'Name',
        values: products.map((p) => cell(p.name)).toList(),
      ),
      ComparisonSpecRow(
        label: 'SKU',
        values: products.map((p) => cell(p.sku)).toList(),
      ),
      ComparisonSpecRow(
        label: 'Price (list)',
        values: products.map((p) {
          if (p.showPrice != 1) return AiConfig.informationNotAvailable;
          return '\$${p.price}';
        }).toList(),
      ),
      ComparisonSpecRow(
        label: 'Stock',
        values: products
            .map((p) => p.isOutOfStock ? 'Out of stock' : 'In stock')
            .toList(),
      ),
      ComparisonSpecRow(
        label: 'Short description',
        values: products.map((p) => cell(p.shortDescription)).toList(),
      ),
      ComparisonSpecRow(
        label: 'Key features',
        values: products.map((p) {
          if (p.features.isEmpty) return AiConfig.informationNotAvailable;
          return p.features.take(3).join('; ');
        }).toList(),
      ),
    ];
  }
}
