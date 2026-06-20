import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  fb.User? get currentUser => fb.FirebaseAuth.instance.currentUser;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  XFile? _pickedImage;
  Uint8List? _pickedImageBytes;
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = currentUser;

    if (user == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('firebase_uid', user.uid)
          .maybeSingle();

      if (data != null) {
        _nameController.text =
            (data['full_name'] ?? user.displayName ?? '').toString();

        _usernameController.text =
            (data['username'] ?? user.email?.split('@').first ?? 'user')
                .toString();

        _phoneController.text = (data['phone'] ?? '').toString();
        _photoUrl = data['photo_url']?.toString() ?? user.photoURL;
      } else {
        _nameController.text = user.displayName ?? '';
        _usernameController.text = user.email?.split('@').first ?? 'user';
        _phoneController.text = '';
        _photoUrl = user.photoURL;
      }
    } catch (e) {
      _showSnack('Profile load error: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();

    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 800,
      maxHeight: 800,
    );

    if (image == null) return;

    final bytes = await image.readAsBytes();

    setState(() {
      _pickedImage = image;
      _pickedImageBytes = bytes;
    });
  }

  String _getExtension(String fileName) {
    final parts = fileName.split('.');

    if (parts.length < 2) return 'jpg';

    final ext = parts.last.toLowerCase();

    if (ext == 'png' || ext == 'jpg' || ext == 'jpeg' || ext == 'webp') {
      return ext;
    }

    return 'jpg';
  }

  String _getContentType(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  Future<String?> _uploadProfileImage() async {
    final user = currentUser;

    if (user == null) return _photoUrl;

    if (_pickedImage == null || _pickedImageBytes == null) {
      return _photoUrl;
    }

    final ext = _getExtension(_pickedImage!.name);

    final filePath =
        '${user.uid}/profile_${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _supabase.storage.from('profile_images').uploadBinary(
      filePath,
      _pickedImageBytes!,
      fileOptions: FileOptions(
        upsert: true,
        contentType: _getContentType(ext),
      ),
    );

    final publicUrl =
    _supabase.storage.from('profile_images').getPublicUrl(filePath);

    return publicUrl;
  }

  Future<void> _saveProfile() async {
    final user = currentUser;

    if (user == null) {
      _showSnack('Please login first', isError: true);
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);

    try {
      final fullName = _nameController.text.trim();
      final username = _usernameController.text.trim();
      final phone = _phoneController.text.trim();

      final uploadedPhotoUrl = await _uploadProfileImage();

      await _supabase.from('profiles').upsert(
        {
          'firebase_uid': user.uid,
          'full_name': fullName,
          'username': username,
          'email': user.email,
          'phone': phone,
          'photo_url': uploadedPhotoUrl,
          'updated_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'firebase_uid',
      );

      await user.updateDisplayName(fullName);

      if (uploadedPhotoUrl != null && uploadedPhotoUrl.trim().isNotEmpty) {
        await user.updatePhotoURL(uploadedPhotoUrl);
      }

      await user.reload();

      if (!mounted) return;

      _showSnack('Profile updated successfully');
      Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      _showSnack(e.message, isError: true);
    } on StorageException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (e) {
      _showSnack('Error: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  ImageProvider? _getImageProvider() {
    if (_pickedImageBytes != null) {
      return MemoryImage(_pickedImageBytes!);
    }

    if (_photoUrl != null && _photoUrl!.trim().isNotEmpty) {
      return NetworkImage(_photoUrl!);
    }

    return null;
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageProvider = _getImageProvider();

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F7),
      appBar: AppBar(
        title: const Text(
          'Edit Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(color: Colors.red),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 20),

              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 62,
                    backgroundColor: const Color(0xFFFFEBEE),
                    backgroundImage: imageProvider,
                    child: imageProvider == null
                        ? const Icon(
                      Icons.person,
                      size: 60,
                      color: Colors.red,
                    )
                        : null,
                  ),
                  GestureDetector(
                    onTap: _isSaving ? null : _pickImage,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 3,
                        ),
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              TextButton.icon(
                onPressed: _isSaving ? null : _pickImage,
                icon: const Icon(Icons.image_outlined),
                label: const Text('Change Profile Picture'),
              ),

              const SizedBox(height: 22),

              _buildTextField(
                controller: _nameController,
                label: 'Full Name',
                icon: Icons.person_outline,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Full name is required';
                  }

                  if (value.trim().length < 3) {
                    return 'Name must be at least 3 characters';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              _buildTextField(
                controller: _usernameController,
                label: 'Username',
                icon: Icons.alternate_email,
                validator: (value) {
                  final username = value?.trim() ?? '';

                  if (username.isEmpty) {
                    return 'Username is required';
                  }

                  if (username.length < 3) {
                    return 'Username must be at least 3 characters';
                  }

                  if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(username)) {
                    return 'Only letters, numbers and underscore allowed';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              _buildTextField(
                controller: _phoneController,
                label: 'Phone Number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  final phone = value?.trim() ?? '';

                  if (phone.isEmpty) return null;

                  if (phone.length < 10) {
                    return 'Enter valid phone number';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'SAVE CHANGES',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.red),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
      ),
    );
  }
}