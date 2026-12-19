import 'product_ref.dart';

class ComparisonProsCons {
  final int productId;
  final List<String> items;

  const ComparisonProsCons({
    required this.productId,
    required this.items,
  });
}

class ComparisonSpecRow {
  final String label;
  final List<String> values;

  const ComparisonSpecRow({
    required this.label,
    required this.values,
  });
}

/// Narrative from Gemini + deterministic local spec rows.
class ComparisonTable {
  final List<ProductSummary> products;
  final List<String> useCases;
  final List<ComparisonProsCons> pros;
  final List<ComparisonProsCons> cons;
  final List<ComparisonSpecRow> specRows;

  const ComparisonTable({
    required this.products,
    required this.useCases,
    required this.pros,
    required this.cons,
    required this.specRows,
  });
}
