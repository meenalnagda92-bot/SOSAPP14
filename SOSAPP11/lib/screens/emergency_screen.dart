import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final MapController _mapController = MapController();

  final TextEditingController _messageController = TextEditingController(
    text: 'I am in an emergency. Please help me immediately.',
  );

  final List<String> _emergencyTypes = const [
    'Police Help',
    'Medical Emergency',
    'Fire Emergency',
    'Accident',
    'Women Safety',
    'I am in Danger',
    'Other Emergency',
  ];

  bool _isLoading = true;
  bool _isSharing = false;
  Position? _currentPosition;
  String _selectedType = 'I am in Danger';

  fb.User? get _user => fb.FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoading = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location services are disabled.')),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permissions are denied.')),
            );
          }
          setState(() => _isLoading = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location permissions are permanently denied.'),
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
        _isLoading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          _mapController.move(
            LatLng(position.latitude, position.longitude),
            15,
          );
        } catch (_) {}
      });
    } catch (e) {
      debugPrint('Location error: $e');

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Location error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  String _userName() {
    final user = _user;
    final name = user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final email = user?.email;
    if (email != null && email.isNotEmpty) return email.split('@').first;
    return 'User';
  }

  String _cleanPhone(String phone) {
    return phone.replaceAll(RegExp(r'[^0-9+]'), '');
  }

  String _phoneForWhatsapp(String phone) {
    final cleaned = _cleanPhone(phone).replaceAll('+', '');
    if (cleaned.length == 10) return '91$cleaned';
    return cleaned;
  }

  Future<Map<String, dynamic>?> _fetchProfile(String uid) async {
    return await _supabase
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
  }

  Future<Map<String, dynamic>?> _fetchMedicalInfo(String uid) async {
    return await _supabase
        .from('medical_info')
        .select()
        .eq('user_id', uid)
        .maybeSingle();
  }

  Future<List<Map<String, dynamic>>> _fetchContacts(String uid) async {
    final data = await _supabase
        .from('emergency_contacts')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  String _medicalLine(Map<String, dynamic>? medicalInfo) {
    if (medicalInfo == null) return 'Medical ID: Not added';

    final blood = medicalInfo['blood_type']?.toString().trim();
    final allergies = medicalInfo['allergies'];
    final conditions = medicalInfo['conditions'];
    final medications = medicalInfo['medications']?.toString().trim();

    final parts = <String>[];
    if (blood != null && blood.isNotEmpty) parts.add('Blood Group: $blood');
    if (conditions is List && conditions.isNotEmpty) {
      parts.add('Conditions: ${conditions.join(', ')}');
    }
    if (allergies is List && allergies.isNotEmpty) {
      parts.add('Allergies: ${allergies.join(', ')}');
    }
    if (medications != null && medications.isNotEmpty) {
      parts.add('Medications: $medications');
    }

    return parts.isEmpty ? 'Medical ID: Not added' : parts.join('\n');
  }

  String _buildShareMessage({
    required String mapUrl,
    Map<String, dynamic>? profile,
    Map<String, dynamic>? medicalInfo,
  }) {
    final extraMessage = _messageController.text.trim().isEmpty
        ? 'I am in an emergency. Please help me immediately.'
        : _messageController.text.trim();

    final phone = profile?['phone']?.toString().trim();

    return '''🚨 EMERGENCY SOS ALERT 🚨

${_userName()} needs help.

Emergency Type: $_selectedType
Message: $extraMessage

Live Location:
$mapUrl

Latitude: ${_currentPosition!.latitude}
Longitude: ${_currentPosition!.longitude}
${phone != null && phone.isNotEmpty ? '\nPhone: $phone' : ''}

${_medicalLine(medicalInfo)}

Please contact immediately.''';
  }

  Future<void> _saveEmergencyToSupabase({
    required String uid,
    required String message,
    required String mapUrl,
  }) async {
    if (_currentPosition == null) return;

    await _supabase.from('emergency_alerts').insert({
      'user_id': uid,
      'user_email': _user?.email,
      'emergency_type': _selectedType,
      'message': message,
      'latitude': _currentPosition!.latitude,
      'longitude': _currentPosition!.longitude,
      'map_url': mapUrl,
      'status': 'shared',
    });
  }

  Future<void> _launchSms(String phone, String message) async {
    final cleaned = _cleanPhone(phone);
    final uri = Uri.parse('sms:$cleaned?body=${Uri.encodeComponent(message)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _launchWhatsapp(String phone, String message) async {
    final cleaned = _phoneForWhatsapp(phone);
    final uri = Uri.parse('https://wa.me/$cleaned?text=${Uri.encodeComponent(message)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _launchCall(String number) async {
    final uri = Uri(scheme: 'tel', path: number);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _shareEmergency() async {
    if (_isSharing) return;

    final user = _user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login first')),
      );
      return;
    }

    setState(() => _isSharing = true);

    try {
      if (_currentPosition == null) await _getCurrentLocation();

      if (_currentPosition == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not get location. Please try again.')),
          );
        }
        return;
      }

      final latitude = _currentPosition!.latitude;
      final longitude = _currentPosition!.longitude;
      final googleMapsUrl = 'https://maps.google.com/?q=$latitude,$longitude';

      final profile = await _fetchProfile(user.uid);
      final medicalInfo = await _fetchMedicalInfo(user.uid);
      final contacts = await _fetchContacts(user.uid);

      final shareMessage = _buildShareMessage(
        mapUrl: googleMapsUrl,
        profile: profile,
        medicalInfo: medicalInfo,
      );

      try {
        await _saveEmergencyToSupabase(
          uid: user.uid,
          message: shareMessage,
          mapUrl: googleMapsUrl,
        );
      } catch (e) {
        debugPrint('Supabase emergency save error: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Alert created, but backend save failed: $e'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }

      if (!mounted) return;
      _showContactShareSheet(contacts, shareMessage);
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _showContactShareSheet(
    List<Map<String, dynamic>> contacts,
    String message,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Send SOS Alert',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  contacts.isEmpty
                      ? 'No emergency contacts found. Use share option or add contacts first.'
                      : 'Choose SMS or WhatsApp for each emergency contact.',
                ),
                const SizedBox(height: 16),
                if (contacts.isNotEmpty)
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: contacts.length,
                      itemBuilder: (context, index) {
                        final contact = contacts[index];
                        final name = contact['name']?.toString() ?? 'Contact';
                        final phone = contact['phone']?.toString() ?? '';
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.red.shade50,
                              child: Text(
                                name.isNotEmpty ? name[0].toUpperCase() : '?',
                                style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(phone),
                            trailing: Wrap(
                              spacing: 6,
                              children: [
                                IconButton(
                                  tooltip: 'SMS',
                                  icon: const Icon(Icons.sms_rounded, color: Colors.blue),
                                  onPressed: phone.isEmpty ? null : () => _launchSms(phone, message),
                                ),
                                IconButton(
                                  tooltip: 'WhatsApp',
                                  icon: const Icon(Icons.chat_rounded, color: Colors.green),
                                  onPressed: phone.isEmpty ? null : () => _launchWhatsapp(phone, message),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Share.share(message),
                    icon: const Icon(Icons.share),
                    label: const Text('SHARE WITH OTHER APPS'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final initialCenter = _currentPosition != null
        ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
        : const LatLng(20.5937, 78.9629);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Details'),
        backgroundColor: Colors.redAccent,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.warning_rounded, size: 60, color: Colors.redAccent),
              const SizedBox(height: 10),
              Text(
                'Emergency Status',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              _buildEmergencyTypeSelector(),
              const SizedBox(height: 20),
              _buildMapCard(initialCenter),
              const SizedBox(height: 20),
              _buildLocationCard(),
              const SizedBox(height: 20),
              TextField(
                controller: _messageController,
                decoration: const InputDecoration(
                  labelText: 'Emergency Message',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 20),
              _buildCallButtons(),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _isSharing ? null : _shareEmergency,
                icon: _isSharing
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, color: Colors.white),
                label: Text(
                  _isSharing ? 'PREPARING SOS...' : 'SEND SOS TO CONTACTS',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Android privacy rules require you to confirm SMS/WhatsApp sending. The app opens the message with SOS details pre-filled.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencyTypeSelector() {
    return Card(
      elevation: 0,
      color: Colors.red.shade50,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Emergency Type',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _emergencyTypes.map((type) {
                final selected = _selectedType == type;
                return ChoiceChip(
                  label: Text(type),
                  selected: selected,
                  selectedColor: Colors.red.shade700,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.red.shade800,
                    fontWeight: FontWeight.bold,
                  ),
                  onSelected: (_) => setState(() => _selectedType = type),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapCard(LatLng initialCenter) {
    return Container(
      height: 210,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(initialCenter: initialCenter, initialZoom: 15),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.sosapp.app',
                ),
                if (_currentPosition != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(
                          _currentPosition!.latitude,
                          _currentPosition!.longitude,
                        ),
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 34,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            if (_isLoading)
              Container(
                color: Colors.white.withOpacity(0.6),
                child: const Center(child: CircularProgressIndicator()),
              ),
            Positioned(
              top: 10,
              right: 10,
              child: FloatingActionButton.small(
                onPressed: _isLoading ? null : _getCurrentLocation,
                child: const Icon(Icons.my_location),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationCard() {
    return Card(
      elevation: 0,
      color: Colors.grey.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text(
              'Your Current Location',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 10),
            if (_currentPosition != null)
              Column(
                children: [
                  Text('Latitude: ${_currentPosition!.latitude.toStringAsFixed(6)}'),
                  Text('Longitude: ${_currentPosition!.longitude.toStringAsFixed(6)}'),
                ],
              )
            else if (!_isLoading)
              const Text('Location not available')
            else
              const Text('Fetching...'),
          ],
        ),
      ),
    );
  }

  Widget _buildCallButtons() {
    final items = [
      ('Police', '100', Icons.local_police_rounded),
      ('Ambulance', '108', Icons.medical_services_rounded),
      ('Fire', '101', Icons.local_fire_department_rounded),
      ('Emergency', '112', Icons.sos_rounded),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 2.6,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return OutlinedButton.icon(
          onPressed: () => _launchCall(item.$2),
          icon: Icon(item.$3, color: Colors.red.shade700),
          label: Text('${item.$1}\n${item.$2}', textAlign: TextAlign.center),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red.shade800,
            side: BorderSide(color: Colors.red.shade200),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        );
      },
    );
  }
}
