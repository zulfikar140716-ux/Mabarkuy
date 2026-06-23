import 'package:flutter/material.dart';
import 'api_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _agreeToTerms = false;
  bool _isLoading = false;
  
  // Menyimpan data olahraga yang dipilih
  final Set<String> _selectedSports = {};

  Future<void> _handleRegister() async {
    final nama = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (nama.isEmpty || email.isEmpty || password.isEmpty) {
      _showSnackBar('Mohon lengkapi semua data.');
      return;
    }
    if (!_agreeToTerms) {
      _showSnackBar('Anda harus menyetujui syarat & ketentuan.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await ApiService.register(
        nama: nama,
        email: email,
        password: password,
        favoriteSports: _selectedSports.join(', '),
      );
      setState(() => _isLoading = false);

      if (result['statusCode'] == 201) {
        _showSnackBar('Registrasi berhasil! Silakan login.');
        if (!mounted) return;
        Navigator.pop(context); // Kembali ke halaman Login
      } else {
        _showSnackBar(result['body']['message'] ?? 'Registrasi gagal.');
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
        backgroundColor: const Color(0xFFD35400),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  final List<Map<String, dynamic>> _sportsOptions = [
    {'name': 'Tennis', 'icon': Icons.sports_tennis},
    {'name': 'Football', 'icon': Icons.sports_soccer},
    {'name': 'Basketball', 'icon': Icons.sports_basketball},
    {'name': 'Badminton', 'icon': Icons.sports_tennis}, // Flutter tidak memiliki icon badminton spesifik, kita gunakan tennis
    {'name': 'E-sports', 'icon': Icons.sports_esports},
    {'name': 'Board Games', 'icon': Icons.casino}, // casino adalah icon dadu di material icon
    {'name': 'Social Hangouts', 'icon': Icons.groups},
  ];

  @override
  Widget build(BuildContext context) {
    // Definisi warna yang sesuai dengan palet dari gambar
    const Color primaryColor = Color(0xFFD35400); // Warna Oranye/Coklat pada tombol dan teks
    const Color textColor = Color(0xFF3B3B3B);
    const Color greyText = Color(0xFF6B6B6B);
    const Color inputBackground = Color(0xFFF2F2F2); // Abu-abu terang untuk kolom input
    const Color chipBorderColor = Color(0xFFDABFB0); // Warna border coklat muda untuk chips

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Logo Section
              Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(Icons.search, color: primaryColor, size: 36),
                      Positioned(
                        bottom: 0,
                        right: 2,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Mabarkuy',
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),
              
              // 2. Header Texts
              const Text(
                'Create an Account',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Ready to hit the court? Fill in your details\nbelow to join the community.',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF7A6B63), // Warna teks subjudul yang sedikit kecoklatan/abu-abu
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 32),
              
              // 3. Form Input Fields
              _buildInputLabel('Full Name'),
              _buildTextField(
                hintText: 'John Doe',
                icon: Icons.person_outline,
                backgroundColor: inputBackground,
                controller: _nameController,
              ),
              const SizedBox(height: 20),
              
              _buildInputLabel('Email Address'),
              _buildTextField(
                hintText: 'john@example.com',
                icon: Icons.mail_outline,
                backgroundColor: inputBackground,
                keyboardType: TextInputType.emailAddress,
                controller: _emailController,
              ),
              const SizedBox(height: 20),
              
              _buildInputLabel('Password'),
              _buildTextField(
                hintText: '••••••••',
                icon: Icons.lock_outline,
                backgroundColor: inputBackground,
                obscureText: _obscurePassword,
                controller: _passwordController,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                    color: const Color(0xFF909090),
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
              const SizedBox(height: 28),
              
              // 4. Favorite Sports Chips
              _buildInputLabel('Favorite Sports'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12.0,
                runSpacing: 16.0,
                children: _sportsOptions.map((sport) {
                  final bool isSelected = _selectedSports.contains(sport['name']);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedSports.remove(sport['name']);
                        } else {
                          _selectedSports.add(sport['name']);
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? primaryColor.withOpacity(0.1) : Colors.white,
                        border: Border.all(
                          color: isSelected ? primaryColor : chipBorderColor,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            sport['icon'] as IconData,
                            size: 18,
                            color: isSelected ? primaryColor : const Color(0xFF5A4D45),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            sport['name'] as String,
                            style: TextStyle(
                              color: isSelected ? primaryColor : const Color(0xFF5A4D45),
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 40),
              
              // 5. Terms and Conditions Checkbox
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _agreeToTerms,
                      onChanged: (value) {
                        setState(() {
                          _agreeToTerms = value ?? false;
                        });
                      },
                      activeColor: primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      side: const BorderSide(color: Colors.grey, width: 1.5),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: RichText(
                      text: const TextSpan(
                        style: TextStyle(color: textColor, fontSize: 13, height: 1.5, fontWeight: FontWeight.w500),
                        children: [
                          TextSpan(text: 'I agree to the '),
                          TextSpan(
                            text: 'Terms of Service',
                            style: TextStyle(
                              color: Color(0xFF2B70C9), // Warna biru untuk tautan
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(text: ' and '),
                          TextSpan(
                            text: 'Privacy Policy',
                            style: TextStyle(
                              color: Color(0xFF2B70C9),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(text: '. I\'m\nready to play fair.'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              
              // 6. Sign Up Button
              ElevatedButton(
                onPressed: _isLoading ? null : _handleRegister,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 56),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 24, width: 24,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Sign Up', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward, size: 22),
                        ],
                      ),
              ),
              const SizedBox(height: 32),
              
              // 7. Log In Link
              Center(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context); // Kembali ke halaman Login
                  },
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(color: greyText, fontSize: 16, fontWeight: FontWeight.w500),
                      children: [
                        TextSpan(text: 'Already have an account? '),
                        TextSpan(
                          text: 'Log In',
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // Helper method untuk membuat label input
  Widget _buildInputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0, left: 4.0),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF333333),
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
    );
  }

  // Helper method untuk membuat text field
  Widget _buildTextField({
    required String hintText,
    required IconData icon,
    required Color backgroundColor,
    bool obscureText = false,
    TextInputType? keyboardType,
    TextEditingController? controller,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Color(0xFF909090), fontWeight: FontWeight.w500),
        prefixIcon: Icon(icon, color: const Color(0xFF909090), size: 22),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: backgroundColor,
        contentPadding: const EdgeInsets.symmetric(vertical: 18.0),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
