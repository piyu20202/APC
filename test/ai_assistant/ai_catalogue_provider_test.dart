import 'package:apcproject/data/models/homepage_model.dart';
import 'package:apcproject/data/models/product_detail_response.dart';
import 'package:apcproject/features/ai_assistant/data/services/ai_catalogue_provider.dart';
import 'package:apcproject/features/ai_assistant/domain/entities/product_ref.dart';
import 'package:flutter_test/flutter_test.dart';

LatestProduct _product({
  required int id,
  String name = 'Product',
  String sku = 'SKU',
  num price = 100,
  dynamic features,
}) {
  return LatestProduct(
    id: id,
    sku: sku,
    name: name,
    slug: 'slug-$id',
    thumbnail: null,
    price: price,
    previousPrice: 0,
    status: 1,
    outOfStock: 0,
    tags: '',
    features: features,
    isKit: null,
    createdAt: null,
    slugUrl: '/p/$id',
    shortDescription: 'Short $id',
    showPrice: 1,
  );
}

void main() {
  test('indexes latest + sale and trims prompt', () {
    final provider = AiCatalogueProvider();
    provider.rebuildFromHomepage(
      latestProducts: [
        _product(id: 1, name: 'Gate Motor', features: ['heavy duty']),
        _product(id: 2, name: 'Swing Kit', features: 'quiet'),
      ],
      saleProducts: [
        _product(id: 2, name: 'Swing Kit Sale'),
        _product(id: 3, name: 'Photocell'),
      ],
    );

    expect(provider.length, 3);
    expect(provider.contains(2), isTrue);
    expect(provider.byId(2)?.name, 'Swing Kit Sale');
    expect(provider.isUsingDemoData, isFalse);

    final prompt = provider.toPromptSection(maxItems: 2);
    expect(prompt, contains('id=1'));
    // Only first two entries in iteration order of map insertion.
    expect(prompt.split('\n').where((l) => l.startsWith('- ')).length, 2);
  });

  test('uses demo mock when live catalogue empty', () {
    final provider = AiCatalogueProvider();
    provider.rebuildFromHomepage(
      latestProducts: const [],
      saleProducts: const [],
    );
    expect(provider.isUsingDemoData, isTrue);
    expect(provider.length, greaterThan(0));
    expect(provider.products.every((p) => p.isDemo), isTrue);
  });

  test('stringifyFeatures handles list, map, string, null', () {
    expect(AiCatalogueProvider.stringifyFeatures(null), isEmpty);
    expect(
      AiCatalogueProvider.stringifyFeatures(['a', 'b']),
      ['a', 'b'],
    );
    expect(
      AiCatalogueProvider.stringifyFeatures({'power': '24V'}),
      ['power: 24V'],
    );
    expect(AiCatalogueProvider.stringifyFeatures('quiet'), ['quiet']);
  });

  test('hydrateDetailsForComparison fills missing specs once (deduped)',
      () async {
    var fetchCount = 0;
    ProductDetailResponse detailResponse(int id) {
      return ProductDetailResponse.fromJson({
        'products': {
          'id': id,
          'sku': 'SKU-$id',
          'product_type': 'physical',
          'user_id': 0,
          'category_id': '0',
          'subcategory_id': '0',
          'childcategory_id': '0',
          'name': 'Hydrated $id',
          'slug': 'slug-$id',
          'photo': '',
          'include_in_google_xml': '',
          'thumbnail': 'https://example.com/$id.jpg',
          'size': '',
          'size_qty': '',
          'size_price': '',
          'size_weight': '',
          'color': '',
          'price': 199,
          'previous_price': 0,
          'status': 1,
          'views': 0,
          'tags': '',
          'features': ['f1', 'f2'],
          'colors': <String>[],
          'product_condition': 0,
          'is_meta': 0,
          'meta_title': '',
          'meta_tag': <String>[],
          'type': '',
          'license': '',
          'license_qty': '',
          'featured': 0,
          'best': 0,
          'top': 0,
          'hot': 0,
          'latest': 0,
          'big': 0,
          'trending': 0,
          'sale': 0,
          'created_at': '',
          'updated_at': '',
          'is_discount': 0,
          'whole_sell_qty': '',
          'whole_sell_discount': '',
          'is_catalog': 0,
          'catalog_id': 0,
          'p_day': 0,
          'p_month': 0,
          'p_weight': '',
          'short_description': 'From details',
          'show_hot_price_image': '',
          'additional_express_shipping_status': '',
          'common_wgo_product': 0,
          'back_order_allowed': 0,
          'enable_product_stock': 0,
          'stock_show_remaining_qty': 0,
          'stock_threshold_qty': 0,
          'reorder_level_qty': 0,
          'premade_kit': 0,
          'trade_price': 150,
          'out_of_stock': 0,
          'customer_type': '',
          'slug_url': '',
          'show_freight_cost_icon': 0,
          'show_free_shipping_icon': 0,
          'show_price': 1,
          'show_add_to_cart': 1,
          'special_product': 0,
        },
        'kit_includes_one': [],
        'kit_includes_two': [],
        'qty_upgrade_products': [],
        'upgrade_products': [],
        'addon_products': [],
        'gallery': [],
      });
    }

    final provider = AiCatalogueProvider(
      detailsFetcher: (id) async {
        fetchCount++;
        return detailResponse(id);
      },
    )..rebuildFromSummaries(const [
        ProductSummary(
          id: 1,
          name: 'A',
          sku: 'A',
          thumbnail: null,
          shortDescription: null,
          price: 10,
          showPrice: 1,
          outOfStock: 0,
          features: [],
        ),
        ProductSummary(
          id: 2,
          name: 'B',
          sku: 'B',
          thumbnail: null,
          shortDescription: null,
          price: 20,
          showPrice: 1,
          outOfStock: 0,
          features: [],
        ),
      ]);

    await Future.wait([
      provider.hydrateDetailsForComparison(const [1, 2]),
      provider.hydrateDetailsForComparison(const [1, 2]),
    ]);

    expect(fetchCount, 2);
    expect(provider.byId(1)?.detailsHydrated, isTrue);
    expect(provider.byId(1)?.shortDescription, 'From details');
    expect(provider.byId(2)?.features, ['f1', 'f2']);

    await provider.hydrateDetailsForComparison(const [1, 2]);
    expect(fetchCount, 2);
  });
}
