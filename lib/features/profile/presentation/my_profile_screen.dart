import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../core/config/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/supabase_service.dart';

class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({super.key});

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  Map<String, dynamic>? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      final data = await SupabaseService.client
          .from('profiles')
          .select('full_name, phone, tenants(name, type)')
          .eq('id', user.id)
          .single();

      if (mounted) {
        setState(() {
          _profile = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final tenant = _profile?['tenants'] as Map<String, dynamic>?;
    final companyName = tenant?['name'] ?? 'Indépendant';
    final accountType = tenant?['type']?.toString().toUpperCase() ?? 'SP';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 90),
      children: [
        _glassCard(
          child: Row(
            children: [
              Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: const Icon(Iconsax.user, color: AppColors.textPrimary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _profile?['full_name'] ?? 'Utilisateur',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$companyName • $accountType',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        _menuTile(
          icon: Iconsax.truck_fast,
          title: 'Mon véhicule',
          subtitle: 'Gérer les documents et l\'équipement',
          onTap: () => Navigator.pushNamed(context, AppRoutes.towTruck),
        ),
        _menuTile(
          icon: Iconsax.message_question,
          title: 'Centre d\'aide',
          subtitle: 'FAQ et assistance technique',
          onTap: () => Navigator.pushNamed(context, AppRoutes.helpCenter),
        ),

        const SizedBox(height: 12),

        _dangerTile(
          icon: Iconsax.logout_1,
          title: 'Déconnexion',
          onTap: () async {
            await SupabaseService.client.auth.signOut();
            if (!context.mounted) return;
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.login,
              (r) => false,
            );
          },
        ),
      ],
    );
  }

  Widget _menuTile({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .12), borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: AppColors.textPrimary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Iconsax.arrow_right_3, color: AppColors.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _dangerTile({required IconData icon, required String title, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: .06),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: .14), borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: AppColors.danger, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.danger))),
            const Icon(Iconsax.arrow_right_3, color: AppColors.danger, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 22, offset: const Offset(0, 14))],
      ),
      child: child,
    );
  }
}
