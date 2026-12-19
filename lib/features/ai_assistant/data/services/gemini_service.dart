import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../../config/ai_config.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/ai_assistant_repository.dart';
import '../models/ai_reply_dto.dart';
import 'ai_model_client.dart';
import 'ai_safety_prompt.dart';

/// Thin wrapper around Firebase AI Logic (Gemini Developer API).
///
/// App Check is activated in [AiBootstrap] before any call. Firebase AI 5.x
/// attaches App Check automatically from the default Firebase app.
class GeminiService extends AiModelClient {
  GeminiService({GenerativeModel? model, super.cataloguePromptSection = ''})
    : _modelOverride = model;

  final GenerativeModel? _modelOverride;
  GenerativeModel? _cachedModel;
  String? _cachedCatalogueSection;

  /// Structured output schema for Gemini (kept here so DTO stays Firebase-free).
  static Schema get responseSchema => Schema.object(
    properties: {
      'reply': Schema.string(
        description: 'Helpful assistant reply grounded in the APC catalogue.',
      ),
      'recommendations': Schema.array(
        description: 'Catalogue products that fit the user request.',
        items: Schema.object(
          properties: {
            'productId': Schema.integer(
              description: 'Exact catalogue product id.',
            ),
            'whyItFits': Schema.string(
              description: 'Short reason this product fits.',
            ),
          },
        ),
      ),
      'followUps': Schema.array(
        description: 'Short follow-up suggestion chips.',
        items: Schema.string(),
      ),
      'comparison': Schema.object(
        description:
            'Optional narrative comparison. Spec values are filled locally.',
        nullable: true,
        properties: {
          'productIds': Schema.array(
            items: Schema.integer(),
            description: 'Product ids to compare (2–4).',
          ),
          'useCases': Schema.array(
            items: Schema.string(),
            description: 'Shared use cases.',
          ),
          'pros': Schema.array(
            items: Schema.object(
              properties: {
                'productId': Schema.integer(),
                'items': Schema.array(items: Schema.string()),
              },
            ),
          ),
          'cons': Schema.array(
            items: Schema.object(
              properties: {
                'productId': Schema.integer(),
                'items': Schema.array(items: Schema.string()),
              },
            ),
          ),
        },
        optionalProperties: ['useCases', 'pros', 'cons'],
      ),
    },
    optionalProperties: ['recommendations', 'followUps', 'comparison'],
  );

  GenerativeModel get _model {
    final override = _modelOverride;
    if (override != null) return override;

    if (_cachedModel != null &&
        _cachedCatalogueSection == cataloguePromptSection) {
      return _cachedModel!;
    }

    final system = Content.system(
      AiSafetyPrompt.build(catalogueSection: cataloguePromptSection),
    );

    final ai = FirebaseAI.googleAI();
    _cachedCatalogueSection = cataloguePromptSection;
    _cachedModel = ai.generativeModel(
      model: AiConfig.modelName,
      systemInstruction: system,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: responseSchema,
        temperature: AiConfig.temperature,
      ),
    );
    return _cachedModel!;
  }

  @override
  Future<AiReplyDto> generate({
    required List<ChatMessage> history,
    required String userText,
  }) async {
    try {
      final contents = <Content>[];
      for (final message in history) {
        if (message.role == ChatMessageRole.user) {
          contents.add(Content.text(message.text));
        } else if (message.role == ChatMessageRole.assistant) {
          contents.add(Content.model([TextPart(message.text)]));
        }
      }
      contents.add(Content.text(userText));

      final response = await _model
          .generateContent(contents)
          .timeout(AiConfig.requestTimeout);

      final text = response.text;
      return AiReplyDto.parseModelText(text);
    } on TimeoutException catch (e) {
      throw AiFailure(
        kind: AiFailureKind.timeout,
        message: 'The assistant took too long to respond. Please try again.',
        cause: e,
      );
    } on FirebaseAIException catch (e, st) {
      if (kDebugMode) {
        debugPrint(
          'GeminiService FirebaseAIException '
          '(type=${e.runtimeType}, message=${e.message})\n$st',
        );
      }
      throw _mapFirebaseAi(e);
    } on AiFailure {
      rethrow;
    } catch (e, st) {
      debugPrint('GeminiService error: $e\n$st');
      throw AiFailure(
        kind: AiFailureKind.unknown,
        message: 'Something went wrong talking to the assistant.',
        cause: e,
      );
    }
  }

  AiFailure _mapFirebaseAi(FirebaseAIException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('429') ||
        msg.contains('quota') ||
        msg.contains('resource exhausted') ||
        msg.contains('rate')) {
      return AiFailure(
        kind: AiFailureKind.quota,
        message:
            'The assistant is temporarily rate-limited. Please wait and try again.',
        cause: e,
      );
    }
    if (msg.contains('app check') || msg.contains('appcheck')) {
      return AiFailure(
        kind: AiFailureKind.appCheck,
        message:
            'App Check could not verify this build. Check Firebase Console setup.',
        cause: e,
      );
    }
    if (msg.contains('network') ||
        msg.contains('socket') ||
        msg.contains('unavailable')) {
      return AiFailure(
        kind: AiFailureKind.network,
        message: 'Network error. Check your connection and try again.',
        cause: e,
      );
    }
    return AiFailure(
      kind: AiFailureKind.unavailable,
      message:
          'The AI service is unavailable. Verify Firebase AI Logic is enabled.',
      cause: e,
    );
  }
}
