import 'package:firebase_auth/firebase_auth.dart' as fb;

class AuthUserService {
  AuthUserService._();

  static fb.User? get currentUser => fb.FirebaseAuth.instance.currentUser;

  static String? get uid => currentUser?.uid;

  static String? get email => currentUser?.email;

  static String get displayName {
    final user = currentUser;
    final name = user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;

    final email = user?.email;
    if (email != null && email.isNotEmpty) return email.split('@').first;

    return 'User';
  }

  static String requireUid() {
    final id = uid;
    if (id == null || id.isEmpty) {
      throw Exception('User not logged in');
    }
    return id;
  }

  static Future<void> logout() async {
    await fb.FirebaseAuth.instance.signOut();
  }
}
