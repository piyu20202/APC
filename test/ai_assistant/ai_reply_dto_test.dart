import 'package:apcproject/features/ai_assistant/data/models/ai_reply_dto.dart';
import 'package:apcproject/features/ai_assistant/data/services/comparison_builder.dart';
import 'package:apcproject/features/ai_assistant/domain/entities/product_ref.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AiReplyDto.parseModelText', () {
    test('parses valid JSON with recommendations', () {
      const raw = '''
{
  "reply": "Here are options",
  "recommendations": [
    {"productId": 11, "whyItFits": "Strong motor"},
    {"productId": "12", "whyItFits": "Budget pick"}
  ],
  "followUps": ["Compare them", "Show kits"]
}
''';
      final dto = AiReplyDto.parseModelText(raw);
      expect(dto.reply, 'Here are options');
      expect(dto.recommendations.length, 2);
      expect(dto.recommendations[0].productId, 11);
      expect(dto.recommendations[1].productId, 12);
      expect(dto.followUps, ['Compare them', 'Show kits']);
    });

    test('empty text returns safe fallback', () {
      final dto = AiReplyDto.parseModelText('   ');
      expect(dto.reply.toLowerCase(), contains('could not generate'));
      expect(dto.recommendations, isEmpty);
    });

    test('malformed JSON wraps as plain reply', () {
      final dto = AiReplyDto.parseModelText('not-json {');
      expect(dto.reply, 'not-json {');
      expect(dto.recommendations, isEmpty);
    });
  });

  group('AiReplyDto.toDomain', () {
    test('drops unknown product ids', () {
      final dto = AiReplyDto.fromJson({
        'reply': 'ok',
        'recommendations': [
          {'productId': 1, 'whyItFits': 'known'},
          {'productId': 999, 'whyItFits': 'hallucinated'},
        ],
        'comparison': {
          'productIds': [1, 999, 2],
          'useCases': ['gates'],
          'pros': [],
          'cons': [],
        },
      });

      final known = {1, 2};
      final summaries = {
        1: const ProductSummary(
          id: 1,
          name: 'A',
          sku: 'A1',
          thumbnail: null,
          shortDescription: null,
          price: 10,
          showPrice: 1,
          outOfStock: 0,
          features: [],
        ),
        2: const ProductSummary(
          id: 2,
          name: 'B',
          sku: 'B1',
          thumbnail: null,
          shortDescription: null,
          price: 20,
          showPrice: 1,
          outOfStock: 0,
          features: [],
        ),
      };

      final domain = dto.toDomain(
        isKnownId: known.contains,
        buildComparison: (ids, useCases, pros, cons) {
          final products = ids.map((id) => summaries[id]!).toList();
          return ComparisonBuilder.build(
            products: products,
            useCases: useCases,
            pros: pros,
            cons: cons,
          );
        },
      );

      expect(domain.recommendations.map((e) => e.productId), [1]);
      expect(domain.comparison, isNotNull);
      expect(domain.comparison!.products.map((e) => e.id), [1, 2]);
    });
  });
}
