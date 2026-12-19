import 'ai_reply.dart';
import 'comparison_table.dart';
import 'product_ref.dart';

enum ChatMessageRole { user, assistant, error }

enum ChatMessageStatus { ready, typing, failed }

class ChatMessage {
  final String id;
  final ChatMessageRole role;
  final String text;
  final List<ProductRef> recommendations;
  final List<String> followUps;
  final ComparisonTable? comparison;
  final ChatMessageStatus status;
  final DateTime createdAt;
  final String? errorCode;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    this.recommendations = const [],
    this.followUps = const [],
    this.comparison,
    this.status = ChatMessageStatus.ready,
    required this.createdAt,
    this.errorCode,
  });

  factory ChatMessage.user(String text, {required String id}) {
    return ChatMessage(
      id: id,
      role: ChatMessageRole.user,
      text: text,
      createdAt: DateTime.now(),
    );
  }

  factory ChatMessage.fromReply(AiReply reply, {required String id}) {
    return ChatMessage(
      id: id,
      role: ChatMessageRole.assistant,
      text: reply.reply,
      recommendations: reply.recommendations,
      followUps: reply.followUps,
      comparison: reply.comparison,
      createdAt: DateTime.now(),
    );
  }

  factory ChatMessage.error(
    String text, {
    required String id,
    String? errorCode,
  }) {
    return ChatMessage(
      id: id,
      role: ChatMessageRole.error,
      text: text,
      status: ChatMessageStatus.failed,
      createdAt: DateTime.now(),
      errorCode: errorCode,
    );
  }
}
