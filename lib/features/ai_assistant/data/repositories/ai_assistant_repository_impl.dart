import '../../config/ai_config.dart';
import '../../domain/entities/ai_reply.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/product_ref.dart';
import '../../domain/repositories/ai_assistant_repository.dart';
import '../services/ai_catalogue_provider.dart';
import '../services/ai_model_client.dart';
import '../services/comparison_builder.dart';

class AiAssistantRepositoryImpl implements AiAssistantRepository {
  AiAssistantRepositoryImpl({
    required this.modelClient,
    required this.catalogueProvider,
  });

  final AiModelClient modelClient;
  final AiCatalogueProvider catalogueProvider;

  @override
  Future<AiReply> send({
    required List<ChatMessage> history,
    required String userText,
  }) async {
    modelClient.cataloguePromptSection = catalogueProvider.toPromptSection();

    final dto = await modelClient.generate(
      history: _trimHistory(history),
      userText: userText,
    );

    // Compare-time hydration only (cache-first cards stay list-level).
    final compareIds = dto.comparison?.productIds
            .where(catalogueProvider.contains)
            .take(AiConfig.maxComparisonProducts)
            .toList() ??
        const <int>[];
    if (compareIds.length >= 2) {
      await catalogueProvider.hydrateDetailsForComparison(compareIds);
    }

    return dto.toDomain(
      isKnownId: catalogueProvider.contains,
      buildComparison: (ids, useCases, pros, cons) {
        final products = <ProductSummary>[];
        for (final id in ids.take(AiConfig.maxComparisonProducts)) {
          final summary = catalogueProvider.byId(id);
          if (summary != null) products.add(summary);
        }
        if (products.length < 2) return null;
        return ComparisonBuilder.build(
          products: products,
          useCases: useCases,
          pros: pros,
          cons: cons,
        );
      },
    );
  }

  /// Keeps recent user/assistant messages, aligned on a user turn boundary.
  List<ChatMessage> _trimHistory(List<ChatMessage> history) {
    final relevant = history
        .where(
          (m) =>
              m.role == ChatMessageRole.user ||
              m.role == ChatMessageRole.assistant,
        )
        .toList();

    const maxMessages = 12;
    if (relevant.length <= maxMessages) return relevant;

    var start = relevant.length - maxMessages;
    if (relevant[start].role == ChatMessageRole.assistant) {
      start += 1;
    }
    if (start >= relevant.length) {
      return relevant.sublist(relevant.length - 1);
    }
    return relevant.sublist(start);
  }
}
