import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:supabase_flutter/supabase_flutter.dart';

class HelplineService {
  HelplineService._();

  static final SupabaseClient _client = Supabase.instance.client;

  static String get _userId {
    final user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('User not logged in');
    }
    return user.uid;
  }

  static Future<List<Map<String, dynamic>>> getHelplines() async {
    final data = await _client
        .from('helpline_numbers')
        .select()
        .or('is_default.eq.true,user_id.eq.$_userId')
        .order('is_default', ascending: false)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(data);
  }

  static Future<void> addHelpline({
    required String title,
    required String phone,
    required String category,
    required String description,
  }) async {
    await _client.from('helpline_numbers').insert({
      'user_id': _userId,
      'title': title.trim(),
      'phone': phone.trim(),
      'category': category.trim(),
      'description': description.trim(),
      'is_default': false,
    });
  }

  static Future<void> updateHelpline({
    required String id,
    required String title,
    required String phone,
    required String category,
    required String description,
  }) async {
    await _client
        .from('helpline_numbers')
        .update({
      'title': title.trim(),
      'phone': phone.trim(),
      'category': category.trim(),
      'description': description.trim(),
    })
        .eq('id', id)
        .eq('user_id', _userId);
  }

  static Future<void> deleteHelpline(String id) async {
    await _client
        .from('helpline_numbers')
        .delete()
        .eq('id', id)
        .eq('user_id', _userId);
  }
}