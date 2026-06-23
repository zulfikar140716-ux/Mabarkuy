import 'package:flutter/material.dart';
import 'api_service.dart';
import 'dart:async';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  List<dynamic> _kegiatanList = [];
  bool _isLoading = true;
  String _selectedCategory = 'Semua Olahraga';
  int _currentUserId = 0;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadKegiatan();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) => _loadKegiatanSilent());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadKegiatan() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final user = await ApiService.getCurrentUser();
      _currentUserId = int.tryParse(user['id'].toString()) ?? 0;

      final result = await ApiService.getAllKegiatan();
      if (result['statusCode'] == 200 && result['body']['data'] != null) {
        if (mounted) {
          setState(() {
            _kegiatanList = result['body']['data'];
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _kegiatanList = [];
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _kegiatanList = [];
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadKegiatanSilent() async {
    try {
      final result = await ApiService.getAllKegiatan();
      if (result['statusCode'] == 200 && result['body']['data'] != null) {
        if (mounted) {
          setState(() {
            _kegiatanList = result['body']['data'];
          });
        }
      }
    } catch (e) {
      // Silent fail
    }
  }

  List<dynamic> get _filteredList {
    if (_selectedCategory == 'Semua Olahraga') return _kegiatanList;
    return _kegiatanList.where((k) => k['kategori'] == _selectedCategory).toList();
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFFFF6B00);
    const Color titleColor = Color(0xFFBA4A00);
    const Color bgColor = Color(0xFFF9F9F9);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.search, color: primaryColor, size: 28),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 8, height: 8,
                    decoration: const BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                  ),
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
      body: RefreshIndicator(
        onRefresh: _loadKegiatan,
        color: primaryColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Temukan mabar selanjutnya', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A))),
                const SizedBox(height: 16),
                
                // Search Bar
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Cari olahraga atau tempat...',
                    hintStyle: const TextStyle(color: Color(0xFF8A8A8A), fontWeight: FontWeight.w500),
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF8A8A8A)),
                    filled: true,
                    fillColor: const Color(0xFFEEEEEE),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Category Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Semua Olahraga', 'Tennis', 'Football', 'Basketball', 'Badminton', 'E-sports', 'Board Games', 'Social Hangouts'].map((cat) {
                      return GestureDetector(
                        onTap: () => setState(() => _selectedCategory = cat),
                        child: _buildCategoryChip(cat, _selectedCategory == cat, primaryColor),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Match Cards — dari API atau Dummy
                if (_isLoading)
                  const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: primaryColor)))
                else if (_filteredList.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        children: [
                          Icon(Icons.sports_outlined, size: 64, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          const Text('Belum ada kegiatan mabar', style: TextStyle(color: Color(0xFF6B5A50), fontSize: 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          const Text('Jadilah yang pertama membuat event!', style: TextStyle(color: Color(0xFF9A9A9A), fontSize: 13)),
                        ],
                      ),
                    ),
                  )
                else
                  ..._filteredList.map((kegiatan) {
                    final joined = kegiatan['jumlah_peserta'] ?? 0;
                    final maxSlot = kegiatan['max_slot'] ?? 4;
                    String locName = kegiatan['lokasi'] ?? '';
                    if (locName.contains('|')) {
                      locName = locName.split('|')[0];
                    }

                    // Check if current user is the host or a participant
                    final bool isHost = (int.tryParse(kegiatan['host_id']?.toString() ?? '') ?? 0) == _currentUserId;
                    final List<dynamic> peserta = kegiatan['peserta'] ?? [];
                    final bool isJoined = peserta.any((p) => (int.tryParse(p['id']?.toString() ?? '') ?? 0) == _currentUserId);
                    final bool isJoinedOrHost = isHost || isJoined;

                    String buttonText;
                    if (isJoinedOrHost) {
                      buttonText = 'Lihat Kegiatan';
                    } else if (joined >= maxSlot) {
                      buttonText = 'Penuh';
                    } else {
                      buttonText = 'Ikuti Mabar';
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _buildMatchCard(
                        hostName: kegiatan['host_nama'] ?? 'Unknown',
                        hostDistance: locName,
                        hostImage: (kegiatan['host_foto'] != null && kegiatan['host_foto'].toString().isNotEmpty)
                            ? kegiatan['host_foto']
                            : null,
                        badgeText: '$joined/$maxSlot tergabung',
                        badgeBgColor: joined >= maxSlot ? const Color(0xFFFFD0D0) : const Color(0xFFCFF4D2),
                        badgeTextColor: joined >= maxSlot ? const Color(0xFFCC0000) : const Color(0xFF196A39),
                        title: kegiatan['judul'] ?? 'Mabar',
                        titleColor: titleColor,
                        isLive: false,
                        details: [
                          {'icon': Icons.category_outlined, 'text': kegiatan['kategori'] ?? ''},
                          {'icon': Icons.calendar_today_outlined, 'text': kegiatan['jadwal'] ?? ''},
                          {'icon': Icons.location_on_outlined, 'text': locName},
                        ],
                        participantsImages: (kegiatan['peserta'] as List<dynamic>? ?? [])
                            .take(3)
                            .map<String?>((p) => (p['foto_profil'] != null && p['foto_profil'].toString().isNotEmpty) ? p['foto_profil'] : null)
                            .toList(),
                        participantsExtra: joined > 3 ? '+${joined - 3}' : '',
                        buttonText: buttonText,
                        primaryColor: primaryColor,
                        kegiatanId: kegiatan['id'],
                      ),
                    );
                  }),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
      
      // Floating Action Button
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/add_event'),
        backgroundColor: primaryColor,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
      
      // Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            if (index == 0) return;
            if (index == 1) Navigator.pushReplacementNamed(context, '/add_event');
            if (index == 2) Navigator.pushReplacementNamed(context, '/chat_list');
            if (index == 3) Navigator.pushReplacementNamed(context, '/profile');
          },
          selectedItemColor: primaryColor,
          unselectedItemColor: const Color(0xFF8A8A8A),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
          backgroundColor: Colors.white,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.home, size: 28)), label: 'Beranda'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.add_circle_outline, size: 28)), label: 'Tambah'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.chat_bubble_outline, size: 28)), label: 'Obrolan'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.person_outline, size: 28)), label: 'Profil'),
          ],
        ),
      ),
    );
  }

  // Category Chip
  Widget _buildCategoryChip(String text, bool isSelected, Color primaryColor) {
    return Container(
      margin: const EdgeInsets.only(right: 10.0),
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
      decoration: BoxDecoration(
        color: isSelected ? primaryColor : const Color(0xFFEBEBEB),
        borderRadius: BorderRadius.circular(24.0),
      ),
      child: Text(text, style: TextStyle(color: isSelected ? const Color(0xFF1A1A1A) : const Color(0xFF5A4D45), fontWeight: FontWeight.bold, fontSize: 14)),
    );
  }

  // Match Card
  Widget _buildMatchCard({
    required String hostName,
    required String hostDistance,
    required String? hostImage,
    required String badgeText,
    required Color badgeBgColor,
    required Color badgeTextColor,
    required String title,
    required Color titleColor,
    required bool isLive,
    required List<Map<String, dynamic>> details,
    required List<String?> participantsImages,
    required String participantsExtra,
    required String buttonText,
    required Color primaryColor,
    required int kegiatanId,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F0F0)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Host Row
          Row(
            children: [
              CircleAvatar(
                radius: 20, 
                backgroundImage: hostImage != null && hostImage.isNotEmpty
                    ? NetworkImage(
                        hostImage,
                        headers: const {'X-Tunnel-Skip-AntiPhishing-Page': 'true'},
                      )
                    : null,
                child: (hostImage == null || hostImage.isEmpty) ? const Icon(Icons.person, size: 24, color: Colors.grey) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(hostName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF2A2A2A))),
                    Text(hostDistance, style: const TextStyle(color: Color(0xFF6A6A6A), fontSize: 12, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: badgeBgColor, borderRadius: BorderRadius.circular(12)),
                child: Text(badgeText, style: TextStyle(color: badgeTextColor, fontWeight: FontWeight.bold, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isLive) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: const Color(0xFFFFEFE0), borderRadius: BorderRadius.circular(4)),
              child: const Text('LIVE', style: TextStyle(color: Color(0xFFD35400), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
            ),
            const SizedBox(height: 6),
          ],
          Text(title, style: TextStyle(color: titleColor, fontSize: 20, fontWeight: FontWeight.w900, height: 1.2)),
          const SizedBox(height: 14),
          ...details.map((detail) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(detail['icon'] as IconData, size: 18, color: const Color(0xFF555555)),
                const SizedBox(width: 10),
                Expanded(child: Text(detail['text'] as String, style: const TextStyle(color: Color(0xFF555555), fontSize: 14, fontWeight: FontWeight.w500))),
              ],
            ),
          )),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: (participantsImages.length + (participantsExtra.isNotEmpty ? 1 : 0)) * 22.0 + 10.0,
                height: 32,
                child: Stack(
                  children: [
                    for (int i = 0; i < participantsImages.length; i++)
                      Positioned(
                        left: i * 22.0,
                        child: CircleAvatar(
                          radius: 16, 
                          backgroundColor: Colors.white, 
                          child: CircleAvatar(
                            radius: 14, 
                            backgroundImage: participantsImages[i] != null && participantsImages[i]!.isNotEmpty
                                ? NetworkImage(
                                    participantsImages[i]!,
                                    headers: const {'X-Tunnel-Skip-AntiPhishing-Page': 'true'},
                                  )
                                : null,
                            child: (participantsImages[i] == null || participantsImages[i]!.isEmpty) ? const Icon(Icons.person, size: 16, color: Colors.grey) : null,
                          )
                        ),
                      ),
                    if (participantsExtra.isNotEmpty)
                      Positioned(
                        left: participantsImages.length * 22.0,
                        child: CircleAvatar(radius: 16, backgroundColor: Colors.white, child: CircleAvatar(radius: 14, backgroundColor: const Color(0xFFE0E0E0), child: Text(participantsExtra, style: const TextStyle(color: Color(0xFF4A4A4A), fontSize: 12, fontWeight: FontWeight.bold)))),
                      ),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () async {
                  final result = await Navigator.pushNamed(context, '/detail', arguments: kegiatanId);
                  if (result == true) {
                    _loadKegiatan();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                child: Text(buttonText, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
