import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../providers/homepage_provider.dart';
import '../../../../ui/layout/app_layout.dart';
import '../../config/ai_config.dart';
import '../../domain/entities/chat_message.dart';
import '../controllers/ai_assistant_controller.dart';
import '../widgets/chat_bubble_widget.dart';
import '../widgets/comparison_card_widget.dart';
import '../widgets/disclosure_banner_widget.dart';
import '../widgets/product_recommendation_card.dart';
import '../widgets/suggestion_chips_widget.dart';
import '../widgets/typing_indicator_widget.dart';

/// AI Shopping Assistant — provider is scoped to this screen only.
class AiAssistantScreen extends StatelessWidget {
  const AiAssistantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final homepage = context.read<HomepageProvider>();
    return ChangeNotifierProvider(
      create: (_) => AiAssistantController(homepageProvider: homepage),
      child: const _AiAssistantView(),
    );
  }
}

class _AiAssistantView extends StatefulWidget {
  const _AiAssistantView();

  @override
  State<_AiAssistantView> createState() => _AiAssistantViewState();
}

class _AiAssistantViewState extends State<_AiAssistantView> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  int _lastMessageCount = 0;
  bool _lastTyping = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AiAssistantController>().refreshCatalogue();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _scrollIfChatChanged(AiAssistantController controller) {
    final count = controller.messages.length;
    final typing = controller.isTyping;
    if (count == _lastMessageCount && typing == _lastTyping) return;
    _lastMessageCount = count;
    _lastTyping = typing;
    _scrollToBottom();
  }

  Future<void> _submit(AiAssistantController controller, String text) async {
    _input.clear();
    await controller.send(text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AiAssistantController>(
      builder: (context, controller, _) {
        _scrollIfChatChanged(controller);
        final atCap = controller.isAtMessageCap;

        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: AppBar(
            backgroundColor: const Color(0xFF151D51),
            foregroundColor: Colors.white,
            title: const Text('AI Assistant'),
            actions: [
              IconButton(
                tooltip: 'Clear chat',
                onPressed: controller.messages.isEmpty
                    ? null
                    : () => controller.clearChat(),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          body: SafeArea(
            child: AppLayout.constrainWidth(
              child: Column(
                children: [
                  const DisclosureBannerWidget(),
                  if (controller.catalogue.isUsingDemoData)
                    Container(
                      width: double.infinity,
                      color: Colors.orange.shade50,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: Text(
                        'Showing ${AiConfig.demoDataLabel.toLowerCase()} catalogue (live catalogue empty).',
                        style: TextStyle(
                          color: Colors.orange.shade900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  Expanded(
                    child: ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.only(top: 8, bottom: 12),
                      itemCount: controller.messages.length +
                          (controller.isTyping ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (controller.isTyping &&
                            index == controller.messages.length) {
                          return const TypingIndicatorWidget();
                        }
                        final message = controller.messages[index];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ChatBubbleWidget(
                              message: message,
                              onRetry: message.role == ChatMessageRole.error
                                  ? () async {
                                      await controller.retryLast();
                                      _scrollToBottom();
                                    }
                                  : null,
                            ),
                            ...message.recommendations.map(
                              (rec) => ProductRecommendationCard(
                                recommendation: rec,
                                summary: controller.catalogue.byId(
                                  rec.productId,
                                ),
                                isTrader: controller.isTrader,
                              ),
                            ),
                            if (message.comparison != null)
                              ComparisonCardWidget(
                                table: message.comparison!,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  SuggestionChipsWidget(
                    chips: controller.activeChips,
                    enabled: controller.canSend,
                    onSelected: (chip) => _submit(controller, chip),
                  ),
                  const SizedBox(height: 4),
                  if (atCap)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        AiConfig.sessionCapMessage,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  _InputBar(
                    controller: _input,
                    enabled: controller.canSend,
                    onSend: () => _submit(controller, _input.text),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  const _InputBar({
    required this.controller,
    required this.enabled,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: enabled ? (_) => onSend() : null,
              decoration: InputDecoration(
                hintText: enabled
                    ? 'Ask about APC products… Avoid sharing personal details.'
                    : AiConfig.sessionCapMessage,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFF151D51),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey.shade300,
              minimumSize: const Size(48, 48),
            ),
            onPressed: enabled ? onSend : null,
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}
