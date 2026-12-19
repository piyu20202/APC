import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

import 'storage_service.dart';
import 'user_role_service.dart';

/// Central wrapper for Firebase Analytics (GA4) events.
///
/// Never pass personal data (name, email, phone, address) to any method here.
class AnalyticsService {
  AnalyticsService._();

  /// Set to true locally to send debug-build events to Firebase DebugView.
  static const bool _enableInDebug = true;

  static bool get collectionEnabled => !kDebugMode || _enableInDebug;

  static const String currency = 'AUD';

  static FirebaseAnalytics get _analytics => FirebaseAnalytics.instance;

  static Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Analytics error: $e');
    }
  }

  static double _toDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(RegExp(r'[^0-9.\-]'), '')) ??
        0;
  }

  /// GA4 discards parameter values longer than 100 characters.
  static String? _clip(String? v) {
    if (v == null) return null;
    final s = v.trim();
    if (s.isEmpty) return null;
    return s.length > 100 ? s.substring(0, 100) : s;
  }

  static int _toInt(dynamic v, {int fallback = 1}) {
    if (v == null) return fallback;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  /// Builds a GA4 item. [item_id] = SKU (falls back to [id]); [item_name] = name.
  static AnalyticsEventItem item({
    required dynamic id,
    String? sku,
    String? name,
    dynamic price,
    dynamic quantity,
    String? category,
    String? listName,
    bool specialProduct = false,
  }) {
    final clippedSku = _clip(sku);
    final productId = id?.toString().trim();
    final itemId = clippedSku ??
        ((productId != null && productId.isNotEmpty) ? productId : null);

    final params = <String, Object>{
      if (productId != null && productId.isNotEmpty) 'product_id': productId,
      if (specialProduct) 'special_product': 1,
    };

    return AnalyticsEventItem(
      itemId: itemId,
      itemName: _clip(name),
      price: price == null ? null : _toDouble(price),
      quantity: quantity == null ? null : _toInt(quantity),
      itemCategory: _clip(category),
      itemListName: _clip(listName),
      parameters: params.isEmpty ? null : params,
    );
  }

  /// Builds an item from a listing-card product map.
  static AnalyticsEventItem itemFromMap(
    Map<String, dynamic> product, {
    dynamic quantity,
    String? listName,
  }) {
    final special = product['special_product'];
    return item(
      id: product['id'],
      sku: product['sku']?.toString(),
      name: product['name']?.toString(),
      price: product['price'] ?? product['currentPrice'],
      quantity: quantity,
      listName: listName,
      specialProduct: special == true || special?.toString() == '1',
    );
  }

  /// Builds items from a cart map (`{key: {item: {...}, qty, price}}`),
  /// where `price` is the unit price.
  static List<AnalyticsEventItem> itemsFromCart(dynamic cart) {
    if (cart is! Map) return const [];
    final items = <AnalyticsEventItem>[];
    for (final entry in cart.entries) {
      final value = entry.value;
      if (value is! Map) continue;
      final product = value['item'] is Map ? value['item'] as Map : const {};
      final special = product['special_product'];
      items.add(
        item(
          id: product['id'] ?? value['item_id'] ?? entry.key,
          sku: product['sku']?.toString(),
          name: product['name']?.toString(),
          price: value['price'],
          quantity: value['qty'],
          specialProduct: special == true || special?.toString() == '1',
        ),
      );
    }
    return items;
  }

  static double _lineValue(AnalyticsEventItem item) =>
      ((item.price ?? 0) * (item.quantity ?? 1)).toDouble();

  static double cartValue(dynamic cart) {
    if (cart is! Map) return 0;
    var total = 0.0;
    for (final value in cart.values) {
      if (value is Map) {
        total += _toDouble(value['price']) * _toInt(value['qty']);
      }
    }
    return total;
  }

  static Future<void> logViewItem(AnalyticsEventItem item) => _safe(
    () => _analytics.logViewItem(
      currency: currency,
      value: item.price?.toDouble(),
      items: [item],
    ),
  );

  static Future<void> logAddToCart(AnalyticsEventItem item, {double? value}) =>
      _safe(
        () => _analytics.logAddToCart(
          currency: currency,
          value: value ?? _lineValue(item),
          items: [item],
        ),
      );

  static Future<void> logRemoveFromCart(
    AnalyticsEventItem item, {
    double? value,
  }) => _safe(
    () => _analytics.logRemoveFromCart(
      currency: currency,
      value: value ?? _lineValue(item),
      items: [item],
    ),
  );

  static Future<void> logSearch(String term, {required int resultsCount}) =>
      _safe(() async {
        term = _clip(term) ?? '';
        await _analytics.logSearch(
          searchTerm: term,
          parameters: {'results_count': resultsCount},
        );
        if (resultsCount == 0) {
          await _analytics.logEvent(
            name: 'search_no_results',
            parameters: {'search_term': term},
          );
        }
      });

  static Future<void> logViewItemList({
    required String listName,
    required List<AnalyticsEventItem> items,
  }) => _safe(
    () => _analytics.logViewItemList(
      itemListName: _clip(listName),
      items: items.take(50).toList(),
    ),
  );

  static Future<void> logBeginCheckout({
    required double value,
    required List<AnalyticsEventItem> items,
  }) => _safe(
    () => _analytics.logBeginCheckout(
      currency: currency,
      value: value,
      items: items,
    ),
  );

  static Future<void> logAddShippingInfo({
    required String shippingTier,
    double? value,
    List<AnalyticsEventItem>? items,
  }) => _safe(
    () => _analytics.logAddShippingInfo(
      currency: currency,
      value: value,
      shippingTier: shippingTier,
      items: items,
    ),
  );

  static Future<void> logPurchase({
    required String transactionId,
    required double value,
    double? tax,
    double? shipping,
    String? coupon,
    String? paymentMethod,
    String? customerType,
    List<AnalyticsEventItem>? items,
  }) => _safe(
    () => _analytics.logPurchase(
      transactionId: transactionId,
      currency: currency,
      value: value,
      tax: tax,
      shipping: shipping,
      coupon: (coupon == null || coupon.isEmpty) ? null : coupon,
      items: items,
      parameters: {
        if (paymentMethod != null) 'payment_method': paymentMethod,
        if (customerType != null) 'customer_type': customerType,
      },
    ),
  );

  static Future<void> logLogin(String method) => _safe(() async {
    await _analytics.logLogin(loginMethod: method);
    await refreshUserType();
  });

  static Future<void> logSignUp(String method) => _safe(() async {
    await _analytics.logSignUp(signUpMethod: method);
    await refreshUserType();
  });

  static Future<void> logContinueAsGuest() => _safe(() async {
    await _analytics.logEvent(name: 'continue_as_guest');
    await refreshUserType();
  });

  /// Sets the `user_type` user property to `guest`, `retail` or `trade`.
  static Future<void> refreshUserType() => _safe(() async {
    final loggedIn = await StorageService.isLoggedIn();
    final type = !loggedIn
        ? 'guest'
        : await UserRoleService.isTraderUser()
        ? 'trade'
        : 'retail';
    await _analytics.setUserProperty(name: 'user_type', value: type);
  });

  /// AI demo analytics. Never pass PII or free-form prompt text.
  static Future<void> logAiEvent(
    String name, {
    Map<String, Object>? parameters,
  }) =>
      _safe(() async {
        final safe = <String, Object>{};
        if (parameters != null) {
          for (final entry in parameters.entries) {
            final value = entry.value;
            if (value is String) {
              final clipped = _clip(value);
              if (clipped != null) safe[entry.key] = clipped;
            } else if (value is num || value is bool) {
              safe[entry.key] = value;
            }
          }
        }
        await _analytics.logEvent(
          name: name.length > 40 ? name.substring(0, 40) : name,
          parameters: safe.isEmpty ? null : safe,
        );
      });
}
