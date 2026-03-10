import 'package:flutter/material.dart';

import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';

import '../../features/home/presentation/home_map_screen.dart';

import '../../features/jobs/presentation/job_detail_screen.dart';
import '../../features/jobs/presentation/pickup_screen.dart';
import '../../features/jobs/presentation/in_progress_screen.dart';
import '../../features/jobs/presentation/job_completion_screen.dart';
import '../../features/jobs/presentation/job_history_screen.dart';
import '../../features/jobs/presentation/job_history_detail_screen.dart';

import '../../features/earnings/presentation/earnings_dashboard_screen.dart';

import '../../features/profile/presentation/my_profile_screen.dart';
import '../../features/profile/presentation/my_tow_truck_screen.dart';

import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';

import '../../features/support/presentation/help_center_screen.dart';
import '../../features/support/presentation/contact_support_screen.dart';
import '../../features/legal/presentation/legal_screen.dart';

import '../../features/chat/presentation/chat_screen.dart';

import 'app_routes.dart';

class AppPages {
  AppPages._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return _page(const SplashScreen());

      case AppRoutes.login:
        return _page(const LoginScreen());

      case AppRoutes.forgotPassword:
        return _page(const ForgotPasswordScreen());

      case AppRoutes.home:
        return _page(const HomeMapScreen());

      case AppRoutes.jobDetail:
        return _page(const JobDetailScreen());

      case AppRoutes.pickup:
        return _page(const PickupScreen());

      case AppRoutes.inProgress:
        return _page(const InProgressScreen());

      case AppRoutes.jobComplete:
        final args = settings.arguments;
        String? jobId;
        if (args is Map<String, dynamic>) {
          final raw = args['jobId'];
          if (raw is String && raw.isNotEmpty) jobId = raw;
        }
        return _page(JobCompletionScreen(jobId: jobId));

      case AppRoutes.jobHistory:
        return _page(const JobHistoryScreen());

      case AppRoutes.jobHistoryDetail:
        return _page(const JobHistoryDetailScreen());

      case AppRoutes.earnings:
        return _page(const EarningsDashboardScreen());

      case AppRoutes.profile:
        return _page(const MyProfileScreen());

      case AppRoutes.towTruck:
        return _page(const MyTowTruckScreen());

      case AppRoutes.notifications:
        return _page(const NotificationsScreen());

      case AppRoutes.settings:
        return _page(const SettingsScreen());

      case AppRoutes.helpCenter:
        return _page(const HelpCenterScreen());

      case AppRoutes.contactSupport:
        return _page(const ContactSupportScreen());

      case AppRoutes.legal:
        return _page(const LegalScreen());

      case AppRoutes.chat:
        return _page(const ChatScreen());

      default:
        return _page(_UnknownRoute(name: settings.name));
    }
  }

  static MaterialPageRoute _page(Widget child) {
    return MaterialPageRoute(builder: (_) => child);
  }
}

class _UnknownRoute extends StatelessWidget {
  final String? name;
  const _UnknownRoute({this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text('Route inconnue: ${name ?? "null"}'),
      ),
    );
  }
}
