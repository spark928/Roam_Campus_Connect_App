import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final client = Supabase.instance.client;

  static Future<void> testConnection() async {
    try {
      final response = await client.from('campuses').select('id, name');

      print('Supabase Connected!');
      print(response);
    } catch (e) {
      print('Supabase Error: $e');
    }
  }

  static Future<void> testActivities() async {
    try {
      final response = await Supabase.instance.client
          .from('activities')
          .select()
          .eq('status', 'active');

      print('ACTIVITIES FETCHED: ${response.length}');
      print(response);
    } catch (e) {
      print('ACTIVITY FETCH ERROR: $e');
    }
  }
}
