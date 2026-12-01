import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/cloudinary_image_uploader.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass_alert.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/glass_pill_button.dart';
import '../../../core/widgets/sky_mesh_background.dart';
import '../../auth/data/firebase_auth_repository.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.name,
    required this.email,
    required this.photoUrl,
    required this.address,
  });

  final String name;
  final String email;
  final String photoUrl;
  final String address;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _picker = ImagePicker();
  Uint8List? _photoBytes;
  String? _photoFilename;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.name;
    _emailController.text = widget.email;
    _addressController.text = widget.address;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoFilename = file.name;
      });
    } catch (error) {
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: 'Foto tidak dapat dipilih',
        message: '$error',
        type: GlassAlertType.error,
      );
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final user = FirebaseAuthRepository.instance.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      var photoUrl = widget.photoUrl;
      if (_photoBytes != null) {
        photoUrl = await CloudinaryImageUploader.instance.uploadBytes(
          _photoBytes!,
          _photoFilename ?? 'prelovia-profile.jpg',
        );
      }
      final emailChanged = _emailController.text.trim() != (user.email ?? '');
      await FirebaseAuthRepository.instance.updateProfile(
        name: _nameController.text,
        email: _emailController.text,
        photoUrl: photoUrl,
        address: _addressController.text,
      );
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: 'Profil diperbarui',
        message: emailChanged
            ? 'Perubahan tersimpan. Buka tautan verifikasi yang dikirim ke email baru.'
            : 'Nama, foto, dan alamat pengiriman berhasil diperbarui.',
        type: GlassAlertType.success,
      );
      Navigator.of(context).pop();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      if (error.code == 'requires-recent-login') {
        GlassAlert.show(
          context,
          title: 'Login ulang diperlukan',
          message:
              'Demi keamanan, keluar lalu login kembali sebelum mengganti email.',
          type: GlassAlertType.warning,
        );
      } else {
        GlassAlert.show(
          context,
          title: 'Profil gagal diperbarui',
          message: error.message ?? error.code,
          type: GlassAlertType.error,
        );
      }
    } catch (error) {
      if (!mounted) return;
      GlassAlert.show(
        context,
        title: 'Profil gagal diperbarui',
        message: '$error',
        type: GlassAlertType.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Edit Profil'),
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.text,
    ),
    extendBodyBehindAppBar: true,
    body: SkyMeshBackground(
      child: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 84, 20, 28),
            children: [
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 54,
                      backgroundColor: AppColors.primarySoft,
                      backgroundImage: _photoBytes != null
                          ? MemoryImage(_photoBytes!)
                          : (widget.photoUrl.isEmpty
                                ? null
                                : NetworkImage(widget.photoUrl)
                                      as ImageProvider),
                      child: _photoBytes == null && widget.photoUrl.isEmpty
                          ? const Icon(
                              Icons.person_rounded,
                              size: 48,
                              color: AppColors.primaryStrong,
                            )
                          : null,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Material(
                        color: AppColors.primaryStrong,
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Pilih foto profil',
                          onPressed: _saving ? null : _pickPhoto,
                          icon: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              GlassContainer(
                padding: const EdgeInsets.all(18),
                borderRadius: 18,
                child: Column(
                  children: [
                    _field(
                      controller: _nameController,
                      label: 'Username / Nama Tampilan',
                      icon: Icons.person_outline_rounded,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nama tidak boleh kosong.'
                          : null,
                    ),
                    const SizedBox(height: 13),
                    _field(
                      controller: _emailController,
                      label: 'Email',
                      icon: Icons.alternate_email_rounded,
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                    ),
                    const SizedBox(height: 13),
                    _field(
                      controller: _addressController,
                      label: 'Alamat Pengiriman',
                      icon: Icons.location_on_outlined,
                      maxLines: 3,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Alamat pengiriman tidak boleh kosong.'
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              GlassPillButton(
                label: 'Simpan Perubahan',
                isLoading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    validator: validator,
    keyboardType: keyboardType,
    maxLines: maxLines,
    style: const TextStyle(color: AppColors.text),
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.primaryStrong),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.88),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
  );

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email wajib diisi.';
    final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    return emailPattern.hasMatch(value.trim())
        ? null
        : 'Format email tidak valid.';
  }
}
