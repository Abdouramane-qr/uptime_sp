import 'dart:async';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../jobs/data/job_repository_supabase.dart';
import '../../jobs/domain/job_item.dart';

import '../../../core/config/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/widgets/app_button.dart';

class JobDetailScreen extends StatefulWidget {
  const JobDetailScreen({super.key});

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  final _jobRepo = JobRepositorySupabase();
  JobItem? _job;
  bool _loading = true;
  StreamSubscription? _sub;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_job == null) {
      final jobId = ModalRoute.of(context)!.settings.arguments as String;
      _init(jobId);
    }
  }

  Future<void> _init(String jobId) async {
    // 1. Chargement forcé (Future) pour éviter le "Job not found"
    final initial = await _jobRepo.fetchJob(jobId);
    if (mounted) {
      setState(() {
        _job = initial;
        _loading = false;
      });
    }

    // 2. Écoute temps réel en arrière-plan
    _sub?.cancel();
    _sub = _jobRepo.watchJob(jobId).listen((updated) {
      if (mounted && updated != null) {
        setState(() => _job = updated);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_job == null) return const Scaffold(body: Center(child: Text('Mission introuvable')));

    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        child: Column(
          children: [
            _buildHeroCard(_job!),
            const SizedBox(height: 12),
            _buildLocationCard(context, cs, _job!),
            const SizedBox(height: 12),
            AppButton(
              text: 'Démarrer l\'approche',
              onTap: () async {
                await _jobRepo.updateStatus(_job!.id, 'en_route');
                if (!context.mounted) return;
                Navigator.of(context).pushNamed(
                  AppRoutes.pickup,
                  arguments: _job!.id,
                );
              },
              icon: const Icon(Iconsax.play, color: Colors.black),
            ),
            const SizedBox(height: 10),
            AppButton(
              text: 'Retour',
              outline: true,
              onTap: () => Navigator.pop(context),
              icon: const Icon(Iconsax.arrow_left),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(74),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .04),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(14),
                  child: Ink(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Icon(Iconsax.arrow_left_2, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 10),
                Image.asset('assets/logo.png', height: 28, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Iconsax.car)),
                const Expanded(child: Center(child: Text('Détails Mission', style: TextStyle(fontWeight: FontWeight.bold)))),
                _buildServiceBadge(_job?.serviceType ?? 'Dépannage'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildServiceBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          const Icon(Iconsax.truck_fast, size: 16, color: AppColors.textPrimary),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildHeroCard(JobItem job) {
    return _glassCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Iconsax.truck_fast, color: AppColors.textPrimary, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(job.serviceType ?? 'Tow Service', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppColors.textPrimary)),
                const SizedBox(height: 6),
                Text('Statut : ${job.status.toUpperCase()}', style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('Détails : ${job.breakdownDetails ?? "Aucun détail fourni"}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(BuildContext context, ColorScheme cs, JobItem job) {
    return _card(
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Icon(Iconsax.location, color: cs.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Position Client', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text('GPS: ${job.pickupLat?.toStringAsFixed(4)}, ${job.pickupLng?.toStringAsFixed(4)}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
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
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: .03), blurRadius: 16, offset: const Offset(0, 10)),
        ],
      ),
      child: child,
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 22, offset: const Offset(0, 14)),
        ],
      ),
      child: child,
    );
  }
}
