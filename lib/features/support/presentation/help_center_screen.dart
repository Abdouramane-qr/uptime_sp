import 'package:flutter/material.dart';
import '../../../core/config/app_colors.dart';
import '../../../core/routing/app_routes.dart';

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final faqs = [
      'How do I accept a job?',
      'What if the customer cancels?',
      'Before/after photos: why?',
      'Payments: when are they sent?',
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Help Center')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: const Text(
              'Guides & safety procedures for roadside operations.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 12),
          ...faqs.map(
            (q) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.help_outline_rounded),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      q,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.contactSupport),
            icon: const Icon(Icons.support_agent_rounded),
            label: const Text('Contact support'),
          ),
        ],
      ),
    );
  }
}
