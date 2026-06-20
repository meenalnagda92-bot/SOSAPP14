import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sos_app/screens/contact_screen.dart';
import 'package:sos_app/screens/emergency_screen.dart';
import 'package:sos_app/screens/helpline_screen.dart';
import 'package:sos_app/screens/map_screen.dart';
import 'package:sos_app/screens/profile_screen.dart';
import 'package:sos_app/screens/saftey_timescreen.dart';
import 'package:sos_app/screens/safety_tips_screen.dart';
import 'package:sos_app/screens/siren_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  fb.User? get user => fb.FirebaseAuth.instance.currentUser;

  Map<String, dynamic>? _profile;
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final currentUser = user;

    if (currentUser == null) {
      if (mounted) {
        setState(() => _isLoadingProfile = false);
      }
      return;
    }

    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('firebase_uid', currentUser.uid)
          .maybeSingle();

      if (mounted) {
        setState(() {
          _profile = data;
          _isLoadingProfile = false;
        });
      }
    } catch (e) {
      debugPrint('Home profile load error: $e');

      if (mounted) {
        setState(() => _isLoadingProfile = false);
      }
    }
  }

  Future<void> _refreshHome() async {
    setState(() => _isLoadingProfile = true);
    await fb.FirebaseAuth.instance.currentUser?.reload();
    await _loadProfile();
  }

  String getUserName() {
    final currentUser = user;

    final supabaseName = _profile?['full_name']?.toString().trim();
    if (supabaseName != null && supabaseName.isNotEmpty) {
      return supabaseName;
    }

    final firebaseName = currentUser?.displayName?.trim();
    if (firebaseName != null && firebaseName.isNotEmpty) {
      return firebaseName;
    }

    final email = currentUser?.email;
    if (email != null && email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'User';
  }

  String? getUserPhotoUrl() {
    final supabasePhoto = _profile?['photo_url']?.toString().trim();
    if (supabasePhoto != null && supabasePhoto.isNotEmpty) {
      return supabasePhoto;
    }

    final firebasePhoto = user?.photoURL?.trim();
    if (firebasePhoto != null && firebasePhoto.isNotEmpty) {
      return firebasePhoto;
    }

    return null;
  }

  Future<void> _logout() async {
    await fb.FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final photoUrl = getUserPhotoUrl();

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFFFFF7F7),
      appBar: AppBar(
        toolbarHeight: 82,
        backgroundColor: isDark ? Colors.black : const Color(0xFFFFF7F7),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome back,',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? Colors.white70 : Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _isLoadingProfile ? 'Loading...' : getUserName(),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProfileScreen(),
                  ),
                );

                await _refreshHome();
              },
              child: CircleAvatar(
                radius: 25,
                backgroundColor: Colors.red.shade50,
                backgroundImage:
                photoUrl != null ? NetworkImage(photoUrl) : null,
                child: photoUrl == null
                    ? const Icon(
                  Icons.person_rounded,
                  color: Colors.red,
                  size: 28,
                )
                    : null,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshHome,
        color: Colors.red,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 30),
          child: Column(
            children: [
              const SizedBox(height: 10),
              _buildStatusCard(context),
              const SizedBox(height: 22),
              _buildEmergencyTypePreview(context),
              const SizedBox(height: 24),
              _buildQuickActions(context),
              const SizedBox(height: 30),
              _buildSOSSection(context),
              const SizedBox(height: 50),
              _buildToolsSection(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencyTypePreview(BuildContext context) {
    final items = [
      {
        'title': 'Police',
        'icon': Icons.local_police_rounded,
      },
      {
        'title': 'Medical',
        'icon': Icons.medical_services_rounded,
      },
      {
        'title': 'Fire',
        'icon': Icons.local_fire_department_rounded,
      },
      {
        'title': 'Danger',
        'icon': Icons.warning_amber_rounded,
      },
    ];

    return SizedBox(
      height: 92,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = items[index];

          return Container(
            width: 122,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.red.withOpacity(0.12)),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  item['icon'] as IconData,
                  color: Colors.red.shade700,
                  size: 29,
                ),
                const SizedBox(height: 8),
                Text(
                  item['title'].toString(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _buildActionChip(
              context,
              'Siren Alarm',
              Icons.campaign_rounded,
              Colors.red.shade700,
              const SirenScreen(),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildActionChip(
              context,
              'Safety Tips',
              Icons.lightbulb_outline_rounded,
              Colors.amber.shade800,
              const SafetyTipsScreen(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionChip(
      BuildContext context,
      String label,
      IconData icon,
      Color color,
      Widget screen,
      ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => screen),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey.shade900 : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isDark ? Colors.white : Colors.black,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.red.shade800, Colors.red.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(Icons.shield_rounded, color: Colors.red),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SOS Shield is ready',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Send live location and emergency details instantly.',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSOSSection(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              _buildRipple(320, 0.05),
              _buildRipple(260, 0.10),
              _buildRipple(200, 0.15),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const EmergencyScreen(),
                    ),
                  );
                },
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.red.shade900, Colors.redAccent],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.redAccent.withOpacity(0.5),
                        spreadRadius: 10,
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.white,
                        size: 50,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'SOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Text(
            'Tap for emergency assistance',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRipple(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.red.withOpacity(opacity),
      ),
    );
  }

  Widget _buildToolsSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SAFETY TOOLS',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 20),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 20,
            crossAxisSpacing: 20,
            childAspectRatio: 1.4,
            children: [
              _buildToolCard(
                context,
                'Map View',
                Icons.map_rounded,
                Colors.blue,
                const MapScreen(),
              ),
              _buildToolCard(
                context,
                'Contacts',
                Icons.people_alt_rounded,
                Colors.orange,
                const ContactScreen(),
              ),
              _buildToolCard(
                context,
                'Helplines',
                Icons.phone_in_talk_rounded,
                Colors.green,
                const HelplineScreen(),
              ),
              _buildToolCard(
                context,
                'Safety Timer',
                Icons.timer_rounded,
                Colors.purple,
                const SafetyTimerScreen(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToolCard(
      BuildContext context,
      String title,
      IconData icon,
      Color color,
      Widget screen,
      ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => screen),
        );
      },
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 40),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.white : color.darken(0.2),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension ColorUtils on Color {
  Color darken([double amount = .1]) {
    assert(amount >= 0 && amount <= 1);

    final hsl = HSLColor.fromColor(this);
    final hslDark = hsl.withLightness(
      (hsl.lightness - amount).clamp(0.0, 1.0),
    );

    return hslDark.toColor();
  }
}