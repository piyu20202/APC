import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import 'trade_welcome_page.dart';
import 'regular_user_signup.dart';
import '../../layout/app_layout.dart';

class SignupScreen extends StatefulWidget {
  final bool autoSelectTrader;

  const SignupScreen({super.key, this.autoSelectTrader = false});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  String _selectedUserType = 'regular'; // 'regular' or 'trader'
  final GlobalKey<RegularUserSignupState> _regularSignupKey =
      GlobalKey<RegularUserSignupState>();

  @override
  void initState() {
    super.initState();
    // Auto-select trader if coming from upgrade flow
    if (widget.autoSelectTrader) {
      _selectedUserType = 'trader';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: AppLayout.constrainWidth(
          child: _selectedUserType == 'trader'
              ? SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24.0, 0, 24.0, 40.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 20),
                      _buildUserTypeSelector(),
                      const SizedBox(height: 20),
                      const TradeWelcomePage(),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24.0, 0, 24.0, 16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildHeader(),
                            const SizedBox(height: 20),
                            _buildUserTypeSelector(),
                            const SizedBox(height: 20),
                            RegularUserSignup(
                              key: _regularSignupKey,
                              showPrimaryAction: false,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Keep Signup CTA above the keyboard (same pattern as login).
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: Consumer<AuthProvider>(
                          builder: (context, authProvider, child) {
                            return ElevatedButton(
                              onPressed: authProvider.isLoading
                                  ? null
                                  : () => _regularSignupKey.currentState
                                      ?.submitSignup(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF151D51),
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: Colors.grey,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 2,
                              ),
                              child: authProvider.isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                      ),
                                    )
                                  : const Text(
                                      'Signup',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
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
                return Icon(Icons.image, size: 80, color: Colors.grey);
              },
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Signup',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Color(0xFF151D51),
          ),
        ),
      ],
    );
  }

  Widget _buildUserTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedUserType = 'regular';
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151D51),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _selectedUserType == 'regular'
                          ? Colors.white
                          : Colors.grey.shade300,
                      width: _selectedUserType == 'regular' ? 2.5 : 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.person,
                        color: _selectedUserType == 'regular'
                            ? Colors.white
                            : Colors.white70,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Regular User',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _selectedUserType == 'regular'
                                ? Colors.white
                                : Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedUserType = 'trader';
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFBF00),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _selectedUserType == 'trader'
                          ? const Color(0xFF151D51)
                          : Colors.grey.shade300,
                      width: _selectedUserType == 'trader' ? 2.5 : 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.business,
                        color: _selectedUserType == 'trader'
                            ? Colors.black
                            : Colors.black54,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Trade User',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _selectedUserType == 'trader'
                                ? Colors.black
                                : Colors.black54,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
