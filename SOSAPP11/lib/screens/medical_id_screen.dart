import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sos_app/screens/edit_medical_id_screen.dart';

class MedicalIdScreen extends StatefulWidget {
  const MedicalIdScreen({super.key});

  @override
  State<MedicalIdScreen> createState() => _MedicalIdScreenState();
}

class _MedicalIdScreenState extends State<MedicalIdScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  fb.User? get currentUser => fb.FirebaseAuth.instance.currentUser;

  late Future<Map<String, dynamic>?> _medicalFuture;

  @override
  void initState() {
    super.initState();
    _medicalFuture = _fetchMedicalInfo();
  }

  Future<Map<String, dynamic>?> _fetchMedicalInfo() async {
    final user = currentUser;

    if (user == null) return null;

    final data = await _supabase
        .from('medical_info')
        .select()
        .eq('firebase_uid', user.uid)
        .maybeSingle();

    return data;
  }

  Future<void> _refreshMedicalInfo() async {
    setState(() {
      _medicalFuture = _fetchMedicalInfo();
    });
  }

  String _value(Map<String, dynamic>? data, String key) {
    final value = data?[key]?.toString();

    if (value != null && value.trim().isNotEmpty) {
      return value.trim();
    }

    return 'Not added';
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please login first'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F7),
      appBar: AppBar(
        title: const Text(
          'Medical ID',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _refreshMedicalInfo,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _medicalFuture,
        builder: (context, snapshot) {
          final medicalInfo = snapshot.data;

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
                  'Error loading medical ID:\n${snapshot.error}',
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
            onRefresh: _refreshMedicalInfo,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 22),

                  _buildInfoCard(
                    icon: Icons.bloodtype_rounded,
                    title: 'Blood Group',
                    value: _value(medicalInfo, 'blood_group'),
                    color: Colors.red,
                  ),
                  const SizedBox(height: 14),

                  _buildInfoCard(
                    icon: Icons.warning_amber_rounded,
                    title: 'Allergies',
                    value: _value(medicalInfo, 'allergies'),
                    color: Colors.orange,
                  ),
                  const SizedBox(height: 14),

                  _buildInfoCard(
                    icon: Icons.medication_rounded,
                    title: 'Medications',
                    value: _value(medicalInfo, 'medications'),
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 14),

                  _buildInfoCard(
                    icon: Icons.health_and_safety_rounded,
                    title: 'Medical Conditions',
                    value: _value(medicalInfo, 'medical_conditions'),
                    color: Colors.purple,
                  ),
                  const SizedBox(height: 14),

                  _buildInfoCard(
                    icon: Icons.note_alt_rounded,
                    title: 'Emergency Note',
                    value: _value(medicalInfo, 'emergency_note'),
                    color: Colors.teal,
                  ),

                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const EditMedicalIdScreen(),
                          ),
                        );

                        if (result == true) {
                          await _refreshMedicalInfo();
                        } else {
                          await _refreshMedicalInfo();
                        }
                      },
                      icon: const Icon(Icons.edit_rounded),
                      label: const Text(
                        'EDIT MEDICAL ID',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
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

  Widget _buildHeader() {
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
      child: const Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white,
            child: Icon(
              Icons.medical_information_rounded,
              color: Colors.red,
              size: 32,
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Emergency Medical ID',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Helpful for ambulance, doctors and emergency responders.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: color),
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
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}