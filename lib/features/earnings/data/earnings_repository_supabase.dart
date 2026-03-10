import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';

class EarningsRepositorySupabase {
  SupabaseClient get _client => SupabaseService.client;

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('You must be logged in.');
    }
    return userId;
  }

  Future<double> fetchTotalEarnings() async {
    final userId = _requireUserId();
    final rows = await _client
        .from('service_requests')
        .select('paid_amount')
        .eq('assigned_provider_id', userId)
        .eq('status', 'completed');
    
    double total = 0;
    for (var row in (rows as List)) {
      total += (row['paid_amount'] as num?)?.toDouble() ?? 0.0;
    }
    return total;
  }

  Future<List<Map<String, dynamic>>> fetchPayoutHistory({int limit = 50}) async {
    final userId = _requireUserId();
    final rows = await _client
        .from('service_requests')
        .select('id, service_type, paid_amount, completed_at, status')
        .eq('assigned_provider_id', userId)
        .eq('status', 'completed')
        .order('completed_at', ascending: false)
        .limit(limit);
    return (rows as List).cast<Map<String, dynamic>>().map((e) => {
      'title': e['service_type'] ?? 'Service',
      'amount': '${(e['paid_amount'] as num?)?.toInt() ?? 0} XOF',
      'date': (e['completed_at'] as String?)?.split('T').first ?? '',
      'status': e['status'] ?? 'completed'
    }).toList();
  }
}
