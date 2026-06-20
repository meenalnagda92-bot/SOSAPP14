import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:supabase_flutter/supabase_flutter.dart';

class ContactService {
  ContactService._();

  static final SupabaseClient _client = Supabase.instance.client;

  static String get _userId {
    final user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('User not logged in');
    }
    return user.uid;
  }

  static Future<List<Map<String, dynamic>>> getContacts() async {
    final data = await _client
        .from('emergency_contacts')
        .select()
        .eq('user_id', _userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(data);
  }

  static Future<void> addContact({
    required String name,
    required String phone,
    required String relation,
    bool isPrimary = false,
  }) async {
    await _client.from('emergency_contacts').insert({
      'user_id': _userId,
      'name': name.trim(),
      'phone': phone.trim(),
      'relation': relation.trim(),
      'is_primary': isPrimary,
    });
  }

  static Future<void> updateContact({
    required String id,
    required String name,
    required String phone,
    required String relation,
    required bool isPrimary,
  }) async {
    await _client
        .from('emergency_contacts')
        .update({
      'name': name.trim(),
      'phone': phone.trim(),
      'relation': relation.trim(),
      'is_primary': isPrimary,
    })
        .eq('id', id)
        .eq('user_id', _userId);
  }

  static Future<void> deleteContact(String id) async {
    await _client
        .from('emergency_contacts')
        .delete()
        .eq('id', id)
        .eq('user_id', _userId);
  }
}