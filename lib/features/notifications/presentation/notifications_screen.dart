import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../data/notifications_repository_supabase.dart';
import '../domain/app_notification_item.dart';

import '../../../core/config/app_colors.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _notifRepo = NotificationsRepositorySupabase();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: StreamBuilder<List<AppNotificationItem>>(
        stream: _notifRepo.watchMyNotifications(),
        builder: (context, snapshot) {
          final items = snapshot.data ?? [];
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          return Column(
            children: [
              _buildHeader(),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final n = items[i];
                    final cfg = _notifStyle(n.type);

                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {},
                        borderRadius: BorderRadius.circular(18),
                        child: Ink(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: .03), blurRadius: 16, offset: const Offset(0, 10)),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 46, width: 46,
                                decoration: BoxDecoration(color: cfg.bg, borderRadius: BorderRadius.circular(16)),
                                child: Icon(cfg.icon, color: cfg.fg, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(child: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary))),
                                        Text(_timeAgo(n.createdAt), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary, fontSize: 12)),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(n.body, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                                    if (n.isUnread) ...[
                                      const SizedBox(height: 10),
                                      _unreadBadge(),
                                    ],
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

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(74),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE5E7EB)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .04), blurRadius: 18, offset: const Offset(0, 10))],
            ),
            child: Row(
              children: [
                _backBtn(context),
                const SizedBox(width: 10),
                const Expanded(child: Center(child: Text('Notifications', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.textPrimary)))),
                _TopIcon(
                  icon: Iconsax.tick_circle,
                  onTap: () => _notifRepo.markAllAsRead(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _backBtn(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pop(context),
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        height: 42, width: 42,
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE5E7EB))),
        child: const Icon(Iconsax.arrow_left_2, color: AppColors.textPrimary),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: _glassCard(
        child: Row(
          children: [
            Container(
              height: 46, width: 46,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .14), borderRadius: BorderRadius.circular(16)),
              child: const Icon(Iconsax.notification, color: AppColors.textPrimary, size: 20),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Notification center', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                  SizedBox(height: 4),
                  Text('Stay updated on jobs, payments, and documents.', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _unreadBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .14), borderRadius: BorderRadius.circular(999), border: Border.all(color: AppColors.primary.withValues(alpha: .35))),
      child: const Text('New', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary, fontSize: 12)),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  _NotifCfg _notifStyle(String type) {
    if (type.contains('request')) {
      return _NotifCfg(icon: Iconsax.truck_fast, bg: AppColors.primary.withValues(alpha: .16), fg: AppColors.textPrimary);
    }
    if (type.contains('cancel')) {
      return _NotifCfg(icon: Iconsax.close_circle, bg: AppColors.danger.withValues(alpha: .12), fg: AppColors.danger);
    }
    return _NotifCfg(icon: Iconsax.notification, bg: AppColors.background, fg: AppColors.textPrimary);
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFE5E7EB)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 22, offset: const Offset(0, 14))]),
      child: child,
    );
  }
}

class _TopIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _TopIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 42, width: 42,
          decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE5E7EB))),
          child: Icon(icon, color: AppColors.textPrimary, size: 20),
        ),
      ),
    );
  }
}

class _NotifCfg {
  final IconData icon;
  final Color bg;
  final Color fg;
  const _NotifCfg({required this.icon, required this.bg, required this.fg});
}
