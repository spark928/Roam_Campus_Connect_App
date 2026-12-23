import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/activity.dart';

class ActivityService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Activity>> fetchActivities() async {
    final response = await _client
        .from('activities')
        .select()
        .eq('status', 'active')
        .order('starts_at');

    return (response as List).map((json) => Activity.fromJson(json)).toList();
  }

  Future<void> createActivity({
    required String type,
    required String title,
    required String description,
    required String locationName,
    required double latitude,
    required double longitude,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    await _client.from('activities').insert({
      'creator_id': user.id,
      'type': type,
      'title': title,
      'description': description,
      'location_name': locationName,
      'latitude': latitude,
      'longitude': longitude,
      'starts_at': DateTime.now()
          .add(const Duration(hours: 1))
          .toUtc()
          .toIso8601String(),
      'ends_at': DateTime.now()
          .add(const Duration(hours: 3))
          .toUtc()
          .toIso8601String(),
      'status': 'active',
    });
  }
}
