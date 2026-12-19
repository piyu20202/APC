import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../services/analytics_service.dart';
import '../../../../ui/screens/detail_view/detail_view.dart';
import '../../config/ai_config.dart';
import '../../domain/entities/product_ref.dart';

class ProductRecommendationCard extends StatelessWidget {
  final ProductRef recommendation;
  final ProductSummary? summary;
  final bool isTrader;

  const ProductRecommendationCard({
    super.key,
    required this.recommendation,
    required this.summary,
    required this.isTrader,
  });

  @override
  Widget build(BuildContext context) {
    final product = summary;
    if (product == null) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: product.thumbnail == null ||
                            product.thumbnail!.isEmpty
                        ? Container(
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.image_not_supported),
                          )
                        : CachedNetworkImage(
                            imageUrl: product.thumbnail!,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.broken_image),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (product.showPrice == 1)
                        Text(
                          '\$${product.price}',
                          style: const TextStyle(
                            color: Color(0xFF151D51),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (isTrader) ...[
                        const SizedBox(height: 2),
                        Text(
                          AiConfig.tradePriceOnPageLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                      if (product.isDemo) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            AiConfig.demoDataLabel,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.orange.shade900,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      if (product.isOutOfStock) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Out of stock',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (product.shortDescription != null &&
                product.shortDescription!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                product.shortDescription!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey.shade800, fontSize: 13),
              ),
            ],
            if (recommendation.whyItFits.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Why it fits: ${recommendation.whyItFits}',
                style: const TextStyle(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: product.isDemo
                    ? null
                    : () {
                        AnalyticsService.logAiEvent(
                          'ai_product_card_tap',
                          parameters: {'product_id': product.id},
                        );
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                DetailView(productId: product.id),
                          ),
                        );
                      },
                child: Text(
                  product.isDemo ? 'Demo item' : 'View Product',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
