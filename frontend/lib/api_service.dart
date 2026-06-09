import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Ganti dengan IP server PHP Anda.
  // Jika Anda menjalankan flutter di Emulator Android, gunakan:
  // static const String baseUrl = 'http://10.0.2.2:8080/api';
  // static const String wsBaseUrl = 'ws://10.0.2.2:8081';
  // Tunnel untuk Backend API (CodeIgniter port 8080)
  static const String baseUrl = 'http://localhost:8080/api';
  // static const String baseUrl = 'https://wxqik-182-253-96-51.free.pinggy.net/api';
  static const String wsBaseUrl = 'ws://localhost:8081';

  // ==================== AUTH ====================

  /// Login: POST email & password, simpan sesi ke SharedPreferences
  static Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['user'] != null) {
      // Simpan sesi user ke local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('user_id', data['user']['id']);
      await prefs.setString('user_nama', data['user']['nama']);
      await prefs.setString('user_email', data['user']['email']);
      await prefs.setString('user_foto_profil', data['user']['foto_profil'] ?? '');
      await prefs.setString('user_favorite_sports', data['user']['favorite_sports'] ?? '');
      await prefs.setString('user_lokasi', data['user']['lokasi'] ?? '');
    }

    return {'statusCode': response.statusCode, 'body': data};
  }

  /// Register: POST nama, email, password, favorite_sports
  static Future<Map<String, dynamic>> register({
    required String nama,
    required String email,
    required String password,
    String favoriteSports = '',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'nama': nama,
        'email': email,
        'password': password,
        'favorite_sports': favoriteSports,
      }),
    );

    return {'statusCode': response.statusCode, 'body': jsonDecode(response.body)};
  }

  /// Ambil profil user dari server
  static Future<Map<String, dynamic>> getProfile(int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/auth/profile/$userId'),
    );
    return {'statusCode': response.statusCode, 'body': jsonDecode(response.body)};
  }

  /// Update Profile
  static Future<Map<String, dynamic>> updateProfile({
    required int id,
    String? nama,
    String? favoriteSports,
    String? lokasi,
    String? fotoProfil,
  }) async {
    final Map<String, dynamic> body = {'id': id};
    if (nama != null) body['nama'] = nama;
    if (favoriteSports != null) body['favorite_sports'] = favoriteSports;
    if (lokasi != null) body['lokasi'] = lokasi;
    if (fotoProfil != null) body['foto_profil'] = fotoProfil;

    final response = await http.post(
      Uri.parse('$baseUrl/auth/update_profile'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    
    final result = {'statusCode': response.statusCode, 'body': jsonDecode(response.body)};
    // Update local user data if successful
    if (response.statusCode == 200) {
      final user = result['body']['user'];
      final prefs = await SharedPreferences.getInstance();
      if (user['nama'] != null) await prefs.setString('user_nama', user['nama']);
      if (user['foto_profil'] != null) await prefs.setString('user_foto_profil', user['foto_profil']);
      if (user['favorite_sports'] != null) await prefs.setString('user_favorite_sports', user['favorite_sports']);
      if (user['lokasi'] != null) await prefs.setString('user_lokasi', user['lokasi']);
    }
    
    return result;
  }

  /// Logout: Hapus data sesi dari SharedPreferences
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  /// Cek apakah user sudah login
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey('user_id');
  }

  /// Ambil data user dari sesi lokal (SharedPreferences)
  static Future<Map<String, dynamic>> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'id': prefs.getInt('user_id') ?? 0,
      'nama': prefs.getString('user_nama') ?? '',
      'email': prefs.getString('user_email') ?? '',
      'foto_profil': prefs.getString('user_foto_profil') ?? '',
      'favorite_sports': prefs.getString('user_favorite_sports') ?? '',
      'lokasi': prefs.getString('user_lokasi') ?? '',
    };
  }

  // ==================== KEGIATAN ====================

  /// Ambil semua kegiatan (untuk halaman Home)
  static Future<Map<String, dynamic>> getAllKegiatan() async {
    final response = await http.get(
      Uri.parse('$baseUrl/kegiatan/read'),
    );
    return {'statusCode': response.statusCode, 'body': jsonDecode(response.body)};
  }

  /// Ambil detail kegiatan tertentu
  static Future<Map<String, dynamic>> getKegiatanDetail(int kegiatanId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/kegiatan/detail/$kegiatanId'),
    );
    return {'statusCode': response.statusCode, 'body': jsonDecode(response.body)};
  }

  /// Buat kegiatan baru (dari halaman Add Event)
  static Future<Map<String, dynamic>> createKegiatan({
    required int userId,
    required String judul,
    required String deskripsi,
    required String kategori,
    required String lokasi,
    required String jadwal,
    required String skillLevel,
    String? fotoTempat,
    int maxSlot = 4,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/kegiatan/create'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'judul': judul,
        'deskripsi': deskripsi,
        'kategori': kategori,
        'lokasi': lokasi,
        'jadwal': jadwal,
        'max_slot': maxSlot,
        'skill_level': skillLevel,
        'foto_tempat': fotoTempat,
      }),
    );
    return {'statusCode': response.statusCode, 'body': jsonDecode(response.body)};
  }

  /// Upload gambar ke server
  static Future<Map<String, dynamic>> uploadImage(String filePath) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload/image'));
    request.files.add(await http.MultipartFile.fromPath('image', filePath));
    
    final response = await request.send();
    final responseBody = await response.stream.bytesToString();
    
    return {'statusCode': response.statusCode, 'body': jsonDecode(responseBody)};
  }

  /// Ambil kegiatan milik user (untuk halaman Profile > My Activities)
  static Future<Map<String, dynamic>> getMyActivities(int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/kegiatan/my_activities/$userId'),
    );
    return {'statusCode': response.statusCode, 'body': jsonDecode(response.body)};
  }

  /// Bergabung ke kegiatan
  static Future<Map<String, dynamic>> joinKegiatan(int kegiatanId, int userId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/kegiatan/join'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'kegiatan_id': kegiatanId, 'user_id': userId}),
    );
    return {'statusCode': response.statusCode, 'body': jsonDecode(response.body)};
  }

  // ==================== CHAT ====================

  /// Ambil semua pesan chat untuk kegiatan tertentu
  static Future<Map<String, dynamic>> getChatMessages(int kegiatanId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/chat/read/$kegiatanId'),
    );
    return {'statusCode': response.statusCode, 'body': jsonDecode(response.body)};
  }

  /// Kirim pesan chat
  static Future<Map<String, dynamic>> sendChatMessage({
    required int kegiatanId,
    required int userId,
    required String message,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/chat/send'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'kegiatan_id': kegiatanId,
        'user_id': userId,
        'message': message,
      }),
    );
    return {'statusCode': response.statusCode, 'body': jsonDecode(response.body)};
  }
}
