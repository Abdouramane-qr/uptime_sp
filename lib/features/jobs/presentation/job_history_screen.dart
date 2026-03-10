import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../data/job_repository_supabase.dart';
import '../domain/job_item.dart';

import '../../../core/config/app_colors.dart';
import '../../../core/routing/app_routes.dart';

class JobHistoryScreen extends StatefulWidget {
  const JobHistoryScreen({super.key});

  @override
  State<JobHistoryScreen> createState() => _JobHistoryScreenState();
}

class _JobHistoryScreenState extends State<JobHistoryScreen> {
  final _jobRepo = JobRepositorySupabase();
  int _filterIndex = 0; // 0=All, 1=Completed, 2=Cancelled
  
  List<JobItem> _filterJobs(List<JobItem> all) {
    return all.where((job) {
      if (_filterIndex == 1) return job.status == 'completed';
      if (_filterIndex == 2) return job.status == 'cancelled';
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final isSmall = w < 360;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: FutureBuilder<List<JobItem>>(
        future: _jobRepo.fetchMyJobs(limit: 50),
        builder: (context, snapshot) {
          final allJobs = snapshot.data ?? [];
          final items = _filterJobs(allJobs);
          
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          return Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(10, isSmall ? 22 : 28, 10, 10),
                child: _glassCard(
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 44, width: 44,
                            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .14), borderRadius: BorderRadius.circular(16)),
                            child: const Icon(Iconsax.receipt_2, color: AppColors.textPrimary, size: 19),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Job history', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary, fontSize: 14)),
                                const SizedBox(height: 6),
                                Text('${items.length} item(s)', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary, fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _chip(label: 'All', selected: _filterIndex == 0, onTap: () => setState(() => _filterIndex = 0), icon: Iconsax.category, compact: true)),
                          const SizedBox(width: 10),
                          Expanded(child: _chip(label: 'Done', selected: _filterIndex == 1, onTap: () => setState(() => _filterIndex = 1), icon: Iconsax.tick_circle, compact: true)),
                          const SizedBox(width: 10),
                          Expanded(child: _chip(label: 'Cancelled', selected: _filterIndex == 2, onTap: () => setState(() => _filterIndex = 2), icon: Iconsax.close_circle, compact: true)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(child: _emptyState())
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final job = items[i];
                          final isCancelled = job.status == 'cancelled';

                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => Navigator.pushNamed(context, AppRoutes.jobHistoryDetail, arguments: job.id),
                              child: Ink(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: const Color(0xFFE5E7EB)),
                                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .03), blurRadius: 16, offset: const Offset(0, 10))],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      height: 46, width: 46,
                                      decoration: BoxDecoration(color: isCancelled ? AppColors.danger.withValues(alpha: .1) : AppColors.primary.withValues(alpha: .14), borderRadius: BorderRadius.circular(16)),
                                      child: Icon(Iconsax.truck_fast, color: isCancelled ? AppColors.danger : AppColors.textPrimary, size: 21),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(job.serviceType ?? 'Roadside Assistance', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary, fontSize: 13.5)),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 8, runSpacing: 6,
                                            children: [
                                              _miniPill(text: job.status, danger: isCancelled, compact: isSmall),
                                              Text(_formatDate(job.createdAt), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary, fontSize: 12)),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Icon(Iconsax.arrow_right_3, size: 18, color: AppColors.textSecondary),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _formatDate(DateTime dt) => "${dt.day}/${dt.month}/${dt.year}";

  Widget _chip({required String label, required bool selected, required VoidCallback onTap, required IconData icon, bool compact = false}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(color: selected ? AppColors.primary.withValues(alpha: .16) : AppColors.background, borderRadius: BorderRadius.circular(16), border: Border.all(color: selected ? AppColors.primary.withValues(alpha: .45) : const Color(0xFFE5E7EB))),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? AppColors.textPrimary : AppColors.textSecondary),
              const SizedBox(width: 6),
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: selected ? AppColors.textPrimary : AppColors.textSecondary))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniPill({required String text, required bool danger, bool compact = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: danger ? AppColors.danger.withValues(alpha: .1) : AppColors.primary.withValues(alpha: .14), borderRadius: BorderRadius.circular(999), border: Border.all(color: danger ? AppColors.danger.withValues(alpha: .25) : AppColors.primary.withValues(alpha: .35))),
      child: Text(text, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: danger ? AppColors.danger : AppColors.textPrimary)),
    );
  }

  Widget _emptyState() {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Iconsax.receipt_2, size: 34, color: AppColors.textPrimary),
        SizedBox(height: 10),
        Text('No jobs yet', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        SizedBox(height: 6),
        Text('Your completed jobs will appear here.', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary, fontSize: 12)),
      ],
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFE5E7EB)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 22, offset: const Offset(0, 14))]),
      child: child,
    );
  }
}
