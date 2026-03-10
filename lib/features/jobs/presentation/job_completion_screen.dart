import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../core/config/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../data/job_repository_supabase.dart';

class JobCompletionScreen extends StatefulWidget {
  final String? jobId;
  const JobCompletionScreen({super.key, this.jobId});

  @override
  State<JobCompletionScreen> createState() => _JobCompletionScreenState();
}

class _JobCompletionScreenState extends State<JobCompletionScreen> {
  bool _completed = false;
  bool _submitting = false;

  final _notesCtrl = TextEditingController();
  final _jobRepo = JobRepositorySupabase();

  bool _photoBefore = false;
  bool _photoAfter = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<String?> _resolveJobId() async {
    if (widget.jobId != null && widget.jobId!.isNotEmpty) return widget.jobId!;
    final items = await _jobRepo.fetchActiveJobs();
    for (final job in items) {
      if (job.status == 'in_progress') {
        return job.id;
      }
    }
    return null;
  }

  Future<void> _complete() async {
    if (_completed || _submitting) return;
    setState(() => _submitting = true);

    try {
      final jobId = await _resolveJobId();
      if (jobId == null) {
        throw Exception('No active job found to complete.');
      }

      await _jobRepo.updateStatus(jobId, 'completed');

      if (!mounted) return;
      setState(() => _completed = true);
      Navigator.popUntil(context, (r) => r.settings.name == AppRoutes.home || r.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job completed successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Completion failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const String amount = '6 500 XOF';

    return Scaffold(
      backgroundColor: AppColors.background,

      // ✅ Modern top bar (text)
      appBar: PreferredSize(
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
                      child: const Icon(
                        Iconsax.arrow_left_2,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Completion',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),
          ),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
        child: Column(
          children: [
            // ✅ Hero amount
            _glassCard(
              child: Row(
                children: [
                  Container(
                    height: 54,
                    width: 54,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Iconsax.wallet_2,
                      color: AppColors.textPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Final amount',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          amount,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 24,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Iconsax.verify, size: 16),
                        SizedBox(width: 6),
                        Text('OK', style: TextStyle(fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ✅ proof
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Proof (optional)',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _proofTile(
                          title: 'Before',
                          subtitle: _photoBefore ? 'Added' : 'Add photo',
                          icon: _photoBefore ? Iconsax.gallery_tick : Iconsax.gallery_add,
                          active: _photoBefore,
                          onTap: () => setState(() => _photoBefore = !_photoBefore),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _proofTile(
                          title: 'After',
                          subtitle: _photoAfter ? 'Added' : 'Add photo',
                          icon: _photoAfter ? Iconsax.gallery_tick : Iconsax.gallery_add,
                          active: _photoAfter,
                          onTap: () => setState(() => _photoAfter = !_photoAfter),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ✅ notes
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notes',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: TextField(
                      controller: _notesCtrl,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        hintText: 'E.g. deposit done, customer satisfied...',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // ✅ Slider
            _SlideToComplete(
              enabled: !_completed && !_submitting,
              onComplete: _complete,
            ),
          ],
        ),
      ),
    );
  }

  Widget _proofTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: active ? AppColors.primary.withValues(alpha: .14) : AppColors.background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: active ? AppColors.primary.withValues(alpha: .22) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Icon(icon, size: 20, color: AppColors.textPrimary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Iconsax.arrow_right_3,
                size: 18,
                color: active ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ],
          ),
        ),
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
          BoxShadow(
            color: Colors.black.withValues(alpha: .03),
            blurRadius: 16,
            offset: const Offset(0, 10),
          ),
        ],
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

class _SlideToComplete extends StatefulWidget {
  final bool enabled;
  final Future<void> Function() onComplete;

  const _SlideToComplete({
    required this.enabled,
    required this.onComplete,
  });

  @override
  State<_SlideToComplete> createState() => _SlideToCompleteState();
}

class _SlideToCompleteState extends State<_SlideToComplete> {
  double _dx = 0.0;

  @override
  Widget build(BuildContext context) {
    const double h = 58.0;

    return LayoutBuilder(
      builder: (context, c) {
        // ✅ always double (no num)
        final double maxDx = (c.maxWidth - h);
        final double max = maxDx < 0 ? 0.0 : maxDx;

        void animateBack() => setState(() => _dx = 0.0);

        return Container(
          height: h,
          decoration: BoxDecoration(
            color: widget.enabled ? Colors.white : const Color(0xFFE5E7EB),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE5E7EB)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .06),
                blurRadius: 22,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            children: [
              Center(
                child: Text(
                  widget.enabled ? 'Slide to complete' : 'Completed',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: widget.enabled ? AppColors.textSecondary : AppColors.textPrimary,
                  ),
                ),
              ),
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      width: (_dx + h).clamp(h, c.maxWidth).toDouble(),
                      decoration: BoxDecoration(
                        color: widget.enabled ? AppColors.primary.withValues(alpha: .18) : Colors.transparent,
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                left: _dx,
                top: 0,
                bottom: 0,
                child: GestureDetector(
                  onHorizontalDragUpdate: widget.enabled
                      ? (d) {
                          setState(() {
                            final next = _dx + d.delta.dx;
                            _dx = next.clamp(0.0, max).toDouble(); // ✅ double
                          });
                        }
                      : null,
                  onHorizontalDragEnd: widget.enabled
                      ? (_) async {
                          final bool done = _dx >= max * 0.92;
                          if (done) {
                            setState(() => _dx = max); // ✅ max is double
                            await widget.onComplete();
                          } else {
                            animateBack();
                          }
                        }
                      : null,
                  child: Container(
                    height: h,
                    width: h,
                    decoration: BoxDecoration(
                      color: widget.enabled ? AppColors.primary : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Iconsax.tick_circle,
                      color: Colors.black,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
