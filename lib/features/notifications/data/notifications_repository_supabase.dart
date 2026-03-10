import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../domain/app_notification_item.dart';

class NotificationsRepositorySupabase {
  SupabaseClient get _client => SupabaseService.client;

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('You must be logged in.');
    }
    return userId;
  }

  Future<List<AppNotificationItem>> fetchMyNotifications({int limit = 50}) async {
    final userId = _requireUserId();
    final rows = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => AppNotificationItem.fromMap(e)).toList();
  }

  Stream<List<AppNotificationItem>> watchMyNotifications() {
    final userId = _requireUserId();
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map((e) => AppNotificationItem.fromMap(e)).toList());
  }

  Future<void> markAllAsRead() async {
    final userId = _requireUserId();
    await _client.from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('user_id', userId);
  }
}
