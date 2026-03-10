import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/supabase_service.dart';

class TrackingRepositorySupabase {
  SupabaseClient get _client => SupabaseService.client;

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('You must be logged in.');
    }
    return userId;
  }

  Future<void> pushProviderLocation({
    required String requestId,
    required double lat,
    required double lng,
    double? heading,
    double? speed,
  }) async {
    final providerId = _requireUserId();

    await _client.from('provider_locations').insert({
      'request_id': requestId,
      'provider_id': providerId,
      'lat': lat,
      'lng': lng,
      'heading': heading,
      'speed': speed,
    });
  }
}
