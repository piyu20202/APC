import 'package:apcproject/features/ai_assistant/config/ai_config.dart';
import 'package:apcproject/features/ai_assistant/data/models/ai_reply_dto.dart';
import 'package:apcproject/features/ai_assistant/data/services/ai_catalogue_provider.dart';
import 'package:apcproject/features/ai_assistant/domain/entities/ai_reply.dart';
import 'package:apcproject/features/ai_assistant/domain/entities/chat_message.dart';
import 'package:apcproject/features/ai_assistant/domain/entities/product_ref.dart';
import 'package:apcproject/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';
import 'package:apcproject/features/ai_assistant/presentation/controllers/ai_assistant_controller.dart';
import 'package:apcproject/providers/homepage_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _OkRepo implements AiAssistantRepository {
  @override
  Future<AiReply> send({
    required List<ChatMessage> history,
    required String userText,
  }) async {
    return AiReplyDto.fromJson({
      'reply': 'Found a fit',
      'recommendations': [
        {'productId': 10, 'whyItFits': 'Good match'},
      ],
      'followUps': ['Tell me more'],
    }).toDomain(
      isKnownId: (id) => id == 10,
      buildComparison: (_, __, ___, ____) => null,
    );
  }
}

class _FailRepo implements AiAssistantRepository {
  @override
  Future<AiReply> send({
    required List<ChatMessage> history,
    required String userText,
  }) async {
    throw const AiFailure(
      kind: AiFailureKind.network,
      message: 'Network error. Check your connection and try again.',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget harness(AiAssistantController controller) {
    return MaterialApp(
      home: ChangeNotifierProvider<AiAssistantController>.value(
        value: controller,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            return Scaffold(
              appBar: AppBar(
                title: const Text('AI Assistant'),
                actions: [
                  IconButton(
                    onPressed: controller.clearChat,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
              body: Column(
                children: [
                  const Text(AiConfig.disclosureBannerText),
                  Expanded(
                    child: ListView(
                      children:
                          controller.messages.map((m) => Text(m.text)).toList(),
                    ),
                  ),
                  if (controller.isTyping) const Text('typing'),
                  Wrap(
                    children: controller.activeChips
                        .map(
                          (c) => ActionChip(
                            label: Text(c),
                            onPressed: controller.canSend
                                ? () => controller.send(c)
                                : null,
                          ),
                        )
                        .toList(),
                  ),
                  if (controller.isAtMessageCap)
                    const Text(AiConfig.sessionCapMessage),
                  TextField(
                    enabled: controller.canSend,
                    decoration: const InputDecoration(hintText: 'Ask'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  AiAssistantController buildController({AiAssistantRepository? repo}) {
    final catalogue = AiCatalogueProvider()
      ..rebuildFromSummaries(const [
        ProductSummary(
          id: 10,
          name: 'Gate Motor',
          sku: 'GM',
          thumbnail: null,
          shortDescription: 'Strong',
          price: 500,
          showPrice: 1,
          outOfStock: 0,
          features: ['steel'],
        ),
      ]);
    return AiAssistantController(
      homepageProvider: HomepageProvider(),
      catalogueProvider: catalogue,
      repository: repo ?? _OkRepo(),
    );
  }

  testWidgets('shows disclosure banner and starter chips', (tester) async {
    final controller = buildController();
    await tester.pumpWidget(harness(controller));
    expect(find.text(AiConfig.disclosureBannerText), findsOneWidget);
    expect(find.text('Gate motors'), findsOneWidget);
    expect(find.text('Sliding gate opener'), findsOneWidget);
    expect(find.text('Compare two products'), findsOneWidget);
    controller.dispose();
  });

  testWidgets('error shows retry path via message', (tester) async {
    final controller = buildController(repo: _FailRepo());
    await tester.pumpWidget(harness(controller));
    await controller.send('hello');
    await tester.pump();
    expect(
      find.text('Network error. Check your connection and try again.'),
      findsOneWidget,
    );
    controller.dispose();
  });

  testWidgets('clear chat removes messages', (tester) async {
    final controller = buildController();
    await tester.pumpWidget(harness(controller));
    await controller.send('Gate motors');
    await tester.pump();
    expect(find.text('Found a fit'), findsOneWidget);
    controller.clearChat();
    await tester.pump();
    expect(find.text('Found a fit'), findsNothing);
    expect(find.text('Gate motors'), findsWidgets);
    controller.dispose();
  });

  testWidgets('session cap disables sending after 30 user messages',
      (tester) async {
    final controller = buildController();
    await tester.pumpWidget(harness(controller));
    for (var i = 0; i < AiConfig.maxMessagesPerSession; i++) {
      await controller.send('msg $i');
    }
    await tester.pump();
    expect(controller.isAtMessageCap, isTrue);
    expect(controller.canSend, isFalse);
    expect(find.text(AiConfig.sessionCapMessage), findsOneWidget);
    controller.dispose();
  });
}
