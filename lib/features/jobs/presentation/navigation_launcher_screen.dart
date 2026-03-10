import 'package:flutter/material.dart';
import '../../../core/config/app_colors.dart';

class NavigationLauncherScreen extends StatelessWidget {
  const NavigationLauncherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Navigation')),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Ici on lancera Google Maps/Waze via url_launcher.\n'
          'Utilisez ce point d’entrée pour démarrer la navigation externe.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
