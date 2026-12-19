import 'comparison_table.dart';
import 'product_ref.dart';

class AiReply {
  final String reply;
  final List<ProductRef> recommendations;
  final List<String> followUps;
  final ComparisonTable? comparison;

  const AiReply({
    required this.reply,
    this.recommendations = const [],
    this.followUps = const [],
    this.comparison,
  });
}
