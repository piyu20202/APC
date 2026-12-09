import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../signin_view/signin.dart';
import '../drawer_view/drawer.dart';
import '../../../services/user_role_service.dart';
import '../../../providers/auth_provider.dart';
import 'accountinfo.dart';
import 'myorder.dart';
import 'editprofile.dart';
import 'resetpassword.dart';
import '../../../screens/userdelete.dart';
import '../../layout/app_layout.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  bool _isTrader = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkTraderStatus();
  }

  Future<void> _checkTraderStatus() async {
    final isTrader = await UserRoleService.isTraderUser();
    if (!mounted) return;
    setState(() {
      _isTrader = isTrader;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text(
          'Profile',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: const Color(0xFFF8F8F8),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: AppLayout.constrainWidth(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                if (!_isLoading && !_isTrader) ...[
                  _buildTraderUpgradeCard(),
                  const SizedBox(height: 16),
                ],

                // Profile Menu
                Consumer<AuthProvider>(
                  builder: (context, authProvider, _) {
                    final isGuest = !authProvider.isLoggedIn;
                    return Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey[300]!),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withValues(alpha: 0.1),
                            spreadRadius: 1,
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildMenuItem(
                            context: context,
                            title: 'Account Info',
                            isDisabled: isGuest,
                            onTap: isGuest
                                ? () => _showGuestMessage()
                                : () {
                                    // Navigate to Account Info page
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const AccountInfoPage(),
                                      ),
                                    );
                                  },
                          ),
                          _buildDivider(),
                          _buildMenuItem(
                            context: context,
                            title: 'My Orders',
                            isDisabled: isGuest,
                            onTap: isGuest
                                ? () => _showGuestMessage()
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const MyOrdersPage(),
                                      ),
                                    );
                                  },
                          ),
                          _buildDivider(),
                          _buildMenuItem(
                            context: context,
                            title: 'Edit Profile',
                            isDisabled: isGuest,
                            onTap: isGuest
                                ? () => _showGuestMessage()
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const EditProfilePage(),
                                      ),
                                    );
                                  },
                          ),
                          _buildDivider(),
                          _buildMenuItem(
                            context: context,
                            title: 'Reset Password',
                            isDisabled: isGuest,
                            onTap: isGuest
                                ? () => _showGuestMessage()
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const ResetPasswordPage(),
                                      ),
                                    );
                                  },
                          ),
                          _buildDivider(),
                          _buildMenuItem(
                            context: context,
                            title: 'Delete Account',
                            isDestructive: true,
                            isDisabled: isGuest,
                            onTap: isGuest
                                ? () => _showGuestMessage()
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const UserDeletePage(),
                                      ),
                                    );
                                  },
                          ),
                          _buildDivider(),
                          _buildMenuItem(
                            context: context,
                            title: isGuest ? 'Logout as Guest' : 'Logout',
                            onTap: () {
                              _showLogoutDialog(context, isGuest: isGuest);
                            },
                            isDestructive: true,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                // Add bottom padding to prevent content from being cut off
                SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildTraderUpgradeCard() {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please logout from this account and apply to register as a Trade Account.',
            ),
            duration: Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.orange.shade400, Colors.orange.shade600],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.withValues(alpha: 0.3),
              spreadRadius: 2,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.business, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Apply for Trade Account',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Unlock exclusive benefits to your business',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.95),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required BuildContext context,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
    bool isDisabled = false,
  }) {
    return InkWell(
      onTap: isDisabled ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: isDisabled
                ? Colors.grey[400]
                : (isDestructive ? Colors.red : const Color(0xFF151D51)),
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Colors.grey[300]!,
            width: 1,
            style: BorderStyle.solid,
          ),
        ),
      ),
    );
  }

  void _showGuestMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please login to access this feature'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, {bool isGuest = false}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final title = isGuest ? 'Logout as Guest' : 'Logout';
        final content = isGuest
            ? 'Do you want to logout as guest?'
            : 'Do you want to logout?';
        return AlertDialog(
          title: Text(
            title,
            style: const TextStyle(
              color: Color(0xFF1A365D),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(content, style: const TextStyle(fontSize: 16)),
          actions: [
            Row(
              children: [
                // Cancel Button
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 1,
                    ),
                    child: const Text(
                      'CANCEL',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Yes Button
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      // Close confirm dialog
                      Navigator.of(context).pop();

                      // Show blocking loader while we call logout + clear local data
                      showDialog(
                        context: this.context,
                        barrierDismissible: false,
                        builder: (_) =>
                            const Center(child: CircularProgressIndicator()),
                      );

                      try {
                        final authProvider = Provider.of<AuthProvider>(
                          this.context,
                          listen: false,
                        );
                        await authProvider.logout();
                      } finally {
                        if (mounted) {
                          Navigator.of(this.context).pop(); // close loader
                        }
                      }

                      if (!mounted) return;
                      // Navigate to signin screen (after data is cleared)
                      Navigator.pushAndRemoveUntil(
                        this.context,
                        MaterialPageRoute(
                          builder: (context) => const SigninScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(
                        0xFF151D51,
                      ), // Same as login page button
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 2,
                    ),
                    child: const Text(
                      'YES',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
