import 'package:flutter/material.dart';
import 'api_service.dart';
import 'dart:async';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  final int _selectedIndex = 2; // "Obrolan" tab aktif (index 2)
  List<dynamic> _myChats = [];
  bool _isLoading = true;
  int _currentUserId = 0;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadChats();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) => _loadChatsSilent());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadChats() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final user = await ApiService.getCurrentUser();
      _currentUserId = user['id'] as int;
      
      if (_currentUserId == 0) {
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/');
        return;
      }

      final result = await ApiService.getMyActivities(_currentUserId);
      if (result['statusCode'] == 200 && result['body']['data'] != null) {
        if (mounted) {
          setState(() {
            _myChats = result['body']['data'];
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _myChats = [];
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _myChats = [];
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadChatsSilent() async {
    if (_currentUserId == 0) return;
    try {
      final result = await ApiService.getMyActivities(_currentUserId);
      if (result['statusCode'] == 200 && result['body']['data'] != null) {
        if (mounted) {
          setState(() {
            _myChats = result['body']['data'];
          });
        }
      }
    } catch (e) {
      // Silent fail
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFFFF6B00);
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
            const Text(
              'Mabarkuy Chat',
              style: TextStyle(
                color: primaryColor,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadChats,
        color: primaryColor,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: primaryColor))
            : _myChats.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                      Center(
                        child: Column(
                          children: [
                            Icon(Icons.forum_outlined, size: 64, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            const Text(
                              'Belum ada percakapan grup',
                              style: TextStyle(color: Color(0xFF6B5A50), fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Ikuti mabar atau buat lobi untuk memulai chat! 👋',
                              style: TextStyle(color: Color(0xFF9A9A9A), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: _myChats.length,
                    itemBuilder: (context, index) {
                      final chat = _myChats[index];
                      final int kegiatanId = chat['id'];
                      final String title = chat['judul'] ?? 'Mabar Group';
                      final String category = chat['kategori'] ?? 'Sport';
                      final String hostName = chat['host_nama'] ?? 'Unknown Host';
                      final bool isHost = chat['is_host'] == true;
                      final bool isFinished = chat['is_finished'] == true;
                      
                      String locName = chat['lokasi'] ?? '';
                      if (locName.contains('|')) {
                        locName = locName.split('|')[0];
                      }

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFF0F0F0)),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isFinished 
                                  ? Colors.grey[100]
                                  : (isHost ? const Color(0xFFE5F0FF) : const Color(0xFFFFEBE0)),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _getSportIcon(category),
                              color: isFinished
                                  ? Colors.grey[400]
                                  : (isHost ? const Color(0xFF0055FF) : const Color(0xFFFF6B00)),
                              size: 26,
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900, 
                                    fontSize: 15, 
                                    color: isFinished ? Colors.grey[500] : const Color(0xFF1A1A1A),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isHost) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isFinished ? Colors.grey[200] : const Color(0xFFD5E5FF),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Host',
                                    style: TextStyle(
                                      color: isFinished ? Colors.grey[600] : const Color(0xFF0044CC), 
                                      fontSize: 9, 
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                              if (isFinished) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[300],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Selesai',
                                    style: TextStyle(color: Colors.black87, fontSize: 9, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              'Host: $hostName • $category\n📍 $locName',
                              style: TextStyle(
                                color: isFinished ? Colors.grey[400] : const Color(0xFF6B5A50), 
                                fontSize: 12, 
                                height: 1.3, 
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                          onTap: () {
                            Navigator.pushNamed(context, '/chat', arguments: kegiatanId);
                          },
                        ),
                      );
                    },
                  ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            if (index == _selectedIndex) return;
            if (index == 0) Navigator.pushReplacementNamed(context, '/home');
            if (index == 1) Navigator.pushReplacementNamed(context, '/add_event');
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
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.home_outlined, size: 28)), label: 'Beranda'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.add_circle_outline, size: 28)), label: 'Tambah'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.chat_bubble, size: 28)), label: 'Obrolan'),
            BottomNavigationBarItem(icon: Padding(padding: EdgeInsets.only(bottom: 4.0), child: Icon(Icons.person_outline, size: 28)), label: 'Profil'),
          ],
        ),
      ),
    );
  }

  IconData _getSportIcon(String category) {
    category = category.toLowerCase();
    if (category.contains('tennis')) return Icons.sports_tennis;
    if (category.contains('football') || category.contains('soccer')) return Icons.sports_soccer;
    if (category.contains('basketball')) return Icons.sports_basketball;
    if (category.contains('badminton')) return Icons.sports_handball;
    if (category.contains('esports') || category.contains('games')) return Icons.sports_esports;
    if (category.contains('social')) return Icons.people;
    return Icons.sports;
  }
}
