import 'package:flutter/material.dart';
import 'api_service.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/io.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<dynamic> _messages = [];
  int _totalParticipants = 0;
  int _currentUserId = 0;
  String _currentUserName = '';
  int _kegiatanId = 1;
  bool _isLoading = true;
  bool _isSending = false;
  bool _showEmojiPicker = false;
  bool _isFinished = false;
  WebSocketChannel? _channel;

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  Future<void> _initChat() async {
    final user = await ApiService.getCurrentUser();
    _currentUserId = int.tryParse(user['id'].toString()) ?? 0;
    _currentUserName = user['nama'] as String;

    // Ambil kegiatan_id dari route arguments
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args != null) {
        _kegiatanId = int.tryParse(args.toString()) ?? 1;
      }
      _loadMessages();
      _connectWebSocket();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _connectWebSocket() {
    try {
      _channel = IOWebSocketChannel.connect(
        Uri.parse(ApiService.wsBaseUrl),
        headers: {'X-Tunnel-Skip-AntiPhishing-Page': 'true'},
      );
      _channel!.stream.listen((message) {
        final data = jsonDecode(message);
        if (data['kegiatan_id'] == _kegiatanId) {
          setState(() {
            // Mencegah duplikasi pesan (karena pengirim juga akan menambahkannya secara lokal)
            if (!_messages.any((m) => m['id'] == data['id'])) {
              _messages.add(data);
            }
          });
          _scrollToBottom();
        }
      }, onError: (error) {
        print("WebSocket Error: $error");
      }, onDone: () {
        print("WebSocket Closed");
      });
    } catch (e) {
      print("WebSocket Connection Failed: $e");
    }
  }

  Future<void> _loadMessages() async {
    try {
      final result = await ApiService.getChatMessages(_kegiatanId);
      if (result['statusCode'] == 200) {
        setState(() {
          _messages = result['body']['messages'] ?? [];
          _totalParticipants = result['body']['total_participants'] ?? 0;
          _isFinished = result['body']['is_finished'] ?? false;
          _isLoading = false;
        });
        _scrollToBottom();
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      // API call to save in database
      final result = await ApiService.sendChatMessage(
        kegiatanId: _kegiatanId,
        userId: _currentUserId,
        message: text,
      );

      if (result['statusCode'] == 201) {
        final chatData = result['body']['chat'];
        
        // Langsung tambahkan ke layar secara lokal agar instan
        setState(() {
          if (!_messages.any((m) => m['id'] == chatData['id'])) {
            _messages.add(chatData);
          }
        });
        _scrollToBottom();

        // Broadcast via WebSocket untuk pengguna lain
        if (_channel != null) {
          try {
            _channel!.sink.add(jsonEncode(chatData));
          } catch (e) {
            print("Gagal mengirim ke WebSocket: $e");
          }
        }
      }
    } catch (e) {
      // Tampilkan error tapi tetap lanjutkan
    }
    setState(() => _isSending = false);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _channel?.sink.close();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFFFF6B00);
    const Color bgColor = Color(0xFFF9F9FB);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        shadowColor: Colors.black.withOpacity(0.1),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF333333)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Group Chat', style: TextStyle(color: Color(0xFF1A1A1A), fontSize: 18, fontWeight: FontWeight.bold)),
                if (_isFinished) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Selesai',
                      style: TextStyle(color: Colors.black87, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            ),
            Text(
              _isFinished 
                  ? 'Obrolan ditutup' 
                  : '$_totalParticipants participants active', 
              style: TextStyle(
                color: _isFinished ? Colors.grey : const Color(0xFF008955), 
                fontSize: 12, 
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.info_outline, color: Color(0xFF4A4A4A)), onPressed: () {}),
          IconButton(icon: const Icon(Icons.refresh, color: Color(0xFF4A4A4A)), onPressed: _loadMessages),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: primaryColor))
                : _messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            const Text('Belum ada pesan', style: TextStyle(color: Color(0xFF6B5A50), fontSize: 16)),
                            const SizedBox(height: 8),
                            const Text('Jadilah yang pertama menyapa! 👋', style: TextStyle(color: Color(0xFF9A9A9A), fontSize: 13)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isMe = msg['user_id'] == _currentUserId;
                          final time = _formatTime(msg['created_at'] ?? '');

                          if (isMe) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: _buildMyMessage(text: msg['message'], time: time),
                            );
                          } else {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: _buildOtherMessage(
                                name: msg['sender_nama'] ?? 'User',
                                avatarUrl: (msg['foto_profil'] != null && msg['foto_profil'].toString().isNotEmpty) ? msg['foto_profil'] : null,
                                text: msg['message'],
                                time: time,
                              ),
                            );
                          }
                        },
                      ),
          ),
          
          if (_showEmojiPicker && !_isFinished) _buildEmojiPicker(),
          // 3. Input Message
          _buildMessageInput(primaryColor),
        ],
      ),
    );
  }

  String _formatTime(String datetime) {
    try {
      final dt = DateTime.parse(datetime);
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    } catch (e) {
      return '';
    }
  }

  bool _isImageMessage(String text) {
    return text.startsWith('http') && (
      text.contains('/uploads/') || 
      text.endsWith('.jpg') || 
      text.endsWith('.png') || 
      text.endsWith('.jpeg') || 
      text.endsWith('.gif')
    );
  }

  Widget _buildMessageContent(String text, Color textColor) {
    if (_isImageMessage(text)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          text,
          fit: BoxFit.cover,
          headers: const {'X-Tunnel-Skip-AntiPhishing-Page': 'true'},
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Padding(
              padding: EdgeInsets.all(12.0),
              child: SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return const Icon(Icons.broken_image, size: 40);
          },
        ),
      );
    }
    return Text(text, style: TextStyle(color: textColor, fontSize: 14, height: 1.4));
  }

  // Pesan dari orang lain
  Widget _buildOtherMessage({required String name, required String? avatarUrl, required String text, required String time}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        CircleAvatar(
          radius: 16, 
          backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty ? NetworkImage(avatarUrl, headers: const {'X-Tunnel-Skip-AntiPhishing-Page': 'true'}) : null,
          child: (avatarUrl == null || avatarUrl.isEmpty) ? const Icon(Icons.person, size: 20, color: Colors.grey) : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 6),
                child: Text(name, style: const TextStyle(color: Color(0xFF6B5A50), fontSize: 12, fontWeight: FontWeight.bold)),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16), bottomRight: Radius.circular(16), bottomLeft: Radius.circular(4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildMessageContent(text, const Color(0xFF1A1A1A)),
                    const SizedBox(height: 6),
                    Align(alignment: Alignment.bottomRight, child: Text(time, style: const TextStyle(color: Color(0xFFA0A0A0), fontSize: 10, fontWeight: FontWeight.w500))),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 48),
      ],
    );
  }

  // Pesan dari saya
  Widget _buildMyMessage({required String text, required String time}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(width: 48),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFF0055FF),
              borderRadius: BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16), bottomLeft: Radius.circular(16), bottomRight: Radius.circular(4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMessageContent(text, Colors.white),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(time, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 10, fontWeight: FontWeight.w500)),
                    const SizedBox(width: 4),
                    const Icon(Icons.done_all, color: Colors.white, size: 14),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickAndSendImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 40,
    );
    if (pickedFile == null) return;

    setState(() => _isSending = true);
    try {
      final uploadResult = await ApiService.uploadImage(pickedFile.path);
      if (uploadResult['statusCode'] == 201 || uploadResult['statusCode'] == 200) {
        final String imageUrl = uploadResult['body']['url'];
        _messageController.text = imageUrl;
        await _sendMessage();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengunggah foto.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error mengunggah foto: $e')),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }

  Widget _buildEmojiPicker() {
    final List<String> emojis = ['👋', '👍', '😂', '🔥', '❤️', '👏', '⚽', '🏸', '🏀', '🎮', '🍕', '🍻'];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: emojis.map((emoji) {
          return GestureDetector(
            onTap: () {
              final text = _messageController.text;
              _messageController.text = text + emoji;
              _messageController.selection = TextSelection.fromPosition(
                TextPosition(offset: _messageController.text.length),
              );
            },
            child: Text(
              emoji,
              style: const TextStyle(fontSize: 26),
            ),
          );
        }).toList(),
      ),
    );
  }

  // Input bar
  Widget _buildMessageInput(Color primaryColor) {
    if (_isFinished) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        color: Colors.grey[200],
        child: const SafeArea(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, color: Colors.grey, size: 20),
              SizedBox(width: 8),
              Text(
                'Mabar ini telah selesai. Obrolan ditutup.',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, -2))],
      ),
      child: SafeArea(
        child: Row(
          children: [
            GestureDetector(
              onTap: _pickAndSendImage,
              child: const Icon(Icons.add_circle_outline, color: Color(0xFF6B5A50), size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: const Color(0xFFF2F2F2), borderRadius: BorderRadius.circular(24)),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(hintText: 'Type a message...', hintStyle: TextStyle(color: Color(0xFFA0A0A0)), border: InputBorder.none),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _showEmojiPicker = !_showEmojiPicker;
                        });
                      },
                      child: Icon(
                        _showEmojiPicker ? Icons.keyboard : Icons.sentiment_satisfied_alt,
                        color: const Color(0xFF0055FF),
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                child: _isSending
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
