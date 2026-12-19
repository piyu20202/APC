import 'package:apcproject/features/ai_assistant/data/models/ai_reply_dto.dart';
import 'package:apcproject/features/ai_assistant/data/repositories/ai_assistant_repository_impl.dart';
import 'package:apcproject/features/ai_assistant/data/services/ai_catalogue_provider.dart';
import 'package:apcproject/features/ai_assistant/data/services/ai_model_client.dart';
import 'package:apcproject/features/ai_assistant/domain/entities/chat_message.dart';
import 'package:apcproject/features/ai_assistant/domain/entities/product_ref.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeModel extends AiModelClient {
  _FakeModel(this.dto);

  final AiReplyDto dto;
  int callCount = 0;

  @override
  Future<AiReplyDto> generate({
    required List<ChatMessage> history,
    required String userText,
  }) async {
    callCount++;
    return dto;
  }
}

void main() {
  test('repository drops unknown ids and builds local comparison', () async {
    final catalogue = AiCatalogueProvider(
      detailsFetcher: (_) async {
        throw Exception('details disabled in unit test');
      },
    )..rebuildFromSummaries(const [
        ProductSummary(
          id: 10,
          name: 'Motor A',
          sku: 'A',
          thumbnail: null,
          shortDescription: 'A desc',
          price: 100,
          showPrice: 1,
          outOfStock: 0,
          features: ['steel'],
        ),
        ProductSummary(
          id: 20,
          name: 'Motor B',
          sku: 'B',
          thumbnail: null,
          shortDescription: null,
          price: 120,
          showPrice: 1,
          outOfStock: 0,
          features: [],
        ),
      ]);

    final fake = _FakeModel(
      AiReplyDto.fromJson({
        'reply': 'Compare these',
        'recommendations': [
          {'productId': 10, 'whyItFits': 'Reliable'},
          {'productId': 999, 'whyItFits': 'Fake'},
        ],
        'followUps': ['More options'],
        'comparison': {
          'productIds': [10, 20, 999],
          'useCases': ['Sliding gates'],
          'pros': [
            {
              'productId': 10,
              'items': ['Quiet'],
            },
          ],
          'cons': [],
        },
      }),
    );

    final repo = AiAssistantRepositoryImpl(
      modelClient: fake,
      catalogueProvider: catalogue,
    );

    final reply = await repo.send(history: const [], userText: 'compare');
    expect(fake.callCount, 1);
    expect(reply.recommendations.map((e) => e.productId), [10]);
    expect(reply.comparison, isNotNull);
    expect(reply.comparison!.products.map((e) => e.id), [10, 20]);
    expect(
      reply.comparison!.specRows
          .firstWhere((r) => r.label == 'Short description')
          .values[1],
      'Information not available',
    );
  });
}
