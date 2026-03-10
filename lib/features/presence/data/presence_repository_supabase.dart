import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';

class PresenceRepositorySupabase {
  SupabaseClient get _client => SupabaseService.client;
  String? _cachedDisplayName;

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('You must be logged in.');
    }
    return userId;
  }

  Future<void> updatePresence({
    required double lat,
    required double lng,
    required bool isAvailable,
    String? displayName,
  }) async {
    final userId = _requireUserId();

    // Si le nom n'est pas fourni et pas en cache, on va le chercher une fois
    if (displayName == null && _cachedDisplayName == null) {
      final profile = await _client
          .from('profiles')
          .select('full_name')
          .eq('id', userId)
          .maybeSingle();
      _cachedDisplayName = profile?['full_name'] as String? ?? 'Provider';
    }

    final data = {
      'provider_id': userId,
      'lat': lat,
      'lng': lng,
      'is_available': isAvailable,
      'display_name': displayName ?? _cachedDisplayName ?? 'Provider',
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    await _client.from('provider_presence').upsert(data);
  }

  Future<void> setOffline() async {
    final userId = _requireUserId();
    await _client.from('provider_presence').update({
      'is_available': false,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('provider_id', userId);
  }
}
