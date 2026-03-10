import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../domain/job_item.dart';

class JobRepositorySupabase {
  SupabaseClient get _client => SupabaseService.client;
  static const Set<String> _liveAssignedStatuses = {
    'assigned',
    'en_route',
    'arrived',
    'in_progress',
  };

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('You must be logged in.');
    }
    return userId;
  }

  // Pour la liste historique
  Future<List<JobItem>> fetchMyJobs({int limit = 50}) async {
    final userId = _requireUserId();
    final rows = await _client
        .from('service_requests')
        .select()
        .eq('assigned_provider_id', userId)
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => JobItem.fromMap(e)).toList();
  }

  // NOUVEAU : Pour la carte (Missions libres + les miennes) - Très robuste
  Future<List<JobItem>> fetchActiveJobs() async {
    final userId = _client.auth.currentUser?.id;
    final rows = await _client
        .from('service_requests')
        .select()
        .or('status.eq.pending,assigned_provider_id.eq.$userId')
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => JobItem.fromMap(e))
        .where(_isLiveJobForProvider)
        .toList();
  }

  // Stream pour le temps réel (quand le réseau fonctionne)
  Stream<List<JobItem>> watchAvailableJobs() {
    return _client
        .from('service_requests')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map(
          (rows) => rows
              .map((e) => JobItem.fromMap(e))
              .where(_isLiveJobForProvider)
              .toList(),
        );
  }

  Future<JobItem?> fetchJob(String jobId) async {
    try {
      final data = await _client
          .from('service_requests')
          .select()
          .eq('id', jobId)
          .maybeSingle();
      return data == null ? null : JobItem.fromMap(data);
    } catch (e) {
      return null;
    }
  }

  Stream<JobItem?> watchJob(String jobId) {
    return _client
        .from('service_requests')
        .stream(primaryKey: ['id'])
        .eq('id', jobId)
        .map((rows) => rows.isEmpty ? null : JobItem.fromMap(rows.first));
  }

  Future<void> acceptJob(String jobId) async {
    final userId = _requireUserId();
    await _client.from('service_requests').update({
      'status': 'assigned',
      'assigned_provider_id': userId,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', jobId);
  }

  Future<void> updateStatus(String jobId, String status) async {
    await _client.from('service_requests').update({
      'status': status,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', jobId);
  }

  bool _isLiveJobForProvider(JobItem job) {
    if (job.status == 'pending') return true;
    return job.assignedProviderId == _client.auth.currentUser?.id &&
        _liveAssignedStatuses.contains(job.status);
  }
}
