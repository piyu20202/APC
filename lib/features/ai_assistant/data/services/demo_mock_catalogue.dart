import '../../domain/entities/product_ref.dart';

/// Isolated demo-only catalogue. Never mixes into live ecommerce flows.
class DemoMockCatalogue {
  DemoMockCatalogue._();

  static List<ProductSummary> products() => const [
        ProductSummary(
          id: 900001,
          name: 'Demo Sliding Gate Opener Kit',
          sku: 'DEMO-SGO-001',
          thumbnail: null,
          shortDescription:
              'Demo kit for residential sliding gates up to 400 kg.',
          price: 899,
          showPrice: 1,
          outOfStock: 0,
          features: ['400 kg capacity', 'Soft start/stop', 'Demo item'],
          isDemo: true,
        ),
        ProductSummary(
          id: 900002,
          name: 'Demo Swing Gate Motor Pair',
          sku: 'DEMO-SWG-002',
          thumbnail: null,
          shortDescription: 'Demo dual swing gate motors for light leaves.',
          price: 749,
          showPrice: 1,
          outOfStock: 0,
          features: ['Dual leaf', 'Obstacle detection', 'Demo item'],
          isDemo: true,
        ),
        ProductSummary(
          id: 900003,
          name: 'Demo Garage Door Opener',
          sku: 'DEMO-GDO-003',
          thumbnail: null,
          shortDescription: 'Demo sectional garage door opener.',
          price: 629,
          showPrice: 1,
          outOfStock: 0,
          features: ['Quiet belt drive', 'LED lighting', 'Demo item'],
          isDemo: true,
        ),
        ProductSummary(
          id: 900004,
          name: 'Demo Safety Photocell Pair',
          sku: 'DEMO-PHC-004',
          thumbnail: null,
          shortDescription: 'Demo infrared safety photocells.',
          price: 89,
          showPrice: 1,
          outOfStock: 0,
          features: ['IR beam', 'Weather resistant', 'Demo item'],
          isDemo: true,
        ),
      ];
}
