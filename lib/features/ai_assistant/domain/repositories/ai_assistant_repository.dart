import '../entities/ai_reply.dart';
import '../entities/chat_message.dart';

/// Contract for sending chat turns to the AI backend (Firebase AI Logic).
abstract class AiAssistantRepository {
  Future<AiReply> send({
    required List<ChatMessage> history,
    required String userText,
  });
}

/// Typed failure used by Gemini service / repository.
enum AiFailureKind {
  timeout,
  quota,
  network,
  appCheck,
  parse,
  unavailable,
  unknown,
}

class AiFailure implements Exception {
  final AiFailureKind kind;
  final String message;
  final Object? cause;

  const AiFailure({
    required this.kind,
    required this.message,
    this.cause,
  });

  @override
  String toString() => 'AiFailure($kind): $message';
}
