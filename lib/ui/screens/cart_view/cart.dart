import 'dart:convert';

import 'package:apcproject/data/services/cart_service.dart';
import 'package:apcproject/services/analytics_service.dart';
import 'package:apcproject/services/storage_service.dart';
import 'package:apcproject/services/navigation_service.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_messages.dart';
import '../../../core/network/network_checker.dart';
import '../../../providers/auth_provider.dart';

import '../drawer_view/drawer.dart';
import '../widget/app_state_view.dart';
import '../widget/cart_item_card.dart';
import '../../layout/app_layout.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final CartService _cartService = CartService();
  List<Map<String, dynamic>> cartItems = [];
  double deliveryCost = 0.0;
  bool _isLoading = true;
  String? _errorMessage;
  double? _serverReportedTotal;
  int? _serverReportedQty;
  Map<String, dynamic>? _lastCartResponse;
  final Set<String> _deletingItems = {};
  bool _isCheckoutSubmitting = false;
  final List<int> _removedProductIds = [];
  final List<String> _removedCartItemIds = [];
  final Map<String, int> _quantityChanges = {};
  final Map<String, double> _unitPrices = {};

  @override
  void initState() {
    super.initState();
    NavigationService.instance.registerCartItemsRefresher(() {
      if (mounted) {
        _loadCartItems();
      }
    });
    _loadCartItems();
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = Provider.of<AuthProvider>(context).isLoggedIn;
    // Guest + empty cart → Account Required.
    // Guest + items → normal cart (checkout allowed).
    final showGuestAccountRequired =
        !isLoggedIn && !_isLoading && _errorMessage == null && cartItems.isEmpty;

    return Scaffold(
      drawer: const AppDrawer(),
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F8),
        elevation: 0,
        title: const Text(
          'Cart',
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        actions: null,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: showGuestAccountRequired
          ? _buildGuestAccountRequiredBody()
          : AppLayout.constrainWidth(
              child: RefreshIndicator.adaptive(
                onRefresh: _onRefreshCart,
                child: _isLoading
                    ? const CustomScrollView(
                        physics: AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: AppStateView(state: AppViewState.loading),
                          ),
                        ],
                      )
                    : (_errorMessage != null)
                    ? CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: AppStateView(
                              state: AppViewState.error,
                              title: 'Unable to load cart',
                              message: _errorMessage,
                              primaryActionLabel: 'Retry',
                              onPrimaryAction: _loadCartItems,
                            ),
                          ),
                        ],
                      )
                    : (cartItems.isEmpty)
                    ? CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: AppStateView(
                              state: AppViewState.empty,
                              title: 'Your cart is empty',
                              message:
                                  'Looks like you have not added anything to the cart. Go ahead & explore categories',
                              primaryActionLabel: 'Continue Shopping',
                              onPrimaryAction: () {
                                NavigationService.instance.switchToTab(0);

                                final navigator = Navigator.of(context);
                                if (navigator.canPop()) {
                                  navigator.popUntil((route) => route.isFirst);
                                }
                              },
                            ),
                          ),
                        ],
                      )
                    : _buildCartWithItems(),
              ),
            ),
    );
  }

  /// Guest + empty cart only: prompt login/signup.
  Widget _buildGuestAccountRequiredBody() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              const Text(
                'Account Required to View Cart',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please log in or create an account to view your items and complete your order.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey[700]),
              ),
              const SizedBox(height: 28),
              // Same style as Sign In page "Log In" button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, '/signin');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF151D51),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Log In',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Same style as Signup page "Signup" button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, '/signup');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF151D51),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: const Text(
                    'Sign Up',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Same outlined style as Sign In "Continue as Guest"
              SizedBox(
                width: double.infinity,
                height: 50,
                child: TextButton(
                  onPressed: () {
                    NavigationService.instance.switchToTab(0);
                    final navigator = Navigator.of(context);
                    if (navigator.canPop()) {
                      navigator.popUntil((route) => route.isFirst);
                    }
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF151D51),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: Color(0xFF151D51)),
                    ),
                  ),
                  child: const Text(
                    'Continue Browsing',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onRefreshCart() async {
    // Cart is local-first in this app, but still check connectivity to give
    // a clear message when user expects a server refresh.
    final hasInternet = await NetworkChecker.hasConnection();
    if (!hasInternet) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No internet connection. Refreshing local cart…'),
          ),
        );
      }
    }
    await _loadCartItems();
  }

  Future<void> _loadCartItems() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final settings = await StorageService.getSettings();
      final defaultImageUrl = settings?.generalSettings.defaultImage;
      final cartResponse = await StorageService.getCartData();
      if (cartResponse == null) {
        setState(() {
          _lastCartResponse = null;
          cartItems = [];
          _serverReportedTotal = 0;
          _serverReportedQty = 0;
          _unitPrices.clear();
          _quantityChanges.clear();
          _removedProductIds.clear();
          _removedCartItemIds.clear();
        });
        return;
      }
      final baseImageUrl = cartResponse['base_url_image'] as String?;
      final parsedItems = _parseCartResponse(
        cartResponse,
        baseImageUrl: baseImageUrl,
        defaultImageUrl: defaultImageUrl,
      );

      setState(() {
        _lastCartResponse = cartResponse;
        cartItems = parsedItems;
        _serverReportedTotal = (cartResponse['totalPrice'] as num?)?.toDouble();
        _serverReportedQty = cartResponse['totalQty'] as int?;
        _unitPrices
          ..clear()
          ..addAll(_deriveUnitPriceMap(parsedItems));
        _quantityChanges.clear();
        _removedProductIds.clear();
        _removedCartItemIds.clear();
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Unable to load cart items. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleDeleteItem({
    required String? cartKey,
    required int index,
    bool hasAddons = false,
  }) async {
    if (cartKey == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to delete this item.')),
        );
      }
      return;
    }
    if (_deletingItems.contains(cartKey)) {
      return;
    }

    final confirmed = await _showDeleteConfirmation(hasAddons: hasAddons);
    if (!confirmed) {
      return;
    }

    setState(() {
      _deletingItems.add(cartKey);
    });

    try {
      // If deleting main product with add-ons, also delete all add-ons
      final List<String> keysToRemove = [cartKey];
      final List<int> indicesToRemove = [index];

      if (hasAddons) {
        // Find all add-on items that have this cart key as parent
        for (int i = 0; i < cartItems.length; i++) {
          final item = cartItems[i];
          final parentKey = item['parentCartKey'] as String?;
          if (parentKey == cartKey) {
            keysToRemove.add(item['id'] as String);
            indicesToRemove.add(i);
          }
        }
      }

      final removedForAnalytics = <Map<String, dynamic>>[];
      setState(() {
        // Remove items in reverse order to maintain correct indices
        indicesToRemove.sort((a, b) => b.compareTo(a));
        for (final idx in indicesToRemove) {
          if (idx < cartItems.length) {
            final removedItem = cartItems[idx];
            removedForAnalytics.add(removedItem);
            final removedId = removedItem['itemId'] as String?;
            final removedProductId = (removedItem['productId'] as num?)
                ?.toInt();

            cartItems.removeAt(idx);

            if (removedProductId != null &&
                !_removedProductIds.contains(removedProductId)) {
              _removedProductIds.add(removedProductId);
            }
            if (removedId != null) {
              if (!_removedCartItemIds.contains(removedId)) {
                _removedCartItemIds.add(removedId);
              }
              _quantityChanges.remove(removedId);
              _unitPrices.remove(removedId);
            }
          }
        }
        _serverReportedTotal = _calculateSubtotal();
        _serverReportedQty = _calculateTotalQuantity();
      });

      // Persist removal of all keys
      for (final key in keysToRemove) {
        await _persistCartSnapshot(cartKeyToRemove: key);
      }

      for (final removed in removedForAnalytics) {
        AnalyticsService.logRemoveFromCart(
          AnalyticsService.item(
            id: removed['productId'] ?? removed['itemId'],
            sku: removed['sku']?.toString(),
            name: removed['name']?.toString(),
            price: removed['price'],
            quantity: removed['quantity'],
          ),
        );
      }

      if (mounted) {
        Fluttertoast.showToast(
          msg: AppMessages.itemRemovedFromCart,
          toastLength: Toast.LENGTH_SHORT,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unable to remove item: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _deletingItems.remove(cartKey);
        });
      } else {
        _deletingItems.remove(cartKey);
      }
    }
  }

  Future<bool> _showDeleteConfirmation({bool hasAddons = false}) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Remove item?'),
            content: Text(
              hasAddons
                  ? 'This will also remove all associated add-on products. Are you sure?'
                  : 'Are you sure you want to remove this item from your cart?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  hasAddons ? 'Remove All' : 'Remove',
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _persistCartSnapshot({required String cartKeyToRemove}) async {
    final updatedResponse = _lastCartResponse != null
        ? Map<String, dynamic>.from(_lastCartResponse!)
        : <String, dynamic>{};

    final cartMap = Map<String, dynamic>.from(
      (updatedResponse['cart'] as Map<String, dynamic>?) ?? {},
    );
    cartMap.remove(cartKeyToRemove);

    updatedResponse['cart'] = cartMap;
    updatedResponse['totalQty'] =
        _serverReportedQty ?? _calculateTotalQuantity();
    updatedResponse['totalPrice'] =
        _serverReportedTotal ?? _calculateSubtotal();

    _lastCartResponse = updatedResponse;
    await StorageService.saveCartData(updatedResponse);
    NavigationService.instance.refreshCartCount();
    NavigationService.instance.refreshCartItems();
  }

  Future<void> _persistQuantitySnapshot() async {
    if (_lastCartResponse == null) return;

    final updatedResponse = Map<String, dynamic>.from(_lastCartResponse!);
    final cartMap = Map<String, dynamic>.from(
      (updatedResponse['cart'] as Map<String, dynamic>?) ?? {},
    );

    for (final item in cartItems) {
      final key = item['id'];
      if (key == null) continue;
      final quantity = item['quantity'];

      if (cartMap[key] is Map<String, dynamic>) {
        final entry = Map<String, dynamic>.from(
          cartMap[key] as Map<String, dynamic>,
        );
        entry['qty'] = quantity;
        cartMap[key] = entry;
      }
    }

    updatedResponse['cart'] = cartMap;
    updatedResponse['totalQty'] = _calculateTotalQuantity();
    updatedResponse['totalPrice'] = _calculateSubtotal();

    _lastCartResponse = updatedResponse;
    await StorageService.saveCartData(updatedResponse);
    NavigationService.instance.refreshCartCount();
  }

  List<Map<String, dynamic>> _parseCartResponse(
    Map<String, dynamic> cartResponse, {
    String? baseImageUrl,
    String? defaultImageUrl,
  }) {
    final cartMap = cartResponse['cart'];
    if (cartMap is! Map<String, dynamic>) {
      return [];
    }

    final List<Map<String, dynamic>> parsedItems = [];

    for (final entry in cartMap.entries) {
      final value = entry.value;
      if (value is! Map<String, dynamic>) continue;

      final productDetails = value['item'] as Map<String, dynamic>? ?? {};
      final itemId = (value['item_id'] ?? entry.key).toString();
      final kitItems = _mapKitItems(value['kitCustomiseDetails']);
      final unitPrice = (value['price'] as num?)?.toDouble() ?? 0.0;
      final qty = (value['qty'] as num?)?.toInt() ?? 1;
      final thumbnail = productDetails['thumbnail'] as String?;
      final photo = productDetails['photo'] as String?;
      final resolvedImage = _resolveProductImage(
        baseImageUrl: baseImageUrl,
        thumbnail: thumbnail,
        photo: photo,
        defaultImageUrl: defaultImageUrl,
      );

      // Check if this is an add-on product (has addon_ prefix in cart key)
      final isAddon =
          value['is_addon'] == 1 || entry.key.toString().contains('addon_');
      final parentCartKey = value['parent_cart_key'] as String?;

      parsedItems.add({
        'id': entry.key,
        'itemId': itemId,
        'productId': productDetails['id'],
        'type': kitItems.isNotEmpty ? 'kit' : 'single',
        'name': productDetails['name'] ?? '',
        'sku': productDetails['sku'] ?? '',
        'image': resolvedImage,
        'defaultImage': defaultImageUrl,
        'price': unitPrice,
        'quantity': qty,
        'kitItems': kitItems,
        'isAddon': isAddon,
        'parentCartKey': parentCartKey,
      });
    }

    return parsedItems;
  }

  List<Map<String, dynamic>> _mapKitItems(dynamic kitDetailsRaw) {
    if (kitDetailsRaw is! Map<String, dynamic>) {
      return [];
    }

    final entries =
        kitDetailsRaw.entries
            .where((entry) => entry.value is Map<String, dynamic>)
            .map(
              (entry) =>
                  MapEntry(entry.key, entry.value as Map<String, dynamic>),
            )
            .toList()
          ..sort((a, b) {
            final aOrder = (a.value['kit_primaryID'] as num?)?.toInt() ?? 0;
            final bOrder = (b.value['kit_primaryID'] as num?)?.toInt() ?? 0;
            return aOrder.compareTo(bOrder);
          });

    int index = 0;
    return entries.map((entry) {
      index++;
      final itemData = entry.value;
      final qty =
          (itemData['productBaseQuantity'] as num?)?.toInt() ??
          (itemData['minimumBaseQuantity'] as num?)?.toInt() ??
          1;
      return {
        'num': index.toString().padLeft(2, '0'),
        'name': itemData['productName'] ?? '',
        'sku': itemData['productSku'] ?? '',
        'qty': qty,
      };
    }).toList();
  }

  int _calculateTotalQuantity() {
    return cartItems.fold(0, (sum, item) {
      final quantity = item['quantity'];
      if (quantity is num) {
        return sum + quantity.round();
      }
      if (quantity is String) {
        return sum + (int.tryParse(quantity) ?? 0);
      }
      return sum;
    });
  }

  Map<String, double> _deriveUnitPriceMap(List<Map<String, dynamic>> items) {
    final map = <String, double>{};
    for (final item in items) {
      final itemId = item['itemId'] as String?;
      if (itemId != null) {
        map[itemId] = (item['price'] as num?)?.toDouble() ?? 0.0;
      }
    }
    return map;
  }

  void _recordQuantityChange(String itemId, int delta) {
    if (delta == 0) {
      return;
    }
    final updatedValue = (_quantityChanges[itemId] ?? 0) + delta;
    if (updatedValue == 0) {
      _quantityChanges.remove(itemId);
    } else {
      _quantityChanges[itemId] = updatedValue;
    }
  }

  void _showQuantityUpdatedToast() {
    Fluttertoast.showToast(
      msg: AppMessages.itemQuantityUpdated,
      toastLength: Toast.LENGTH_SHORT,
    );
  }

  Future<Map<String, dynamic>> _buildUpdatePayload() async {
    dynamic oldCartPayload = '';

    Map<String, dynamic>? storedCartResponse =
        await StorageService.getCartData();
    storedCartResponse ??= _lastCartResponse;

    if (storedCartResponse != null) {
      final cartEntries = storedCartResponse['cart'];
      if (cartEntries is Map<String, dynamic>) {
        // Enrich each cart entry with show_free_shipping_icon and
        // show_freight_cost_icon from its 'item' sub-object (if not already
        // present at entry level). This ensures the server receives these
        // flags and can return correct freight/free-shipping values.
        final enriched = <String, dynamic>{};
        cartEntries.forEach((key, value) {
          if (value is Map) {
            final entry = Map<String, dynamic>.from(value as Map);
            final itemObj = entry['item'];
            if (itemObj is Map) {
              entry['show_free_shipping_icon'] ??=
                  itemObj['show_free_shipping_icon'];
              entry['show_freight_cost_icon'] ??=
                  itemObj['show_freight_cost_icon'];
              entry['show_request_freight_cost'] ??=
                  itemObj['show_request_freight_cost'];
            }
            enriched[key] = entry;
          } else {
            enriched[key] = value;
          }
        });
        oldCartPayload = enriched;
      }
    }

    final removeProductActions = _removedCartItemIds
        .map((id) => {'id': id})
        .toList();

    final List<Map<String, dynamic>> increaseProductActions = [];
    final List<Map<String, dynamic>> decreaseProductActions = [];

    _quantityChanges.forEach((itemId, qtyChange) {
      final unitPrice = _unitPrices[itemId] ?? 0.0;
      if (qtyChange > 0) {
        increaseProductActions.add({
          'id': itemId,
          'qty': qtyChange,
          'price': unitPrice,
        });
      } else if (qtyChange < 0) {
        decreaseProductActions.add({
          'id': itemId,
          'qty': qtyChange.abs(),
          'price': unitPrice,
        });
      }
    });

    return {
      'old_cart': oldCartPayload,
      'actions': {
        'remove_product': removeProductActions,
        'increase_product': increaseProductActions,
        'decrease_product': decreaseProductActions,
      },
    };
  }

  Future<void> _handleCheckout() async {
    if (_isCheckoutSubmitting) {
      return;
    }

    setState(() {
      _isCheckoutSubmitting = true;
    });

    try {
      // CRITICAL: Clear ALL stale data from previous sessions BEFORE starting checkout
      // This ensures we start with a clean slate and don't accidentally use old order/payment data
      debugPrint('CHECKOUT_INIT: Clearing stale shared preferences data...');
      await StorageService.clearOrderData();
      await StorageService.clearPaymentCartSnapshot();
      debugPrint('CHECKOUT_INIT: Stale data cleared');

      final payload = await _buildUpdatePayload();

      // Log POST body
      final prettyPayload = const JsonEncoder.withIndent('  ').convert(payload);

      //debugPrint('************checkout post body start************');
      //debugPrint(prettyPayload);
      //debugPrint('*************checkout post body end***********');

      // TEMPORARY: update-cart API disabled for testing — re-enable when ready.
      // final response = await _cartService.updateCart(payload);
      final response =
          await StorageService.getCartData() ??
          _lastCartResponse ??
          <String, dynamic>{};

      // Log API response
      final prettyResponse = const JsonEncoder.withIndent(
        '  ',
      ).convert(response);

      /* debugPrint('=== CHECKOUT - API RESPONSE ===');
      debugPrint(prettyResponse);
      debugPrint('==============================');

      debugPrint('CHECKOUT_SUCCESS: /user/cart/update response received');

      // ── FREIGHT DEBUG LOG ─────────────────────────────────────────────────
      debugPrint('╔══════════════ CHECKOUT FREIGHT FLAGS ══════════════════════╗');
      debugPrint('║ show_request_freight_cost : ${response['show_request_freight_cost']}');
      debugPrint('║ show_free_shipping_icon   : ${response['show_free_shipping_icon']}');
      debugPrint('║ order_type                : ${response['order_type']}');
      debugPrint('║ shipping                  : ${response['shipping']}');
      debugPrint('║ tax                       : ${response['tax']}');
      debugPrint('║ total_with_gst            : ${response['total_with_gst']}');
      */

      // Per-cart-item freight fields (cart-entry level + item sub-object level)
      final debugCart = response['cart'];
      if (debugCart is Map) {
        debugCart.forEach((key, val) {
          if (val is Map) {
            final st = val['product_sizeType'];
            final srfc = val['show_request_freight_cost'];
            final sfsi = val['show_free_shipping_icon'];
            final itemObj = val['item'];
            final itemSt = itemObj is Map ? itemObj['product_sizeType'] : '-';
            final itemSrfc = itemObj is Map
                ? itemObj['show_request_freight_cost']
                : '-';
            final itemSfsi = itemObj is Map
                ? itemObj['show_free_shipping_icon']
                : '-';
            debugPrint(
              '║   entry[$key]  product_sizeType=$st | show_request_freight_cost=$srfc | show_free_shipping_icon=$sfsi',
            );
            debugPrint(
              '║     .item      product_sizeType=$itemSt | show_request_freight_cost=$itemSrfc | show_free_shipping_icon=$itemSfsi',
            );
          }
        });
      }
      debugPrint(
        '╚════════════════════════════════════════════════════════════╝',
      );
      // ─────────────────────────────────────────────────────────────────────

      await StorageService.savePaymentCartSnapshot(response);
      debugPrint('PAYMENT_SNAPSHOT_SAVED: true');
      // DEFERRED: We no longer clear the main cart here to prevent UI flicker
      // and to allow users to return to the cart if they cancel checkout.
      NavigationService.instance.refreshCartCount();
      NavigationService.instance.refreshCartItems();

      final settings = await StorageService.getSettings();
      final defaultImageUrl = settings?.generalSettings.defaultImage;
      final baseImageUrl = response['base_url_image'] as String?;
      final refreshedItems = _parseCartResponse(
        response,
        baseImageUrl: baseImageUrl,
        defaultImageUrl: defaultImageUrl,
      );

      if (!mounted) return;
      // We don't need to manually clear the state here because
      // NavigationService.instance.refreshCartItems() already triggers a reload
      // which will see the empty cart data in storage.
      // Clearing it here manually causes a UI flicker before navigation.

      AnalyticsService.logBeginCheckout(
        value: AnalyticsService.cartValue(response['cart']),
        items: AnalyticsService.itemsFromCart(response['cart']),
      );

      if (!mounted) return;
      Navigator.pushNamed(context, '/checkout');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unable to update cart: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCheckoutSubmitting = false;
        });
      } else {
        _isCheckoutSubmitting = false;
      }
    }
  }

  String? _resolveProductImage({
    String? baseImageUrl,
    String? thumbnail,
    String? photo,
    String? defaultImageUrl,
  }) {
    final sanitizedBase = (baseImageUrl?.isNotEmpty ?? false)
        ? baseImageUrl!.trim()
        : null;
    final sanitizedThumbnail = (thumbnail?.isNotEmpty ?? false)
        ? thumbnail!.trim()
        : null;
    final sanitizedPhoto = (photo?.isNotEmpty ?? false) ? photo!.trim() : null;
    if (sanitizedThumbnail != null) {
      if (sanitizedThumbnail.startsWith('http')) {
        return sanitizedThumbnail;
      }
      if (sanitizedBase != null) {
        final normalizedBase = sanitizedBase.endsWith('/')
            ? sanitizedBase.substring(0, sanitizedBase.length - 1)
            : sanitizedBase;
        final normalizedThumb = sanitizedThumbnail.startsWith('/')
            ? sanitizedThumbnail.substring(1)
            : sanitizedThumbnail;
        return '$normalizedBase/$normalizedThumb';
      }
    }
    if (sanitizedPhoto != null) {
      return sanitizedPhoto;
    }
    if (defaultImageUrl != null && defaultImageUrl.isNotEmpty) {
      return defaultImageUrl;
    }
    return null;
  }

  double _calculateSubtotal() {
    return cartItems.fold(
      0.0,
      (sum, item) =>
          sum +
          (((item['price'] as num?)?.toDouble() ?? 0.0) *
              ((item['quantity'] as num?)?.toDouble() ?? 1.0)),
    );
  }

  List<Map<String, dynamic>> _groupCartItems() {
    final List<Map<String, dynamic>> grouped = [];
    final Set<String> processedAddons = {};

    for (final item in cartItems) {
      final isAddon = item['isAddon'] == true;
      final cartKey = item['id'] as String;

      // Skip if this addon was already processed as part of a main product group
      if (isAddon && processedAddons.contains(cartKey)) {
        continue;
      }

      if (!isAddon) {
        // This is a main product, find its add-ons
        final List<Map<String, dynamic>> relatedAddons = [];

        for (final potentialAddon in cartItems) {
          final potentialAddonIsAddon = potentialAddon['isAddon'] == true;
          final parentKey = potentialAddon['parentCartKey'] as String?;

          if (potentialAddonIsAddon && parentKey == cartKey) {
            relatedAddons.add(potentialAddon);
            processedAddons.add(potentialAddon['id'] as String);
          }
        }

        grouped.add({'main': item, 'addons': relatedAddons});
      } else if (!processedAddons.contains(cartKey)) {
        // This is an orphaned add-on (no parent found), treat as standalone
        grouped.add({'main': item, 'addons': []});
        processedAddons.add(cartKey);
      }
    }

    return grouped;
  }

  Widget _buildCartWithItems() {
    final subtotal = _serverReportedTotal ?? _calculateSubtotal();
    final totalQty = _calculateTotalQuantity();
    final total = subtotal + deliveryCost;

    // Group items: main products with their add-ons
    final groupedItems = _groupCartItems();

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, groupIndex) {
              final group = groupedItems[groupIndex];
              final mainItem = group['main'] as Map<String, dynamic>;
              final addons =
                  (group['addons'] as List<Map<String, dynamic>>?) ?? [];
              final mainIndex = cartItems.indexWhere(
                (item) => item['id'] == mainItem['id'],
              );
              final cartKey = mainItem['id'] as String?;

              return Column(
                children: [
                  // Main product
                  CartItemCard(
                    item: mainItem,
                    index: mainIndex,
                    isMainProduct: addons.isNotEmpty,
                    onQuantityDecrease: () {
                      final itemId = cartItems[mainIndex]['itemId'] as String?;
                      final currentQty =
                          (cartItems[mainIndex]['quantity'] as num?)?.toInt() ??
                          1;
                      if (currentQty > 1) {
                        setState(() {
                          cartItems[mainIndex]['quantity'] = currentQty - 1;
                          _serverReportedTotal = null;
                          _serverReportedQty = null;
                        });
                        if (itemId != null) {
                          _recordQuantityChange(itemId, -1);
                        }
                        // Keep cart badge in sync with quantity changes
                        _persistQuantitySnapshot();
                        _showQuantityUpdatedToast();
                      }
                    },
                    onQuantityIncrease: () {
                      final itemId = cartItems[mainIndex]['itemId'] as String?;
                      final currentQty =
                          (cartItems[mainIndex]['quantity'] as num?)?.toInt() ??
                          0;
                      setState(() {
                        cartItems[mainIndex]['quantity'] = currentQty + 1;
                        _serverReportedTotal = null;
                        _serverReportedQty = null;
                      });
                      if (itemId != null) {
                        _recordQuantityChange(itemId, 1);
                      }
                      // Keep cart badge in sync with quantity changes
                      _persistQuantitySnapshot();
                      _showQuantityUpdatedToast();
                    },
                    onDelete: () {
                      if (cartKey != null && _deletingItems.contains(cartKey)) {
                        return;
                      }
                      _handleDeleteItem(
                        cartKey: cartKey,
                        index: mainIndex,
                        hasAddons: addons.isNotEmpty,
                      );
                    },
                  ),

                  // Add-on products
                  ...addons.map((addonItem) {
                    final addonIndex = cartItems.indexWhere(
                      (item) => item['id'] == addonItem['id'],
                    );
                    final addonCartKey = addonItem['id'] as String?;

                    return CartItemCard(
                      item: addonItem,
                      index: addonIndex,
                      isAddonProduct: true,
                      onQuantityDecrease: () {
                        final itemId =
                            cartItems[addonIndex]['itemId'] as String?;
                        final currentQty =
                            (cartItems[addonIndex]['quantity'] as num?)
                                ?.toInt() ??
                            1;
                        if (currentQty > 1) {
                          setState(() {
                            cartItems[addonIndex]['quantity'] = currentQty - 1;
                            _serverReportedTotal = null;
                            _serverReportedQty = null;
                          });
                          if (itemId != null) {
                            _recordQuantityChange(itemId, -1);
                          }
                          // Keep cart badge in sync with quantity changes
                          _persistQuantitySnapshot();
                          _showQuantityUpdatedToast();
                        }
                      },
                      onQuantityIncrease: () {
                        final itemId =
                            cartItems[addonIndex]['itemId'] as String?;
                        final currentQty =
                            (cartItems[addonIndex]['quantity'] as num?)
                                ?.toInt() ??
                            0;
                        setState(() {
                          cartItems[addonIndex]['quantity'] = currentQty + 1;
                          _serverReportedTotal = null;
                          _serverReportedQty = null;
                        });
                        if (itemId != null) {
                          _recordQuantityChange(itemId, 1);
                        }
                        // Keep cart badge in sync with quantity changes
                        _persistQuantitySnapshot();
                        _showQuantityUpdatedToast();
                      },
                      onDelete: () {
                        if (addonCartKey != null &&
                            _deletingItems.contains(addonCartKey)) {
                          return;
                        }
                        _handleDeleteItem(
                          cartKey: addonCartKey,
                          index: addonIndex,
                        );
                      },
                    );
                  }),
                ],
              );
            }, childCount: groupedItems.length),
          ),
        ),

        // Order Summary
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildOrderSummary(subtotal, total, totalQty),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 20)),

        // Checkout Button
        SliverToBoxAdapter(
          child: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.1),
                    spreadRadius: 1,
                    blurRadius: 3,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isCheckoutSubmitting ? null : _handleCheckout,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF151D51),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isCheckoutSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Text(
                              'Checkout',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        NavigationService.instance.switchToTab(0);
                        final navigator = Navigator.of(context);
                        if (navigator.canPop()) {
                          navigator.popUntil((route) => route.isFirst);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFBF00),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Continue Shopping',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderSummary(double subtotal, double total, int totalQty) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '\$${total.toStringAsFixed(2)}',
                  textAlign: TextAlign.right,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
