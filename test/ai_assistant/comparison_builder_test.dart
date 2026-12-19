import 'package:apcproject/features/ai_assistant/config/ai_config.dart';
import 'package:apcproject/features/ai_assistant/data/services/comparison_builder.dart';
import 'package:apcproject/features/ai_assistant/domain/entities/product_ref.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('missing specs become Information not available and caps at 4', () {
    final products = List.generate(
      5,
      (i) => ProductSummary(
        id: i + 1,
        name: i == 0 ? 'Alpha' : 'P${i + 1}',
        sku: i == 1 ? '' : 'SKU-${i + 1}',
        thumbnail: null,
        shortDescription: i == 2 ? null : 'Desc ${i + 1}',
        price: 10 * (i + 1),
        showPrice: i == 3 ? 0 : 1,
        outOfStock: 0,
        features: i == 4 ? const [] : ['f$i'],
      ),
    );

    final table = ComparisonBuilder.build(products: products);
    expect(table.products.length, AiConfig.maxComparisonProducts);
    expect(table.specRows, isNotEmpty);

    final skuRow = table.specRows.firstWhere((r) => r.label == 'SKU');
    expect(skuRow.values[1], AiConfig.informationNotAvailable);

    final descRow =
        table.specRows.firstWhere((r) => r.label == 'Short description');
    expect(descRow.values[2], AiConfig.informationNotAvailable);

    final priceRow =
        table.specRows.firstWhere((r) => r.label == 'Price (list)');
    expect(priceRow.values[3], AiConfig.informationNotAvailable);
  });
}
