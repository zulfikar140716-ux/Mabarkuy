import 'package:flutter/material.dart';
import 'api_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  int _selectedIndex = 3; // Tab "Profile" aktif (index 3)
  Map<String, dynamic> _userData = {};
  List<dynamic> _myActivities = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final localUser = await ApiService.getCurrentUser();
      final userId = localUser['id'] as int;

      if (userId == 0) {
        // Belum login, kembali ke halaman login
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/');
        return;
      }

      final profileResult = await ApiService.getProfile(userId);
      final activitiesResult = await ApiService.getMyActivities(userId);

      setState(() {
        if (profileResult['statusCode'] == 200 && profileResult['body']['user'] != null) {
          _userData = profileResult['body']['user'];
        } else {
          _userData = localUser; // Fallback ke data lokal
        }
        if (activitiesResult['statusCode'] == 200 && activitiesResult['body']['data'] != null) {
          _myActivities = activitiesResult['body']['data'];
        }
        _isLoading = false;
      });
    } catch (e) {
      // Fallback ke data lokal jika server tidak tersedia
      final localUser = await ApiService.getCurrentUser();
      setState(() {
        _userData = localUser;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleLogout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/');
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFFFF6B00);
    const Color bgColor = Color(0xFFF9F9FB);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: bgColor,
        body: const Center(child: CircularProgressIndicator(color: primaryColor)),
      );
    }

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
                Positioned(bottom: 2, right: 2, child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: primaryColor, shape: BoxShape.circle))),
              ],
            ),
            const SizedBox(width: 8),
            const Text('Mabarkuy', style: TextStyle(color: primaryColor, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.logout, color: Color(0xFF4A4A4A), size: 24), onPressed: _handleLogout),
          const SizedBox(width: 8),
        ],
      ),
      
      // 2. Konten Utama
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        color: primaryColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kartu Profil Utama
                _buildProfileCard(primaryColor),
                const SizedBox(height: 32),
                
                // Header My Activities
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Aktivitas Saya', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A))),
                    Row(
                      children: const [
                        Text('Lihat Semua', style: TextStyle(color: Color(0xFF0055FF), fontWeight: FontWeight.w700, fontSize: 14)),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward, color: Color(0xFF0055FF), size: 16),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Daftar Aktivitas dari API
                if (_myActivities.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text('Belum ada aktivitas', style: TextStyle(color: Colors.grey[500], fontSize: 14)),
                    ),
                  )
                else
                  ..._myActivities.take(3).map((activity) {
                    final bool isHost = activity['is_host'] == true;
                    final jadwal = activity['jadwal'] ?? '';
                    final bool isPast = DateTime.tryParse(jadwal)?.isBefore(DateTime.now()) ?? false;

                    String locName = activity['lokasi'] ?? '';
                    if (locName.contains('|')) {
                      locName = locName.split('|')[0];
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _buildActivityCard(
                        icon: isHost ? Icons.sports_esports : Icons.people,
                        iconBgColor: isHost ? const Color(0xFFE5F0FF) : const Color(0xFFD4EDDA),
                        iconColor: isHost ? const Color(0xFF0055FF) : const Color(0xFF155724),
                        title: activity['judul'] ?? 'Kegiatan',
                        subtitle: '${activity['kategori']} • $locName',
                        isPast: isPast,
                        pesertaCount: activity['jumlah_peserta'] ?? 0,
                      ),
                    );
                  }),
                const SizedBox(height: 20),
                
                // Plan New Match
                GestureDetector(
                  onTap: () => Navigator.pushReplacementNamed(context, '/add_event'),
                  child: _buildPlanNewMatchCard(),
                ),
                const SizedBox(height: 20),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
      
      // 3. Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: BoxDecoration(boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            if (index == 3) return;
            if (index == 0) Navigator.pushReplacementNamed(context, '/home');
            if (index == 1) Navigator.pushReplacementNamed(context, '/add_event');
            if (index == 2) Navigator.pushReplacementNamed(context, '/chat_list');
          },
          selectedItemColor: primaryColor,
          unselectedItemColor: const Color(0xFF8A8A8A),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
          backgroundColor: Colors.white,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.home_outlined, size: 28)), label: 'Beranda'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.add_circle_outline, size: 28)), label: 'Tambah'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.chat_bubble_outline, size: 28)), label: 'Obrolan'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.person, size: 28)), label: 'Profil'),
          ],
        ),
      ),
    );
  }

  // Kartu Profil Utama
  Widget _buildProfileCard(Color primaryColor) {
    final nama = _userData['nama'] ?? 'User';
    final sports = _userData['favorite_sports'] ?? '';
    final lokasi = _userData['lokasi'] ?? '';
    final totalMatches = _userData['total_matches'] ?? _myActivities.length;
    final totalJoined = _userData['total_joined'] ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFEFEFEF), width: 3)),
                child: CircleAvatar(
                  radius: 46,
                  backgroundColor: Colors.grey[200],
                  backgroundImage: _userData['foto_profil'] != null && _userData['foto_profil'].toString().isNotEmpty
                      ? NetworkImage(_userData['foto_profil'], headers: const {'X-Tunnel-Skip-AntiPhishing-Page': 'true'})
                      : null,
                  child: (_userData['foto_profil'] == null || _userData['foto_profil'].toString().isEmpty)
                      ? const Icon(Icons.person, size: 50, color: Colors.grey)
                      : null,
                ),
              ),
              Positioned(
                right: 4, bottom: 4,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: const Color(0xFF0055FF), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                  child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(nama, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A))),
          const SizedBox(height: 6),
          Text(
            sports.isNotEmpty ? '$sports • Penjelajah Komunitas' : 'Penjelajah Komunitas',
            style: const TextStyle(fontSize: 13, color: Color(0xFF6B5A50), fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (lokasi.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFF6BFFB8), borderRadius: BorderRadius.circular(16)),
                  child: Text(lokasi, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF005A30))),
                ),
                const SizedBox(width: 8),
              ],
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFFFFEBE0), borderRadius: BorderRadius.circular(16)),
                child: const Text('Anggota Aktif', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFFC04A00))),
              ),
            ],
          ),
          const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Divider(color: Color(0xFFF0F0F0), thickness: 1.5)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatItem('$totalMatches', 'Mabar'),
              Container(height: 40, width: 1.5, color: const Color(0xFFF0F0F0)),
              _buildStatItem('$totalJoined', 'Diikuti'),
              Container(height: 40, width: 1.5, color: const Color(0xFFF0F0F0)),
              _buildStatItem('4.8', 'Rating'),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () async {
              final result = await Navigator.pushNamed(context, '/edit_profile');
              if (result == true) {
                _loadProfile();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), minimumSize: const Size(double.infinity, 48), elevation: 0),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Edit Profil', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))]),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0055FF))),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF6B5A50), fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildActivityCard({
    required IconData icon, required Color iconBgColor, required Color iconColor,
    required String title, required String subtitle, required bool isPast, required int pesertaCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F0F0)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: iconBgColor, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: iconColor, size: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF1A1A1A))),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF6B5A50), fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Icon(isPast ? Icons.check_circle : Icons.access_time, color: isPast ? const Color(0xFF008955) : const Color(0xFFFF6B00), size: 16),
                const SizedBox(width: 6),
                Text(isPast ? 'Selesai' : 'Mendatang', style: TextStyle(color: isPast ? const Color(0xFF1A1A1A) : const Color(0xFFFF6B00), fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
              Text('$pesertaCount Mengikuti', style: const TextStyle(color: Color(0xFF0055FF), fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlanNewMatchCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(color: const Color(0xFFFFFBF9), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFFFD1B3), width: 1.5)),
      child: Column(
        children: [
          Container(padding: const EdgeInsets.all(12), decoration: const BoxDecoration(color: Color(0xFFFFEBE0), shape: BoxShape.circle), child: const Icon(Icons.add, color: Color(0xFFFF6B00), size: 28)),
          const SizedBox(height: 12),
          const Text('Rencanakan Mabar Baru', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A))),
          const SizedBox(height: 4),
          const Text('Ajak teman dan mulai bermain', style: TextStyle(fontSize: 12, color: Color(0xFF6B5A50), fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

}
