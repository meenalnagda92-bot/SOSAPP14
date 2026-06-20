import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sos_app/screens/contact_screen.dart';
import 'package:sos_app/screens/edit_profile_screen.dart';
import 'package:sos_app/screens/medical_id_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  fb.User? get currentUser => fb.FirebaseAuth.instance.currentUser;

  late Future<Map<String, dynamic>?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _fetchProfile();
  }

  Future<Map<String, dynamic>?> _fetchProfile() async {
    final user = currentUser;

    if (user == null) return null;

    final data = await _supabase
        .from('profiles')
        .select()
        .eq('firebase_uid', user.uid)
        .maybeSingle();

    return data;
  }

  Future<void> _refreshProfile() async {
    setState(() {
      _profileFuture = _fetchProfile();
    });
  }

  Future<void> _logout() async {
    await fb.FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  String _getFullName(Map<String, dynamic>? profile) {
    final profileName = profile?['full_name']?.toString();
    final firebaseName = currentUser?.displayName;
    final email = currentUser?.email;

    if (profileName != null && profileName.trim().isNotEmpty) {
      return profileName.trim();
    }

    if (firebaseName != null && firebaseName.trim().isNotEmpty) {
      return firebaseName.trim();
    }

    if (email != null && email.trim().isNotEmpty) {
      return email.split('@').first;
    }

    return 'User Name';
  }

  String _getUsername(Map<String, dynamic>? profile) {
    final username = profile?['username']?.toString();
    final email = currentUser?.email;

    if (username != null && username.trim().isNotEmpty) {
      return '@${username.trim()}';
    }

    if (email != null && email.trim().isNotEmpty) {
      return '@${email.split('@').first}';
    }

    return '@username';
  }

  String _getEmail() {
    return currentUser?.email ?? 'user@email.com';
  }

  String _getPhone(Map<String, dynamic>? profile) {
    final phone = profile?['phone']?.toString();

    if (phone != null && phone.trim().isNotEmpty) {
      return phone.trim();
    }

    return 'Not added';
  }

  String? _getPhotoUrl(Map<String, dynamic>? profile) {
    final profilePhoto = profile?['photo_url']?.toString();
    final firebasePhoto = currentUser?.photoURL;

    if (profilePhoto != null && profilePhoto.trim().isNotEmpty) {
      return profilePhoto.trim();
    }

    if (firebasePhoto != null && firebasePhoto.trim().isNotEmpty) {
      return firebasePhoto.trim();
    }

    return null;
  }

  void _showInfo(String title, String msg) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(msg),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Please log in first',
            style: TextStyle(fontSize: 18),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F7),
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _profileFuture,
        builder: (context, snapshot) {
          final profile = snapshot.data;

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.red),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Error loading profile:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }

          return RefreshIndicator(
            color: Colors.red,
            onRefresh: _refreshProfile,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 35),
              child: Column(
                children: [
                  _buildHeader(context, profile),

                  const SizedBox(height: 22),

                  _buildUserInfoCard(profile),

                  const SizedBox(height: 24),

                  _buildSectionTitle('Emergency Settings'),

                  _buildMenuCard(
                    children: [
                      _buildMenuItem(
                        icon: Icons.medical_services_rounded,
                        title: 'Medical Information',
                        subtitle: 'Blood group, allergies, medications',
                        color: Colors.red,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const MedicalIdScreen(),
                            ),
                          );
                        },
                      ),
                      _buildDivider(),
                      _buildMenuItem(
                        icon: Icons.contact_emergency_rounded,
                        title: 'Emergency Contacts',
                        subtitle: 'Manage your trusted contacts',
                        color: Colors.orange,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ContactScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  _buildSectionTitle('App Settings'),

                  _buildMenuCard(
                    children: [
                      _buildMenuItem(
                        icon: Icons.notifications_active_rounded,
                        title: 'Notifications',
                        subtitle: 'Emergency alert sound and vibration',
                        color: Colors.purple,
                        onTap: () {
                          _showInfo(
                            'Notifications',
                            'Emergency alerts are enabled.',
                          );
                        },
                      ),
                      _buildDivider(),
                      _buildMenuItem(
                        icon: Icons.security_rounded,
                        title: 'Privacy & Security',
                        subtitle: 'Firebase Auth + Supabase Database',
                        color: Colors.teal,
                        onTap: () {
                          _showInfo(
                            'Privacy & Security',
                            'Login is handled by Firebase Authentication. Profile, contacts and SOS data are stored in Supabase.',
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  _buildSectionTitle('Support'),

                  _buildMenuCard(
                    children: [
                      _buildMenuItem(
                        icon: Icons.help_outline_rounded,
                        title: 'Help Center',
                        subtitle: 'Contact support',
                        color: Colors.blue,
                        onTap: () {
                          _showInfo(
                            'Help Center',
                            'For help, contact support@sosapp.com',
                          );
                        },
                      ),
                      _buildDivider(),
                      _buildMenuItem(
                        icon: Icons.info_outline_rounded,
                        title: 'About SOS Shield',
                        subtitle: 'Version 1.0.0',
                        color: Colors.green,
                        onTap: () {
                          showAboutDialog(
                            context: context,
                            applicationName: 'SOS Shield',
                            applicationVersion: '1.0.0',
                            applicationIcon: const Icon(
                              Icons.shield_rounded,
                              color: Colors.red,
                              size: 42,
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text(
                        'LOG OUT',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFEBEE),
                        foregroundColor: const Color(0xFFB71C1C),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Map<String, dynamic>? profile) {
    final photoUrl = _getPhotoUrl(profile);
    final fullName = _getFullName(profile);
    final username = _getUsername(profile);
    final email = _getEmail();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFE53935),
            Color(0xFFB71C1C),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.25),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: CircleAvatar(
                  radius: 62,
                  backgroundColor: const Color(0xFFFFEBEE),
                  backgroundImage:
                  photoUrl != null ? NetworkImage(photoUrl) : null,
                  child: photoUrl == null
                      ? const Icon(
                    Icons.person_rounded,
                    color: Colors.red,
                    size: 62,
                  )
                      : null,
                ),
              ),

              GestureDetector(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const EditProfileScreen(),
                    ),
                  );

                  await _refreshProfile();
                },
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.edit_rounded,
                    color: Colors.red,
                    size: 23,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            username,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            email,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.82),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserInfoCard(Map<String, dynamic>? profile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildInfoRow(
            icon: Icons.email_outlined,
            title: 'Email',
            value: _getEmail(),
          ),

          const SizedBox(height: 14),

          _buildInfoRow(
            icon: Icons.phone_outlined,
            title: 'Phone',
            value: _getPhone(profile),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          height: 46,
          width: 46,
          decoration: BoxDecoration(
            color: const Color(0xFFFFEBEE),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: Colors.red,
          ),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(
          left: 4,
          bottom: 10,
        ),
        child: Text(
          title.toUpperCase(),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade700,
            fontSize: 13,
            letterSpacing: 1.3,
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 8,
      ),
      leading: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Icon(
          icon,
          color: color,
          size: 26,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16.5,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: Colors.grey.shade600,
          fontSize: 13.5,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 78,
      endIndent: 18,
      color: Colors.grey.shade100,
    );
  }
}