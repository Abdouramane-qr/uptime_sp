import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../core/config/app_colors.dart';
import '../../../core/services/supabase_service.dart';

class DriversCrudView extends StatefulWidget {
  const DriversCrudView({super.key});

  @override
  State<DriversCrudView> createState() => _DriversCrudViewState();
}

class _DriversCrudViewState extends State<DriversCrudView> {
  List<Map<String, dynamic>> _team = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTeam();
  }

  Future<void> _loadTeam() async {
    try {
      final user = SupabaseService.client.auth.currentUser;
      if (user == null) return;

      // Récupérer le tenant_id de l'utilisateur actuel
      final profile = await SupabaseService.client
          .from('profiles')
          .select('tenant_id')
          .eq('id', user.id)
          .single();

      final tenantId = profile['tenant_id'];

      if (tenantId != null) {
        final data = await SupabaseService.client
            .from('profiles')
            .select('id, full_name, phone, role')
            .eq('tenant_id', tenantId)
            .order('full_name');

        if (mounted) {
          setState(() {
            _team = List<Map<String, dynamic>>.from(data);
            _loading = false;
          });
        }
      } else {
        if (mounted) setState(() => _loading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _glassCard(
          child: Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Iconsax.profile_2user, color: AppColors.textPrimary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Équipe & Drivers',
                      style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_team.length} membre(s)',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
          child: _loading 
            ? const Center(child: CircularProgressIndicator())
            : _team.isEmpty
              ? const Center(child: Text('Aucun membre dans l\'équipe.'))
              : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: ListView.separated(
              itemCount: _team.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final m = _team[i];

                return _card(
                  child: Row(
                    children: [
                      Container(
                        height: 46,
                        width: 46,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: const Icon(Iconsax.user, color: AppColors.textPrimary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m['full_name'] ?? 'Inconnu',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              m['role']?.toString().toUpperCase() ?? 'MEMBER',
                              style: TextStyle(
                                fontWeight: FontWeight.bold, 
                                color: m['role'] == 'owner' ? AppColors.success : AppColors.textSecondary,
                                fontSize: 11
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (m['phone'] != null)
                        _SmallActionIcon(
                          icon: Iconsax.call,
                          onTap: () {}, // Intégration appel possible ici
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: child,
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 22,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SmallActionIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _SmallActionIcon({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Icon(icon, size: 18, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
