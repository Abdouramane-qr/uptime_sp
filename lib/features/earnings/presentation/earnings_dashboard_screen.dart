import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../data/earnings_repository_supabase.dart';

import '../../../core/config/app_colors.dart';

class EarningsDashboardScreen extends StatefulWidget {
  const EarningsDashboardScreen({super.key});

  @override
  State<EarningsDashboardScreen> createState() => _EarningsDashboardScreenState();
}

class _EarningsDashboardScreenState extends State<EarningsDashboardScreen> {
  final _earningsRepo = EarningsRepositorySupabase();
  bool _hideBalance = false;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final isSmall = w < 360;

    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        _earningsRepo.fetchTotalEarnings(),
        _earningsRepo.fetchPayoutHistory(),
      ]),
      builder: (context, snapshot) {
        final total = snapshot.data?[0] as double? ?? 0.0;
        final payouts = snapshot.data?[1] as List<Map<String, dynamic>>? ?? [];

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 26, 10, 10),
                child: _HeroBalanceCard(
                  balance: total,
                  hide: _hideBalance,
                  isSmall: isSmall,
                  onToggleHide: () => setState(() => _hideBalance = !_hideBalance),
                  onWithdraw: () {},
                  onDetails: () {},
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Payout history', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary, fontSize: 14)),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
              sliver: SliverList.separated(
                itemCount: payouts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final it = payouts[i];
                  return _CompactHistoryTile(
                    isSmall: isSmall,
                    hide: _hideBalance,
                    title: it['title']!,
                    date: it['date']!,
                    status: it['status']!,
                    amount: it['amount']!,
                    paid: it['status'] == 'completed',
                    onTap: () {},
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HeroBalanceCard extends StatelessWidget {
  final double balance;
  final bool hide;
  final bool isSmall;
  final VoidCallback onToggleHide;
  final VoidCallback onWithdraw;
  final VoidCallback onDetails;

  const _HeroBalanceCard({
    required this.balance,
    required this.hide,
    required this.isSmall,
    required this.onToggleHide,
    required this.onWithdraw,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassContainer(
      radius: 28,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 48, width: 48,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .14), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE5E7EB))),
                child: const Icon(Iconsax.wallet_2, color: AppColors.textPrimary, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Text("Total Earnings", style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary, fontSize: 14))),
              _IconPill(icon: hide ? Iconsax.eye : Iconsax.eye_slash, onTap: onToggleHide, size: 44),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            hide ? '••••••' : '${balance.toInt()} XOF',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: isSmall ? 30 : 36, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _PrimaryButton(icon: Iconsax.export_1, text: "Withdraw", onTap: onWithdraw)),
              const SizedBox(width: 10),
              Expanded(child: _SecondaryButton(icon: Iconsax.document_text, text: "Details", onTap: onDetails)),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactHistoryTile extends StatelessWidget {
  final bool isSmall;
  final bool hide;
  final String title;
  final String date;
  final String status;
  final String amount;
  final bool paid;
  final VoidCallback onTap;

  const _CompactHistoryTile({
    required this.isSmall,
    required this.hide,
    required this.title,
    required this.date,
    required this.status,
    required this.amount,
    required this.paid,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE5E7EB))),
        child: Row(
          children: [
            Container(
              height: 44, width: 44,
              decoration: BoxDecoration(color: paid ? AppColors.primary.withValues(alpha: .14) : const Color(0xFFF59E0B).withValues(alpha: .14), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE5E7EB))),
              child: Icon(paid ? Iconsax.tick_circle : Iconsax.timer_1, color: AppColors.textPrimary, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary, fontSize: 13)),
                  const SizedBox(height: 8),
                  Text(date, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(hide ? '••••' : amount, style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _IconPill extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  const _IconPill({required this.icon, required this.onTap, this.size = 44});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(height: size, width: size, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE5E7EB))), child: Icon(icon, color: AppColors.textPrimary, size: 20)),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  const _PrimaryButton({required this.icon, required this.text, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.textPrimary, borderRadius: BorderRadius.circular(18)), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 18, color: Colors.white), const SizedBox(width: 8), Text(text, style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 13))])),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  const _SecondaryButton({required this.icon, required this.text, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE5E7EB))), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 18, color: AppColors.textPrimary), const SizedBox(width: 8), Text(text, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary, fontSize: 13))])),
    );
  }
}

class _GlassContainer extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsets padding;
  const _GlassContainer({required this.child, this.radius = 22, this.padding = const EdgeInsets.all(14)});
  @override
  Widget build(BuildContext context) {
    return Container(padding: padding, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .78), borderRadius: BorderRadius.circular(radius), border: Border.all(color: const Color(0xFFE5E7EB)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 26, offset: const Offset(0, 16))]), child: child);
  }
}
