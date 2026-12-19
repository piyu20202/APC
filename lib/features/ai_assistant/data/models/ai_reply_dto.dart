import 'dart:convert';

import '../../domain/entities/ai_reply.dart';
import '../../domain/entities/comparison_table.dart';
import '../../domain/entities/product_ref.dart';

/// Wire DTO for structured assistant replies (Firebase-free for unit tests).
///
/// The Gemini [Schema] lives in [GeminiService.responseSchema].
class AiReplyDto {
  final String reply;
  final List<RecommendationDto> recommendations;
  final List<String> followUps;
  final ComparisonDto? comparison;

  const AiReplyDto({
    required this.reply,
    this.recommendations = const [],
    this.followUps = const [],
    this.comparison,
  });

  factory AiReplyDto.fromJson(Map<String, dynamic> json) {
    final recommendationsRaw = json['recommendations'];
    final followUpsRaw = json['followUps'] ?? json['follow_ups'];
    final comparisonRaw = json['comparison'];

    return AiReplyDto(
      reply: _asString(json['reply']) ?? '',
      recommendations: _asList(recommendationsRaw)
          .map(RecommendationDto.tryParse)
          .whereType<RecommendationDto>()
          .toList(),
      followUps: _asList(followUpsRaw)
          .map(_asString)
          .whereType<String>()
          .where((s) => s.trim().isNotEmpty)
          .toList(),
      comparison: comparisonRaw is Map
          ? ComparisonDto.fromJson(Map<String, dynamic>.from(comparisonRaw))
          : null,
    );
  }

  /// Parses model text that should be JSON. Empty/malformed → safe fallback.
  static AiReplyDto parseModelText(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) {
      return const AiReplyDto(
        reply:
            'I could not generate a response. Please try again or contact APC technical support.',
      );
    }

    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        return AiReplyDto.fromJson(decoded);
      }
      if (decoded is Map) {
        return AiReplyDto.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Fall through to wrap plain text.
    }

    return AiReplyDto(reply: text);
  }

  /// Converts to domain after dropping unknown product ids via [isKnownId].
  AiReply toDomain({
    required bool Function(int productId) isKnownId,
    required ComparisonTable? Function(
      List<int> productIds,
      List<String> useCases,
      List<ComparisonProsCons> pros,
      List<ComparisonProsCons> cons,
    ) buildComparison,
  }) {
    final validRecs = <ProductRef>[];
    for (final r in recommendations) {
      if (!isKnownId(r.productId)) continue;
      validRecs.add(
        ProductRef(productId: r.productId, whyItFits: r.whyItFits),
      );
    }

    ComparisonTable? comparisonTable;
    final c = comparison;
    if (c != null) {
      final ids = c.productIds.where(isKnownId).toList();
      if (ids.length >= 2) {
        final pros = c.pros
            .where((p) => isKnownId(p.productId))
            .map(
              (p) => ComparisonProsCons(
                productId: p.productId,
                items: p.items,
              ),
            )
            .toList();
        final cons = c.cons
            .where((p) => isKnownId(p.productId))
            .map(
              (p) => ComparisonProsCons(
                productId: p.productId,
                items: p.items,
              ),
            )
            .toList();
        comparisonTable = buildComparison(ids, c.useCases, pros, cons);
      }
    }

    return AiReply(
      reply: reply.trim().isEmpty
          ? 'Here is what I found in the APC catalogue.'
          : reply.trim(),
      recommendations: validRecs,
      followUps: followUps.take(6).toList(),
      comparison: comparisonTable,
    );
  }

  static String? _asString(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static List<dynamic> _asList(dynamic v) {
    if (v is List) return v;
    return const [];
  }

  static int? parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString().trim());
  }
}

class RecommendationDto {
  final int productId;
  final String whyItFits;

  const RecommendationDto({
    required this.productId,
    required this.whyItFits,
  });

  static RecommendationDto? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final id = AiReplyDto.parseInt(map['productId'] ?? map['product_id']);
    if (id == null || id <= 0) return null;
    final why =
        (map['whyItFits'] ?? map['why_it_fits'] ?? '').toString().trim();
    return RecommendationDto(
      productId: id,
      whyItFits: why.isEmpty ? 'Matches your request.' : why,
    );
  }
}

class ComparisonDto {
  final List<int> productIds;
  final List<String> useCases;
  final List<ProsConsDto> pros;
  final List<ProsConsDto> cons;

  const ComparisonDto({
    required this.productIds,
    required this.useCases,
    required this.pros,
    required this.cons,
  });

  factory ComparisonDto.fromJson(Map<String, dynamic> json) {
    return ComparisonDto(
      productIds: AiReplyDto._asList(json['productIds'] ?? json['product_ids'])
          .map(AiReplyDto.parseInt)
          .whereType<int>()
          .where((id) => id > 0)
          .toList(),
      useCases: AiReplyDto._asList(json['useCases'] ?? json['use_cases'])
          .map(AiReplyDto._asString)
          .whereType<String>()
          .toList(),
      pros: AiReplyDto._asList(json['pros'])
          .map(ProsConsDto.tryParse)
          .whereType<ProsConsDto>()
          .toList(),
      cons: AiReplyDto._asList(json['cons'])
          .map(ProsConsDto.tryParse)
          .whereType<ProsConsDto>()
          .toList(),
    );
  }
}

class ProsConsDto {
  final int productId;
  final List<String> items;

  const ProsConsDto({required this.productId, required this.items});

  static ProsConsDto? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);
    final id = AiReplyDto.parseInt(map['productId'] ?? map['product_id']);
    if (id == null || id <= 0) return null;
    final items = AiReplyDto._asList(map['items'])
        .map(AiReplyDto._asString)
        .whereType<String>()
        .toList();
    return ProsConsDto(productId: id, items: items);
  }
}
