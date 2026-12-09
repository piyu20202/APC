import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:apcproject/services/storage_service.dart';
import '../profile_page/myorder.dart';
import '../../layout/app_layout.dart';

class OrderPlacedPage extends StatefulWidget {
  const OrderPlacedPage({super.key});

  @override
  State<OrderPlacedPage> createState() => _OrderPlacedPageState();
}

class _OrderPlacedPageState extends State<OrderPlacedPage> {
  bool _guestNoAccount = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resolveGuestNoAccount();
    });
  }

  Future<void> _resolveGuestNoAccount() async {
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    bool guestNoAccount = args?['guest_no_account'] == true;
    if (args?['guest_no_account'] == null) {
      final loggedIn = await StorageService.isLoggedIn();
      final checkoutData = await StorageService.getCheckoutData();
      final createAccount =
          (checkoutData?['create_account'] ?? 0) == 1 ||
          checkoutData?['create_account']?.toString() == '1';
      guestNoAccount = !loggedIn && !createAccount;
    }

    if (!mounted) return;
    setState(() => _guestNoAccount = guestNoAccount);
  }

  void _onContinueShopping() {
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/main',
      (route) => false,
      arguments: {'tabIndex': 0},
    );
  }

  void _onMyOrders() {
    if (_guestNoAccount) {
      Fluttertoast.showToast(
        msg:
            'You are a Guest user. Please log in or create an account',
        toastLength: Toast.LENGTH_LONG,
      );
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/signin',
        (route) => false,
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MyOrdersPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F8),
        elevation: 0,
        title: const Text(
          'Order Placed',
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: AppLayout.constrainWidth(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 60.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Center(
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.4,
                          maxHeight: MediaQuery.of(context).size.height * 0.15,
                        ),
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              Icons.image,
                              size: 80,
                              color: Colors.grey,
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 80,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Thank you for your order!',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<Map<String, dynamic>?>(
                      future: StorageService.getOrderData(),
                      builder: (context, snapshot) {
                        String invoiceNumber = '';
                        if (snapshot.hasData && snapshot.data != null) {
                          final order = snapshot.data!['order']
                              as Map<String, dynamic>?;
                          invoiceNumber =
                              order?['order_number'] as String? ?? '';
                        }

                        final paymentToken =
                            args?['payment_token']?.toString() ?? '';
                        final showTransactionId = paymentToken.isNotEmpty &&
                            paymentToken != invoiceNumber;

                        return Column(
                          children: [
                            if (invoiceNumber.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Text(
                                  'Invoice Number: #$invoiceNumber',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF151D51),
                                  ),
                                  textAlign: TextAlign.center,
                                  softWrap: true,
                                ),
                              ),
                            if (showTransactionId)
                              Text(
                                'Transaction ID: $paymentToken',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                ),
                                textAlign: TextAlign.center,
                                softWrap: true,
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 40),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _onContinueShopping,
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF002e5b)),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Continue Shopping',
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: TextStyle(
                                color: Color(0xFF002e5b),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _onMyOrders,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF002e5b),
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'My Orders',
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
