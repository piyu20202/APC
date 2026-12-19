import 'package:flutter/material.dart';

import '../../config/ai_config.dart';

class DisclosureBannerWidget extends StatelessWidget {
  const DisclosureBannerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF151D51).withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline,
              size: 18,
              color: Color(0xFF151D51),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                AiConfig.disclosureBannerText,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF151D51),
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
