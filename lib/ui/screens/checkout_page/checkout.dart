import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:apcproject/services/analytics_service.dart';
import 'package:apcproject/services/storage_service.dart';
import '../../../providers/auth_provider.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/settings_model.dart';
import '../../../data/services/settings_service.dart';
import '../../../core/utils/logger.dart';
import '../../widgets/auth_input_field.dart';
import '../../layout/app_layout.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  // Form controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _companyController = TextEditingController();
  final _areaCodeController = TextEditingController();
  final _landlineController = TextEditingController();
  final _unitController = TextEditingController();
  final _addressController = TextEditingController();
  final _suburbController = TextEditingController();
  final _postCodeController = TextEditingController();
  final _orderNoteController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Shipping method
  String _shippingMethod = 'Ship to Address';
  int? _selectedPickupLocationId;
  List<PickupLocation> _pickupLocations = [];

  // Login status
  bool _isLoggedIn = false;
  bool _isLoadingUserData = true;
  bool _createAccount = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // States list
  final List<String> _states = [
    'NSW',
    'VIC',
    'QLD',
    'SA',
    'WA',
    'TAS',
    'NT',
    'ACT',
  ];
  String? _selectedState;

  // Country selection - only Australia is supported
  String? _selectedCountry = 'Australia';

  @override
  void initState() {
    super.initState();
    _checkLoginAndPrefillForm();
    _addAddressListenersForShippingSummary();
  }

  VoidCallback? _shippingSummaryRebuild;

  void _addAddressListenersForShippingSummary() {
    _shippingSummaryRebuild = () {
      if (mounted) setState(() {});
    };
    _unitController.addListener(_shippingSummaryRebuild!);
    _addressController.addListener(_shippingSummaryRebuild!);
    _suburbController.addListener(_shippingSummaryRebuild!);
    _postCodeController.addListener(_shippingSummaryRebuild!);
  }

  /// Pre-fill billing/address fields from user profile.
  void _prefillFromUserProfile(UserModel user) {
    _nameController.text = user.name;
    _emailController.text = user.email;
    _mobileController.text = user.phone;
    if (user.areaCode != null) _areaCodeController.text = user.areaCode!;
    if (user.landline != null) _landlineController.text = user.landline!;
    if (user.unitApartmentNo != null)
      _unitController.text = user.unitApartmentNo!;
    if (user.address != null) _addressController.text = user.address!;
    if (user.city != null) _suburbController.text = user.city!;
    if (user.zip != null) _postCodeController.text = user.zip!;
    if (user.state != null && _states.contains(user.state)) {
      _selectedState = user.state;
    }
    if (user.country != null && user.country!.isNotEmpty) {
      // Normalize country code to dropdown value (only Australia supported)
      _selectedCountry = user.country == 'AU' ? 'Australia' : user.country;
    }
  }

  /// Check login status and pre-fill form with logged-in user data
  Future<void> _checkLoginAndPrefillForm() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    _isLoggedIn = authProvider.isLoggedIn;

    if (_isLoggedIn) {
      final user = authProvider.currentUser;
      if (user != null) {
        _prefillFromUserProfile(user);
      }
    }

    await _loadPickupLocations();

    if (mounted) {
      setState(() {
        _isLoadingUserData = false;
      });
    }
  }

  Future<void> _loadPickupLocations() async {
    try {
      var settings = await StorageService.getSettings();
      if (settings == null || settings.pickupLocations.isEmpty) {
        settings = await SettingsService().getSettings();
        await StorageService.saveSettings(settings);
      }

      if (!mounted) return;
      _pickupLocations = settings.pickupLocations
          .where((location) => location.status == 1)
          .toList();
    } catch (e) {
      Logger.error('Failed to load pickup locations', e);
    }
  }

  String? _selectedPickupLocationLabel() {
    if (_selectedPickupLocationId == null) return null;
    for (final location in _pickupLocations) {
      if (location.id == _selectedPickupLocationId) {
        return location.location;
      }
    }
    return null;
  }

  @override
  void dispose() {
    if (_shippingSummaryRebuild != null) {
      _unitController.removeListener(_shippingSummaryRebuild!);
      _addressController.removeListener(_shippingSummaryRebuild!);
      _suburbController.removeListener(_shippingSummaryRebuild!);
      _postCodeController.removeListener(_shippingSummaryRebuild!);
    }
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _companyController.dispose();
    _areaCodeController.dispose();
    _landlineController.dispose();
    _unitController.dispose();
    _addressController.dispose();
    _suburbController.dispose();
    _postCodeController.dispose();
    _orderNoteController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while checking login status
    if (_isLoadingUserData) {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          backgroundColor: const Color(0xFFF8F8F8),
          elevation: 0,
          title: const Text(
            'Order Price Details',
            style: TextStyle(
              color: Colors.black,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          iconTheme: const IconThemeData(color: Colors.black),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F8),
        elevation: 0,
        title: const Text(
          'Order Price Details',
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: AppLayout.constrainWidth(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 60.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Shipping Method Section
                  _buildShippingMethodSection(),
                  const SizedBox(height: 24),
                // Billing Details Section
                _buildBillingDetailsSection(),
                const SizedBox(height: 24),

                // Shipping Details Summary
                _buildShippingDetailsSummary(),
                const SizedBox(height: 24),

                // Order Note
                _buildOrderNoteSection(),
                const SizedBox(height: 24),

                if (!_isLoggedIn) ...[
                  _buildCreateAccountSection(),
                  const SizedBox(height: 24),
                ],

                // Continue Button
                _buildContinueButton(),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildShippingMethodSection() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Shipping Method',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              isExpanded: true,
              value: _shippingMethod,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Ship to Address',
                  child: Text(
                    'Ship to Address',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DropdownMenuItem(
                  value: 'Pickup',
                  child: Text('Pickup', overflow: TextOverflow.ellipsis),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  _shippingMethod = value!;
                  if (_shippingMethod == 'Ship to Address') {
                    _selectedPickupLocationId = null;
                  }
                });
              },
            ),
            if (_shippingMethod == 'Pickup') ...[
              const SizedBox(height: 16),
              const Text(
                'Select your Pick-Up Location',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              if (_pickupLocations.isEmpty)
                Text(
                  'Pickup locations are not available right now. Please try again later.',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                )
              else
                ..._pickupLocations.map(
                  (location) => RadioListTile<int>(
                    title: Text(
                      location.location,
                      softWrap: true,
                    ),
                    value: location.id,
                    groupValue: _selectedPickupLocationId,
                    onChanged: (value) {
                      setState(() {
                        _selectedPickupLocationId = value;
                      });
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildShippingDetailsSummary() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.local_shipping, color: Colors.blue[700], size: 24),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Shipping Details',
                    softWrap: true,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF151D51),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildDetailRow('Method', _shippingMethod),
            if (_shippingMethod == 'Ship to Address') ...[
              _buildDetailRow(
                'Address',
                [
                  _unitController.text.trim(),
                  _addressController.text.trim(),
                  _suburbController.text.trim(),
                  _selectedState ?? '',
                  _postCodeController.text.trim(),
                  _selectedCountry ?? '',
                ].where((s) => s.isNotEmpty).join(', '),
              ),
              if (_addressController.text.trim().isEmpty &&
                  _unitController.text.trim().isEmpty)
                Text(
                  'Enter address in Billing Details above',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ] else if (_shippingMethod == 'Pickup' &&
                _selectedPickupLocationLabel() != null) ...[
              _buildDetailRow(
                'Pickup Location',
                _selectedPickupLocationLabel()!,
              ),
            ] else if (_shippingMethod == 'Pickup') ...[
              Text(
                'Select pickup location above',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: TextStyle(
                fontSize: 14,
                color: value.isEmpty ? Colors.grey : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillingDetailsSection() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Billing Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Name
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Name*',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Email
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address*',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your email';
                }
                if (!RegExp(
                  r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                ).hasMatch(value)) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Mobile Number
            TextFormField(
              controller: _mobileController,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: const InputDecoration(
                labelText: 'Mobile Number',
                hintText: '04XXXXXXXX',
                errorMaxLines: 2,
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              validator: (value) {
                final mobile = value?.trim() ?? '';
                if (mobile.isEmpty) return null;
                if (!RegExp(r'^04\d{8}$').hasMatch(mobile)) {
                  return 'Mobile number must start with 04 and be 10 digits';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Company Name
            TextFormField(
              controller: _companyController,
              decoration: const InputDecoration(
                labelText: 'Company Name',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),

            // Landline Number
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 1,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value:
                        _areaCodeController.text.isNotEmpty &&
                            [
                              '02',
                              '03',
                              '07',
                              '08',
                            ].contains(_areaCodeController.text.trim())
                        ? _areaCodeController.text.trim()
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Area Code',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    hint: const Text('Select', overflow: TextOverflow.ellipsis),
                    items: const [
                      DropdownMenuItem(value: '02', child: Text('02')),
                      DropdownMenuItem(value: '03', child: Text('03')),
                      DropdownMenuItem(value: '07', child: Text('07')),
                      DropdownMenuItem(value: '08', child: Text('08')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _areaCodeController.text = value ?? '';
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _landlineController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Landline Number',
                      errorMaxLines: 2,
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    validator: (value) {
                      final landline = value?.trim() ?? '';
                      if (landline.isEmpty) return null;
                      if (!RegExp(r'^\d{8}$').hasMatch(landline)) {
                        return 'Landline number must be 8 digits';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Unit/Apartment Number
            TextFormField(
              controller: _unitController,
              keyboardType: TextInputType.text,
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'[a-zA-Z0-9\s\-\#/]+'),
                ),
              ],
              decoration: const InputDecoration(
                labelText: 'Unit/Apartment Number',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),

            // Address
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Address*',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your address';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Suburb
            TextFormField(
              controller: _suburbController,
              decoration: const InputDecoration(
                labelText: 'Suburb*',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your suburb';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // State and Post Code
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 1,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value:
                        (_selectedState != null &&
                            _states.contains(_selectedState))
                        ? _selectedState
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'State*',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                      errorMaxLines: 2,
                    ),
                    hint: const Text(
                      'Select',
                      overflow: TextOverflow.ellipsis,
                    ),
                    items: _states.map((state) {
                      return DropdownMenuItem(
                        value: state,
                        child: Text(
                          state,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedState = value;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select state';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 1,
                  child: TextFormField(
                    controller: _postCodeController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Post Code*',
                      errorMaxLines: 2,
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    validator: (value) {
                      final postcode = value?.trim() ?? '';
                      if (postcode.isEmpty) {
                        return 'Please enter post code';
                      }
                      if (!RegExp(r'^\d{2,4}$').hasMatch(postcode)) {
                        return 'Post code must be 2 to 4 digits';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Country fixed as Australia (no dropdown)
            TextFormField(
              readOnly: true,
              initialValue: 'Australia',
              decoration: const InputDecoration(
                labelText: 'Country',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderNoteSection() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Order Note (Optional)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _orderNoteController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText:
                    'Add any special instructions or notes for your order...',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateAccountSection() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _createAccount,
              activeColor: const Color(0xFF151D51),
              onChanged: (value) {
                setState(() {
                  _createAccount = value ?? false;
                  if (!_createAccount) {
                    _passwordController.clear();
                    _confirmPasswordController.clear();
                  }
                });
              },
              title: const Text(
                'Create an account to track your future orders online',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF151D51),
                ),
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            if (_createAccount) ...[
              const SizedBox(height: 8),
              AuthInputField(
                controller: _passwordController,
                label: 'Password',
                icon: Icons.lock,
                placeholder: 'Password',
                isPassword: true,
                obscureText: _obscurePassword,
                onToggleObscure: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                validator: (value) {
                  if (!_createAccount) return null;
                  if (value == null || value.isEmpty) {
                    return 'Please enter password';
                  }
                  if (value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AuthInputField(
                controller: _confirmPasswordController,
                label: 'Confirm Password',
                icon: Icons.lock_outline,
                placeholder: 'Confirm Password',
                isPassword: true,
                obscureText: _obscureConfirmPassword,
                onToggleObscure: () {
                  setState(
                    () => _obscureConfirmPassword = !_obscureConfirmPassword,
                  );
                },
                validator: (value) {
                  if (!_createAccount) return null;
                  if (value == null || value.isEmpty) {
                    return 'Please confirm your password';
                  }
                  if (value != _passwordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContinueButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSubmitting
            ? null
            : () async {
                final isFormValid = _formKey.currentState!.validate();

                if (_mobileController.text.trim().isEmpty &&
                    _landlineController.text.trim().isEmpty) {
                  Fluttertoast.showToast(
                    msg:
                        'Either the mobile number or the landline number is mandatory',
                    toastLength: Toast.LENGTH_LONG,
                  );
                  return;
                }

                if (isFormValid) {
                  if (_shippingMethod == 'Pickup' &&
                      _selectedPickupLocationId == null) {
                    Fluttertoast.showToast(
                      msg: 'Please select a pickup location',
                      toastLength: Toast.LENGTH_SHORT,
                    );
                    return;
                  }

                  setState(() {
                    _isSubmitting = true;
                  });

                  try {
                    final createUnderAccount = _isLoggedIn
                        ? 0
                        : (_createAccount ? 1 : 0);
                    final password = _isLoggedIn
                        ? ''
                        : (_createAccount
                              ? _passwordController.text.trim()
                              : '');

                    final checkoutData = {
                      'shipping_method': _shippingMethod,
                      'pickup_location': _selectedPickupLocationId,
                      'pickup_location_label': _selectedPickupLocationLabel(),
                      'name': _nameController.text.trim(),
                      'email': _emailController.text.trim(),
                      'mobile': _mobileController.text.trim(),
                      'company': _companyController.text.trim(),
                      'area_code': _areaCodeController.text.trim(),
                      'landline': _landlineController.text.trim(),
                      'unit': _unitController.text.trim(),
                      'address': _addressController.text.trim(),
                      'suburb': _suburbController.text.trim(),
                      'state': _selectedState,
                      'country': 'AU',
                      'post_code': _postCodeController.text.trim(),
                      'order_note': _orderNoteController.text.trim(),
                      'create_account': createUnderAccount,
                      'password': password,
                    };

                    await StorageService.saveCheckoutData(checkoutData);

                    // Clear any stale order data before creating a new one on the payment page
                    await StorageService.clearOrderData();

                    AnalyticsService.logAddShippingInfo(
                      shippingTier: _shippingMethod == 'Pickup'
                          ? 'pickup'
                          : 'ship_to_address',
                    );

                    // Navigate directly to the Payment page
                    if (mounted) {
                      Navigator.pushNamed(context, '/payment');
                    }
                  } finally {
                    if (mounted) {
                      setState(() {
                        _isSubmitting = false;
                      });
                    }
                  }
                }
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF002e5b),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: _isSubmitting
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Text(
                'CONTINUE',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
      ),
    );
  }
}
