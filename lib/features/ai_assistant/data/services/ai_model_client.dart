import '../../domain/entities/chat_message.dart';
import '../models/ai_reply_dto.dart';

/// Abstraction over Gemini so repository tests stay Firebase-free.
abstract class AiModelClient {
  String cataloguePromptSection;

  AiModelClient({this.cataloguePromptSection = ''});

  Future<AiReplyDto> generate({
    required List<ChatMessage> history,
    required String userText,
  });
}
