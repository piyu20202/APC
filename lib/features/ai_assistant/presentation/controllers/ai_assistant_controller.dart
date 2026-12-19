import 'package:flutter/foundation.dart';

import '../../../../providers/homepage_provider.dart';
import '../../../../services/analytics_service.dart';
import '../../../../services/user_role_service.dart';
import '../../config/ai_config.dart';
import '../../data/repositories/ai_assistant_repository_impl.dart';
import '../../data/services/ai_catalogue_provider.dart';
import '../../data/services/gemini_service.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/ai_assistant_repository.dart';

/// Screen-scoped chat state. Not registered in global [MultiProvider].
class AiAssistantController extends ChangeNotifier {
  AiAssistantController({
    required HomepageProvider homepageProvider,
    AiAssistantRepository? repository,
    AiCatalogueProvider? catalogueProvider,
    GeminiService? geminiService,
  }) : _catalogue = catalogueProvider ?? AiCatalogueProvider() {
    final gemini = geminiService ?? GeminiService();
    _repository = repository ??
        AiAssistantRepositoryImpl(
          modelClient: gemini,
          catalogueProvider: _catalogue,
        );

    // Injected catalogues (tests) keep their seed; production syncs from home.
    if (catalogueProvider == null) {
      _homepage = homepageProvider;
      _syncCatalogueFromHome();
      _homepage!.addListener(_onHomepageChanged);
      _listeningHomepage = true;
    }

    _initTradeStatus();
    AnalyticsService.logAiEvent('ai_chat_opened');
  }

  final AiCatalogueProvider _catalogue;
  late final AiAssistantRepository _repository;
  HomepageProvider? _homepage;
  bool _listeningHomepage = false;

  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  bool _disposed = false;
  bool _isTrader = false;
  int _idCounter = 0;
  String? _lastFailedUserText;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isTyping => _isTyping;
  bool get isTrader => _isTrader;
  AiCatalogueProvider get catalogue => _catalogue;
  bool get isAtMessageCap =>
      _messages.where((m) => m.role == ChatMessageRole.user).length >=
      AiConfig.maxMessagesPerSession;
  bool get canSend => !_isTyping && !isAtMessageCap;
  List<String> get activeChips {
    if (_messages.isEmpty) return AiConfig.starterChips;
    for (var i = _messages.length - 1; i >= 0; i--) {
      final m = _messages[i];
      if (m.role == ChatMessageRole.assistant && m.followUps.isNotEmpty) {
        return m.followUps;
      }
    }
    return const [];
  }

  void _onHomepageChanged() {
    if (_disposed) return;
    _syncCatalogueFromHome();
    _notify();
  }

  void _syncCatalogueFromHome() {
    final hp = _homepage;
    if (hp == null) return;
    _catalogue.rebuildFromHomepage(
      latestProducts: hp.latestProducts,
      saleProducts: hp.saleProducts,
    );
  }

  /// Call when the screen opens if home data may have arrived late.
  void refreshCatalogue() {
    if (_homepage == null) return;
    _syncCatalogueFromHome();
    _notify();
  }

  Future<void> _initTradeStatus() async {
    try {
      _isTrader = await UserRoleService.isTraderUser();
      _notify();
    } catch (_) {
      _isTrader = false;
    }
  }

  Future<void> send(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || !canSend) return;

    // Prefer freshest homepage catalogue before spending a Gemini turn.
    _syncCatalogueFromHome();

    final userMsg = ChatMessage.user(text, id: _nextId());
    _messages.add(userMsg);
    _lastFailedUserText = text;
    _isTyping = true;
    _notify();

    AnalyticsService.logAiEvent(
      'ai_message_sent',
      parameters: {'length_bucket': _lengthBucket(text.length)},
    );

    try {
      final reply = await _repository.send(
        history: List<ChatMessage>.from(_messages)
          ..removeWhere((m) => m.id == userMsg.id),
        userText: text,
      );
      if (_disposed) return;
      _messages.add(ChatMessage.fromReply(reply, id: _nextId()));
      _lastFailedUserText = null;
      AnalyticsService.logAiEvent(
        'ai_reply_received',
        parameters: {
          'rec_count': reply.recommendations.length,
          'has_compare': reply.comparison != null,
        },
      );
      if (reply.comparison != null) {
        AnalyticsService.logAiEvent('ai_compare_opened');
      }
    } on AiFailure catch (e) {
      if (_disposed) return;
      _messages.add(
        ChatMessage.error(e.message, id: _nextId(), errorCode: e.kind.name),
      );
      AnalyticsService.logAiEvent(
        'ai_error',
        parameters: {'type': e.kind.name},
      );
    } catch (e) {
      if (_disposed) return;
      _messages.add(
        ChatMessage.error(
          'Something went wrong. Please try again.',
          id: _nextId(),
          errorCode: AiFailureKind.unknown.name,
        ),
      );
      AnalyticsService.logAiEvent(
        'ai_error',
        parameters: {'type': AiFailureKind.unknown.name},
      );
    } finally {
      _isTyping = false;
      _notify();
    }
  }

  Future<void> retryLast() async {
    final text = _lastFailedUserText;
    if (text == null || text.isEmpty) return;
    if (_messages.isNotEmpty &&
        _messages.last.role == ChatMessageRole.error) {
      _messages.removeLast();
    }
    if (_messages.isNotEmpty &&
        _messages.last.role == ChatMessageRole.user &&
        _messages.last.text == text) {
      _messages.removeLast();
    }
    _notify();
    await send(text);
  }

  void clearChat() {
    _messages.clear();
    _lastFailedUserText = null;
    _isTyping = false;
    _notify();
  }

  String _nextId() => 'm_${++_idCounter}';

  static String _lengthBucket(int length) {
    if (length <= 40) return 'short';
    if (length <= 120) return 'medium';
    return 'long';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_listeningHomepage) {
      _homepage?.removeListener(_onHomepageChanged);
      _listeningHomepage = false;
    }
    _disposed = true;
    super.dispose();
  }
}
