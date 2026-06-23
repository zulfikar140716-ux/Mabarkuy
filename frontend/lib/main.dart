import 'package:flutter/material.dart';
import 'login_page.dart';
import 'register_page.dart';
import 'home_page.dart';
import 'detail_page.dart';
import 'add_event_page.dart';
import 'chat_page.dart';
import 'profile_page.dart';
import 'edit_profile_page.dart';
import 'edit_event_page.dart';
import 'chat_list_page.dart';

void main() {
  runApp(const MabarkuyApp());
}

class MabarkuyApp extends StatelessWidget {
  const MabarkuyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mabarkuy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.orange,
        fontFamily: 'Roboto', // Default font
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),
        '/home': (context) => const HomePage(),
        '/detail': (context) => const DetailPage(),
        '/add_event': (context) => const AddEventPage(),
        '/chat': (context) => const ChatPage(),
        '/profile': (context) => const ProfilePage(),
        '/edit_profile': (context) => const EditProfilePage(),
        '/edit_event': (context) => const EditEventPage(),
        '/chat_list': (context) => const ChatListPage(),
      },
    );
  }
}
