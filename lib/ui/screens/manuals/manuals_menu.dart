import 'package:flutter/material.dart';
import '../../../core/utils/external_link_launcher.dart';
import 'manuals_listdownload.dart';
import '../drawer_view/drawer.dart';
import '../../layout/app_layout.dart';

class ManualsMenuPage extends StatelessWidget {
  const ManualsMenuPage({super.key});

  static Future<void> _openYouTubeChannel(BuildContext context) async {
    final opened = await ExternalLinkLauncher.openYouTubeChannel();

    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open YouTube. Please open YouTube and search for APC Automotion Plus.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F8),
        elevation: 0,
        title: const Text(
          'Installation Manuals',
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: AppLayout.constrainWidth(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),

                // Page Title
                const Text(
                  'Installation Manuals',
                  softWrap: true,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF151D51),
                  ),
                ),

                const SizedBox(height: 8),

                // Subtitle
                Text(
                  'Choose the type of installation help you need',
                  softWrap: true,
                  style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                ),

                const SizedBox(height: 40),

                // Manual Download Documents Card
                _buildManualCard(
                  context: context,
                  title: 'Installation Manual Download Documents',
                  subtitle: 'Download PDF manuals and installation guides',
                  icon: Icons.description_outlined,
                  iconColor: Colors.orange,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ManualsListViewPage(
                          type: 'documents',
                          title: 'Installation Manual Documents',
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // Instruction Videos Card
                _buildManualCard(
                  context: context,
                  title: 'Instruction Videos for Installation Help',
                  subtitle: 'Watch step-by-step video tutorials',
                  icon: Icons.play_circle_outline,
                  iconColor: Colors.red,
                  onTap: () => _openYouTubeChannel(context),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManualCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              spreadRadius: 1,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon Container
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 40, color: iconColor),
            ),

            const SizedBox(width: 20),

            // Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    softWrap: true,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF151D51),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    subtitle,
                    softWrap: true,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),

            // Arrow Icon
            Icon(Icons.arrow_forward_ios, color: Colors.grey[400], size: 20),
          ],
        ),
      ),
    );
  }
}
