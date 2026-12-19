/// Central configuration for the AI Shopping Assistant demo.
///
/// No API keys or secrets belong here. Model routing goes through Firebase AI Logic.
class AiConfig {
  AiConfig._();

  /// Configurable Gemini model id. Verify availability in Firebase Console.
  static const String modelName = 'gemini-3.5-flash-lite';

  /// Optional sampling temperature. Set null to use the routed model default.
  static const double temperature = 0.3;

  static const Duration requestTimeout = Duration(seconds: 20);

  /// Soft cap to protect free-tier quota during demos.
  static const int maxMessagesPerSession = 30;

  /// Max products included in the catalogue prompt section.
  static const int maxCatalogueItems = 40;

  /// Soft character budget per product line in the prompt.
  static const int maxPromptCharsPerProduct = 220;

  /// Max products shown in one comparison table.
  static const int maxComparisonProducts = 4;

  /// When true, seed [demo_mock_catalogue] even if live catalogue is non-empty.
  /// Prefer leaving false so mock only fills an empty live catalogue.
  static const bool forceDemoMockCatalogue = false;

  static const List<String> starterChips = <String>[
    'Gate motors',
    'Sliding gate opener',
    'Compare two products',
  ];

  static const String disclosureBannerText =
      'You are chatting with an AI assistant.';

  static const String sessionCapMessage = 'Clear chat to continue';

  static const String tradePriceOnPageLabel = 'Trade price on product page';

  static const String demoDataLabel = 'Demo data';

  static const String informationNotAvailable = 'Information not available';
}
