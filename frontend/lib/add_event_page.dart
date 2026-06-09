import 'package:flutter/material.dart';
import 'api_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:io';

class AddEventPage extends StatefulWidget {
  const AddEventPage({super.key});

  @override
  State<AddEventPage> createState() => _AddEventPageState();
}

class _AddEventPageState extends State<AddEventPage> {
  int _selectedIndex = 1; // "Add" tab aktif (index 1)
  String _selectedCategory = 'Tennis';
  bool _isLoading = false;

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();
  final TextEditingController _skillLevelController = TextEditingController();
  
  File? _selectedImage;
  LatLng? _selectedLocation;
  final MapController _mapController = MapController();

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _handlePublish() async {
    final title = _titleController.text.trim();
    final desc = _descriptionController.text.trim();
    final location = _locationController.text.trim();
    final date = _dateController.text.trim();
    final time = _timeController.text.trim();

    final skillLevel = _skillLevelController.text.trim();

    if (title.isEmpty || desc.isEmpty || location.isEmpty || date.isEmpty || time.isEmpty || skillLevel.isEmpty) {
      _showSnackBar('Mohon lengkapi semua data event wajib.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      String? fotoUrl;
      if (_selectedImage != null) {
        final uploadRes = await ApiService.uploadImage(_selectedImage!.path);
        if (uploadRes['statusCode'] == 201) {
          fotoUrl = uploadRes['body']['url'];
        }
      }

      final user = await ApiService.getCurrentUser();
      final jadwal = '$date $time:00'; // Format: YYYY-MM-DD HH:MM:SS
      final locationString = _selectedLocation != null 
          ? "$location|${_selectedLocation!.latitude},${_selectedLocation!.longitude}"
          : location;

      final result = await ApiService.createKegiatan(
        userId: user['id'],
        judul: title,
        deskripsi: desc,
        kategori: _selectedCategory,
        lokasi: locationString,
        jadwal: jadwal,
        skillLevel: skillLevel,
        fotoTempat: fotoUrl,
      );

      setState(() => _isLoading = false);

      if (result['statusCode'] == 201) {
        _showSnackBar('Event berhasil dipublikasikan! 🎉');
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        _showSnackBar(result['body']['message'] ?? 'Gagal mempublikasikan event.');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar('Tidak dapat terhubung ke server.');
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFFF6B00),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _skillLevelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFFFF6B00);
    const Color bgColor = Color(0xFFFBFBFB);

    return Scaffold(
      backgroundColor: bgColor,
      // 1. App Bar
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.search, color: primaryColor, size: 28),
                Positioned(
                  bottom: 2, right: 2,
                  child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: primaryColor, shape: BoxShape.circle)),
                ),
              ],
            ),
            const SizedBox(width: 8),
            const Text('Mabarkuy', style: TextStyle(color: primaryColor, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_none, color: Color(0xFF4A4A4A), size: 26), onPressed: () {}),
          const SizedBox(width: 8),
        ],
      ),
      // 2. Konten Utama
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Buat Event Baru', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A), letterSpacing: -0.5)),
              const SizedBox(height: 8),
              const Text('Isi detail untuk mengumpulkan komunitasmu.', style: TextStyle(fontSize: 15, color: Color(0xFF6B5A50), fontWeight: FontWeight.w500)),
              const SizedBox(height: 30),
              
              // 3. Activity Category
              const Text('Kategori Kegiatan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A))),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['Tennis', 'Badminton', 'Soccer', 'Basketball'].map((cat) {
                    return GestureDetector(
                      onTap: () => setState(() => _selectedCategory = cat),
                      child: _buildCategoryChip(cat, _selectedCategory == cat, primaryColor),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),
              
              // 4. Event Title & Description
              _buildCardContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInputLabel('Judul Event'),
                    _buildTextField(hintText: 'Cth. Mabar Tenis Pagi Sabtu', controller: _titleController),
                    const SizedBox(height: 20),
                    _buildInputLabel('Deskripsi'),
                    _buildTextField(hintText: 'Sebutkan level permainan, alat yang perlu dibawa...', maxLines: 4, controller: _descriptionController),
                    const SizedBox(height: 20),
                    _buildInputLabel('Level Kemampuan (Skill Level)'),
                    _buildTextField(hintText: 'Cth. Pemula, Menengah, Mahir', controller: _skillLevelController),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // 5. Location
              _buildCardContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInputLabel('Nama Lokasi / Alamat'),
                    _buildTextField(hintText: 'Cari tempat atau alamat', prefixIcon: Icons.location_on_outlined, controller: _locationController),
                    const SizedBox(height: 20),
                    _buildInputLabel('Tentukan Titik di Peta'),
                    const SizedBox(height: 8),
                    Container(
                      height: 200,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFEEDDCD)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: const LatLng(-0.02269, 109.33333), // Pontianak
                            initialZoom: 13.0,
                            onTap: (tapPosition, point) {
                              setState(() {
                                _selectedLocation = point;
                              });
                            },
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://a.tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.mabarkuy.app',
                            ),
                            if (_selectedLocation != null)
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: _selectedLocation!,
                                    width: 40,
                                    height: 40,
                                    child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (_selectedLocation == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Text('* Ketuk peta untuk memilih lokasi presisi', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ),
                    const SizedBox(height: 20),
                    _buildInputLabel('Foto Tempat (Opsional)'),
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 120,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F4F4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE0E0E0), style: BorderStyle.solid),
                        ),
                        child: _selectedImage != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(_selectedImage!, fit: BoxFit.cover),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate_outlined, color: primaryColor, size: 40),
                                  const SizedBox(height: 8),
                                  const Text('Upload Foto dari Galeri', style: TextStyle(color: Color(0xFF6B5A50), fontWeight: FontWeight.bold)),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // 6. Date & Time
              Row(
                children: [
                  Expanded(
                    child: _buildCardContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInputLabel('Tanggal'),
                          _buildTextField(hintText: 'YYYY-MM-DD', prefixIcon: Icons.calendar_today_outlined, controller: _dateController),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildCardContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInputLabel('Jam'),
                          _buildTextField(hintText: 'HH:MM', prefixIcon: Icons.access_time, controller: _timeController),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),
              
              // 7. Publish Button
              ElevatedButton(
                onPressed: _isLoading ? null : _handlePublish,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 56),
                ),
                child: _isLoading
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Text('Publikasi Event', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          SizedBox(width: 8),
                          Icon(Icons.rocket_launch_outlined, size: 20),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text('Event Anda akan terlihat oleh pemain di sekitar.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF6B5A50), fontSize: 13, height: 1.5)),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      
      // 8. Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: BoxDecoration(boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() => _selectedIndex = index);
            if (index == 0) Navigator.pushReplacementNamed(context, '/home');
            if (index == 2) Navigator.pushReplacementNamed(context, '/profile');
          },
          selectedItemColor: primaryColor,
          unselectedItemColor: const Color(0xFF8A8A8A),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
          backgroundColor: Colors.white,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.home_outlined, size: 28)), label: 'Beranda'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.add_circle, size: 28)), label: 'Tambah'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.person_outline, size: 28)), label: 'Profil'),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(String text, bool isSelected, Color primaryColor) {
    return Container(
      margin: const EdgeInsets.only(right: 12.0),
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      decoration: BoxDecoration(
        color: isSelected ? primaryColor : Colors.white,
        border: Border.all(color: isSelected ? primaryColor : const Color(0xFFEEDDCD), width: 1.5),
        borderRadius: BorderRadius.circular(24.0),
      ),
      child: Text(text, style: TextStyle(color: isSelected ? const Color(0xFF1A1A1A) : const Color(0xFF5A4D45), fontWeight: FontWeight.bold, fontSize: 14)),
    );
  }

  Widget _buildCardContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F0F0)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: child,
    );
  }

  Widget _buildInputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Text(text, style: const TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w900, fontSize: 14)),
    );
  }

  Widget _buildTextField({required String hintText, int maxLines = 1, IconData? prefixIcon, TextEditingController? controller}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Color(0xFF909090), fontWeight: FontWeight.w500),
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: const Color(0xFF6B5A50), size: 20) : null,
        filled: true,
        fillColor: const Color(0xFFF4F4F4),
        contentPadding: EdgeInsets.symmetric(horizontal: 16.0, vertical: maxLines > 1 ? 16.0 : 14.0),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      ),
    );
  }
}
