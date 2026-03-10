import 'package:flutter/material.dart';
import '../../../core/config/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../jobs/domain/job_item.dart';

class IncomingRequestSheet extends StatelessWidget {
  final JobItem job;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const IncomingRequestSheet({
    super.key,
    required this.job,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 5,
              width: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.warning_amber_rounded),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'New request',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _Row(label: 'Service', value: job.serviceType ?? 'Unknown'),
            _Row(label: 'Status', value: job.status),
            _Row(label: 'Created', value: job.createdAt.toString()),
            const Divider(height: 22),
            Row(
              children: [
                const Text(
                  'Estimated earnings',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const Spacer(),
                Text(
                  job.estimatedPrice != null ? '${job.estimatedPrice!.toStringAsFixed(0)} XOF' : 'TBD',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    text: 'Decline',
                    onTap: onDecline,
                    outline: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    text: 'Accept',
                    onTap: onAccept,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
