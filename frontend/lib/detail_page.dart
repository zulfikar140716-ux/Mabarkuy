import 'package:flutter/material.dart';
import 'api_service.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({super.key});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  bool _isJoining = false;
  bool _isLoading = true;
  Map<String, dynamic>? _kegiatan;
  int _kegiatanId = 1;
  int _currentUserId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args != null) {
        _kegiatanId = int.tryParse(args.toString()) ?? 1;
      }
      _loadDetail();
    });
  }

  Future<void> _loadDetail() async {
    try {
      final user = await ApiService.getCurrentUser();
      final res = await ApiService.getKegiatanDetail(_kegiatanId);
      if (res['statusCode'] == 200 && res['body']['data'] != null) {
        setState(() {
          _kegiatan = res['body']['data'];
          _currentUserId = int.tryParse(user['id'].toString()) ?? 0;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Hapus Mabar'),
          content: const Text('Apakah Anda yakin ingin menghapus kegiatan mabar ini? Tindakan ini tidak dapat dibatalkan.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        final result = await ApiService.deleteKegiatan(_kegiatanId, _currentUserId);
        setState(() => _isLoading = false);
        if (result['statusCode'] == 200) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Kegiatan berhasil dihapus.')),
          );
          Navigator.pop(context, true); // Go back to home page
        } else {
          _showSnackBar(result['body']['message'] ?? 'Gagal menghapus kegiatan.');
        }
      } catch (e) {
        setState(() => _isLoading = false);
        _showSnackBar('Terjadi kesalahan koneksi server.');
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFFF6B00),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  bool _isUserParticipant() {
    if (_kegiatan == null || _kegiatan!['peserta'] == null) return false;
    final list = _kegiatan!['peserta'] as List<dynamic>;
    return list.any((p) => (int.tryParse(p['id'].toString()) ?? 0) == _currentUserId);
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFFFF6B00);
    const Color bgColor = Color(0xFFFDFCFB); // Latar belakang putih agak krem

    return Scaffold(
      backgroundColor: bgColor,
      // 1. App Bar
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF333333)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Mabarkuy',
          style: TextStyle(
            color: primaryColor,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: false,
        actions: [
          if (_kegiatan != null && _kegiatan!['host_id'] == _currentUserId) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: primaryColor, size: 24),
              tooltip: 'Edit Mabar',
              onPressed: () async {
                final result = await Navigator.pushNamed(context, '/edit_event', arguments: _kegiatanId);
                if (result == true) {
                  _loadDetail();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 24),
              tooltip: 'Hapus Mabar',
              onPressed: () => _confirmDelete(context),
            ),
          ],
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Color(0xFF4A4A4A), size: 24),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Color(0xFF4A4A4A), size: 26),
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: _isLoading 
            ? const Center(child: CircularProgressIndicator(color: primaryColor))
            : _kegiatan == null 
                ? const Center(child: Text("Data tidak ditemukan"))
                : Column(
                    children: [
                      // 2. Header Bagian Atas (Gambar, Judul, Kartu Tanggal/Waktu)
                      _buildHeaderSection(),
                      
                      // 3. Konten Utama
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20.0),
                        child: Column(
                          children: [
                            const SizedBox(height: 10), // Ruang tambahan kompensasi overlap
                            
                            // 3a. Host & About Section
                            _buildAboutSection(),
                            const SizedBox(height: 16),
                            
                            // 3b. Location Section
                            _buildLocationSection(),
                            const SizedBox(height: 24),
                            
                            // 3c. Participants Section
                            _buildParticipantsSection(),
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
      bottomNavigationBar: (() {
        if (_kegiatan == null) return const SizedBox.shrink();
        final bool isHost = _kegiatan?['host_id'] == _currentUserId;
        final bool isJoined = _isUserParticipant();
        final bool canChat = isHost || isJoined;
        final int maxSlot = int.tryParse((_kegiatan?['max_slot'] ?? 4).toString()) ?? 4;
        final int jumlahPeserta = int.tryParse((_kegiatan?['jumlah_peserta'] ?? 0).toString()) ?? 0;
        final bool isFull = jumlahPeserta >= maxSlot;

        if (!canChat && isFull) {
          return const SizedBox.shrink();
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: SafeArea(
            child: ElevatedButton(
              onPressed: _isJoining ? null : () async {
                if (canChat) {
                  Navigator.pushNamed(context, '/chat', arguments: _kegiatanId);
                } else {
                  setState(() => _isJoining = true);
                  try {
                    final user = await ApiService.getCurrentUser();
                    await ApiService.joinKegiatan(_kegiatanId, user['id']);
                    setState(() => _isJoining = false);
                    if (!mounted) return;
                    _loadDetail();
                    Navigator.pushNamed(context, '/chat', arguments: _kegiatanId);
                  } catch (e) {
                    setState(() => _isJoining = false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Gagal bergabung: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isJoining
                  ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Color(0xFF2A1500), strokeWidth: 2.5))
                  : Text(
                      canChat ? 'Buka Obrolan Grup' : 'Ikuti Mabar',
                      style: const TextStyle(
                        color: Color(0xFF2A1500),
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
          ),
        );
      })(),
    );
  }

  String _getHeaderImage() {
    final String? fotoTempat = _kegiatan?['foto_tempat'];
    if (fotoTempat != null && fotoTempat.isNotEmpty) {
      return fotoTempat;
    }

    final String kategori = (_kegiatan?['kategori'] ?? '').toString().toLowerCase();
    String imageName = 'tennis.jpg'; // default fallback

    if (kategori.contains('tennis')) {
      imageName = 'tennis.jpg';
    } else if (kategori.contains('football') || kategori.contains('soccer')) {
      imageName = 'football.jpg';
    } else if (kategori.contains('basketball')) {
      imageName = 'basketball.jpg';
    } else if (kategori.contains('badminton')) {
      imageName = 'badminton.jpg';
    } else if (kategori.contains('e-sports') || kategori.contains('game')) {
      imageName = 'esports.jpg';
    } else if (kategori.contains('board')) {
      imageName = 'boardgames.jpg';
    } else if (kategori.contains('social') || kategori.contains('hangout')) {
      imageName = 'social.jpg';
    }

    final String serverUrl = ApiService.baseUrl.replaceAll('/api', '');
    return '$serverUrl/$imageName';
  }

  // Builder: Header (Gambar, Overlay, Tag, Title, dan Cards Overlap)
  Widget _buildHeaderSection() {
    return SizedBox(
      height: 350, // Total tinggi area header (280 gambar + 70 untuk cards yang overlap/menjorok ke bawah)
      child: Stack(
        children: [
          // Gambar Background
          Container(
            height: 300,
            width: double.infinity,
            decoration: BoxDecoration(
              image: DecorationImage(
                image: NetworkImage(
                  _getHeaderImage(),
                  headers: const {'X-Tunnel-Skip-AntiPhishing-Page': 'true'},
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Gradient Gelap (Dark Overlay)
          Container(
            height: 300,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.85),
                ],
                stops: const [0.4, 1.0],
              ),
            ),
          ),
          // Tags & Title
          Positioned(
            bottom: 90, // Posisikan sedikit di atas kartu date/time
            left: 20,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC04A00), // Oranye gelap
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        (_kegiatan?['kategori'] ?? 'SPORT').toString().toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00754A), // Hijau gelap
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'OPEN SLOT: ${int.tryParse((_kegiatan?['jumlah_peserta'] ?? 0).toString()) ?? 0}/${int.tryParse((_kegiatan?['max_slot'] ?? 4).toString()) ?? 4}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _kegiatan?['judul'] ?? 'Match',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          // Date & Time Cards (Overlap)
          Positioned(
            bottom: 0,
            left: 20,
            right: 20,
            child: Row(
              children: [
                Expanded(
                  child: _buildInfoCard(
                    icon: Icons.calendar_today_outlined,
                    iconBgColor: const Color(0xFFFFEBE0),
                    iconColor: const Color(0xFFFF6B00),
                    label: 'Tanggal',
                    value: (_kegiatan?['jadwal'] ?? '-').toString().split(' ')[0], // Pisahkan tanggal
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildInfoCard(
                    icon: Icons.access_time_outlined,
                    iconBgColor: const Color(0xFFE5F0FF),
                    iconColor: const Color(0xFF1E6CFF),
                    label: 'Jam',
                    value: (() {
                      final jadwal = (_kegiatan?['jadwal'] ?? '-').toString();
                      if (jadwal.split(' ').length > 1) {
                        final startTime = jadwal.split(' ')[1].substring(0, 5);
                        final endTime = _kegiatan?['waktu_selesai'] ?? 'Selesai';
                        return "$startTime - $endTime";
                      }
                      return '-';
                    })(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Komponen kecil untuk Card Date / Time
  Widget _buildInfoCard({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEDDCD)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Color(0xFF7A7A7A), fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, height: 1.2, color: Color(0xFF2A2A2A))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Builder: Profil Host dan Deskripsi Mabar
  Widget _buildAboutSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEDDCD)), 
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profil Host
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundImage: (_kegiatan != null && _kegiatan!['host_foto'] != null && _kegiatan!['host_foto'].toString().isNotEmpty)
                    ? NetworkImage(
                        _kegiatan!['host_foto'],
                        headers: const {'X-Tunnel-Skip-AntiPhishing-Page': 'true'},
                      )
                    : null,
                child: (_kegiatan == null || _kegiatan!['host_foto'] == null || _kegiatan!['host_foto'].toString().isEmpty)
                    ? const Icon(Icons.person, color: Colors.grey)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_kegiatan?['host_nama'] ?? 'Unknown Host', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF1A1A1A))),
                    const Text('Penyelenggara Match', style: TextStyle(color: Color(0xFF6B5A50), fontSize: 12, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),

            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20.0),
            child: Divider(color: Color(0xFFEEEEEE), height: 1, thickness: 1.5),
          ),
          
          // About Text
          const Text(
            'Tentang Mabar Ini',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A)),
          ),
          const SizedBox(height: 12),
          Text(
            _kegiatan?['deskripsi'] ?? 'Tidak ada deskripsi.',
            style: const TextStyle(color: Color(0xFF5A4D45), fontSize: 14, height: 1.6, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 20),
          
          // Skill Level Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F6F3), // Coklat/krem sangat muda
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Icon(Icons.trending_up, color: Color(0xFFB04A00), size: 26), // Ikon panah naik
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Skill Level: ${_kegiatan?['skill_level'] ?? 'Menengah'}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF2A2A2A), fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Builder: Bagian Lokasi dan Peta
  Widget _buildLocationSection() {
    String rawLocation = _kegiatan?['lokasi'] ?? '-';
    String locName = rawLocation;
    LatLng? locCoords;

    if (rawLocation.contains('|')) {
      final parts = rawLocation.split('|');
      locName = parts[0];
      if (parts.length > 1) {
        final coords = parts[1].split(',');
        if (coords.length == 2) {
          locCoords = LatLng(double.tryParse(coords[0]) ?? 0, double.tryParse(coords[1]) ?? 0);
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Lokasi',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A)),
            ),
            TextButton.icon(
              onPressed: () async {
                if (locCoords != null) {
                  final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=${locCoords.latitude},${locCoords.longitude}');
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url, mode: LaunchMode.externalApplication);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tidak dapat membuka Google Maps')),
                    );
                  }
                }
              },
              icon: const Icon(Icons.directions, color: Color(0xFF1E6CFF), size: 16),
              label: const Text('Arahkan', style: TextStyle(color: Color(0xFF1E6CFF), fontWeight: FontWeight.bold, fontSize: 13)),
            )
          ],
        ),
        const SizedBox(height: 12),
        Text(
          locName,
          style: const TextStyle(color: Color(0xFF5A4D45), fontSize: 14, height: 1.5, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 20),
        
        Container(
          height: 180,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEEDDCD)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: locCoords != null
                ? FlutterMap(
                    options: MapOptions(
                      initialCenter: locCoords,
                      initialZoom: 15.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                        userAgentPackageName: 'com.mabarkuy.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: locCoords,
                            width: 40,
                            height: 40,
                            child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                          ),
                        ],
                      ),
                    ],
                  )
                : const Center(
                    child: Text('Koordinat peta tidak tersedia.', style: TextStyle(color: Colors.grey)),
                  ),
          ),
        ),
      ],
    );
  }

  // Builder: Daftar Peserta
  Widget _buildParticipantsSection() {
    final int maxSlot = int.tryParse((_kegiatan?['max_slot'] ?? 4).toString()) ?? 4;
    final int jumlahPeserta = int.tryParse((_kegiatan?['jumlah_peserta'] ?? 0).toString()) ?? 0;
    final int slotTersisa = maxSlot - jumlahPeserta;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Peserta ($jumlahPeserta/$maxSlot)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A)),
            ),
            Text(
              '$slotTersisa slot tersisa',
              style: const TextStyle(color: Color(0xFFD35400), fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              if (_kegiatan?['peserta'] != null)
                ...(_kegiatan?['peserta'] as List).map((p) => Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: _buildParticipantAvatar(
                    p['nama'], 
                    (p['foto_profil'] != null && p['foto_profil'].toString().isNotEmpty) ? p['foto_profil'] : null, 
                    true
                  ),
                )),
              for (int i = 0; i < slotTersisa; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: _buildEmptySlot(),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // Widget kecil untuk avatar terisi
  Widget _buildParticipantAvatar(String name, String? imageUrl, bool isFilled) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(3), // Memberikan jarak antara border dan avatar
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFFF6B00), width: 2), // Ring Oranye
          ),
          child: CircleAvatar(
            radius: 26,
            backgroundImage: imageUrl != null && imageUrl.isNotEmpty
                ? NetworkImage(
                    imageUrl,
                    headers: const {'X-Tunnel-Skip-AntiPhishing-Page': 'true'},
                  )
                : null,
            child: (imageUrl == null || imageUrl.isEmpty) ? const Icon(Icons.person, color: Colors.grey) : null,
          ),
        ),
        const SizedBox(height: 10),
        Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Color(0xFF1A1A1A))),
      ],
    );
  }

  // Widget kecil untuk slot kosong (Empty Slot)
  Widget _buildEmptySlot() {
    return Column(
      children: [
        Container(
          width: 62, // Mengimbangi lebar avatar yang terisi
          height: 62,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Catatan: Flutter standard border tidak mendukung dashed border. 
            // Untuk dashed border sungguhan, biasanya kita menginstal package 'dotted_border'. 
            // Sebagai pendekatan visual tanpa package tambahan, kita gunakan solid border abu-abu.
            border: Border.all(color: const Color(0xFFD0D0D0), width: 2), 
            color: const Color(0xFFF9F9F9),
          ),
          child: const Center(
            child: Icon(Icons.add, color: Color(0xFFA0A0A0), size: 28),
          ),
        ),
        const SizedBox(height: 10),
        const Text('Kosong', style: TextStyle(color: Color(0xFFA0A0A0), fontWeight: FontWeight.w800, fontSize: 12)),
      ],
    );
  }
}
