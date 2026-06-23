import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'api_service.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  
  Map<String, dynamic> _userData = {};
  
  late TextEditingController _nameController;
  late TextEditingController _sportsController;
  late TextEditingController _locationController;
  
  String? _profileImageUrl;
  bool _isLoading = false;
  bool _isInitLoading = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _sportsController = TextEditingController();
    _locationController = TextEditingController();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final localUser = await ApiService.getCurrentUser();
    final userId = localUser['id'] as int;

    if (userId == 0) {
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/');
      return;
    }

    try {
      final profileResult = await ApiService.getProfile(userId);
      if (profileResult['statusCode'] == 200 && profileResult['body']['user'] != null) {
        _userData = profileResult['body']['user'];
      } else {
        _userData = localUser;
      }
    } catch (e) {
      _userData = localUser;
    }

    setState(() {
      _nameController.text = _userData['nama'] ?? '';
      _sportsController.text = _userData['favorite_sports'] ?? '';
      _locationController.text = _userData['lokasi'] ?? '';
      _profileImageUrl = _userData['foto_profil'];
      _isInitLoading = false;
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 40,
    );
    
    if (pickedFile != null) {
      setState(() => _isLoading = true);
      try {
        final uploadResult = await ApiService.uploadImage(pickedFile.path);
        if (uploadResult['statusCode'] == 200 || uploadResult['statusCode'] == 201) {
          setState(() {
            _profileImageUrl = uploadResult['body']['url'];
          });
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto profil berhasil diunggah!')));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal mengunggah foto profil.')));
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);

    try {
      final result = await ApiService.updateProfile(
        id: int.tryParse(_userData['id'].toString()) ?? 0,
        nama: _nameController.text,
        favoriteSports: _sportsController.text,
        lokasi: _locationController.text,
        fotoProfil: _profileImageUrl,
      );

      if (result['statusCode'] == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil berhasil diperbarui!')));
        Navigator.pop(context, true); // Return true to trigger refresh
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['body']['message'] ?? 'Gagal memperbarui profil')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $e')));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sportsController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFFF6B00);
    const bgColor = Color(0xFFF9F9FB);

    if (_isInitLoading) {
      return Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(backgroundColor: bgColor, elevation: 0, leading: const BackButton(color: primaryColor)),
        body: const Center(child: CircularProgressIndicator(color: primaryColor)),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        leading: BackButton(color: primaryColor, onPressed: () => Navigator.pop(context)),
        title: const Text('Edit Profil', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Picture
                Center(
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFEFEFEF), width: 3)),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey[200],
                          backgroundImage: _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                              ? NetworkImage(_profileImageUrl!, headers: const {'X-Tunnel-Skip-AntiPhishing-Page': 'true'})
                              : null,
                          child: (_profileImageUrl == null || _profileImageUrl!.isEmpty)
                              ? const Icon(Icons.person, size: 50, color: Colors.grey)
                              : null,
                        ),
                      ),
                      Positioned(
                        right: 4, bottom: 4,
                        child: GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: const Color(0xFF0055FF), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Fields
                _buildLabel('Nama / Username'),
                _buildTextField(
                  controller: _nameController,
                  hint: 'Masukkan nama Anda',
                  icon: Icons.person_outline,
                  validator: (value) => value == null || value.isEmpty ? 'Nama tidak boleh kosong' : null,
                ),
                const SizedBox(height: 20),

                _buildLabel('Minat Olahraga'),
                _buildTextField(
                  controller: _sportsController,
                  hint: 'Cth: Bulutangkis, Tenis, Futsal',
                  icon: Icons.sports_basketball_outlined,
                ),
                const SizedBox(height: 20),

                _buildLabel('Lokasi (Kota)'),
                _buildTextField(
                  controller: _locationController,
                  hint: 'Cth: Jakarta Selatan',
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 40),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: _isLoading 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Simpan Perubahan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF4A4A4A))),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400]),
        prefixIcon: Icon(icon, color: Colors.grey[400]),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF0F0F0))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFFF6B00))),
      ),
    );
  }
}
