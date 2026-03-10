import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

class ProviderAppAuthResult {
  const ProviderAppAuthResult({
    required this.allowed,
    this.message,
    this.isFirstLogin = false,
    this.companyCode,
  });

  final bool allowed;
  final String? message;
  final bool isFirstLogin;
  final String? companyCode;
}

class AppAuthGuardService {
  SupabaseClient get _client => SupabaseService.client;

  Future<ProviderAppAuthResult> validateProviderAppAccess() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const ProviderAppAuthResult(allowed: false);
    }

    final isAdminJwt = user.appMetadata['role'] == 'admin';
    final hasAdminGrant = await _hasActiveAdminGrant(user.id);
    if (isAdminJwt || hasAdminGrant) {
      return const ProviderAppAuthResult(
        allowed: false,
        message: 'Compte admin reserve au portail Admin.',
      );
    }

    final profile = await _fetchProfile(user.id);
    final tenant = profile?['tenants'];
    final tenantType = tenant is Map<String, dynamic>
        ? tenant['type']?.toString()
        : null;
    final companyCode = tenant is Map<String, dynamic>
        ? tenant['code']?.toString()
        : null;
    final isFirstLogin = profile?['is_first_login'] as bool? ?? false;

    if (tenantType == null) {
      return const ProviderAppAuthResult(
        allowed: false,
        message: 'Aucun garage lie a ce compte. Contactez l admin.',
      );
    }

    if (tenantType != 'sp') {
      return ProviderAppAuthResult(
        allowed: false,
        message: tenantType == 'fleet_manager'
            ? 'Compte flotte non autorise dans UPTIME SP.'
            : 'Compte client non autorise dans UPTIME SP.',
      );
    }

    if (companyCode == null || companyCode.trim().isEmpty) {
      return const ProviderAppAuthResult(
        allowed: false,
        message: 'Code entreprise introuvable pour ce garage.',
      );
    }

    return ProviderAppAuthResult(
      allowed: true,
      isFirstLogin: isFirstLogin,
      companyCode: companyCode,
    );
  }

  Future<bool> _hasActiveAdminGrant(String userId) async {
    try {
      final data = await _client
          .from('admin_users')
          .select('user_id')
          .eq('user_id', userId)
          .isFilter('revoked_at', null)
          .maybeSingle();
      return data?['user_id'] == userId;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> _fetchProfile(String userId) async {
    try {
      final data = await _client
          .from('profiles')
          .select('is_first_login, tenant_id, tenants(code, type)')
          .eq('id', userId)
          .maybeSingle();
      return data;
    } catch (_) {
      return null;
    }
  }
}
