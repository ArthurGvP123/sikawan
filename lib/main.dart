import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // IMPORT INI YANG HARUS DITAMBAHKAN
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/register_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inisialisasi Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // Memuat file konfigurasi keamanan .env
  await dotenv.load(fileName: ".env"); 
  
  runApp(const SiKawanApp());
}

class SiKawanApp extends StatelessWidget {
  const SiKawanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SiKawan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // Gerbang utama aplikasi tetap melalui SplashScreen
      home: const SplashScreen(), 
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();

    return StreamBuilder<User?>(
      stream: auth.authStateChanges,
      builder: (context, snapshot) {
        // Menangani kondisi saat status autentikasi sedang dimuat
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        // 1. Jika tidak ada user login, arahkan ke LoginScreen
        if (user == null) {
          return const LoginScreen();
        }

        // 2. Jika user login, cek kelengkapan profil di Firestore
        return FutureBuilder<bool>(
          future: auth.isProfileComplete(user.uid),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            // Jika profil lengkap, tampilkan HomeScreen
            if (profileSnapshot.data == true) {
              return const HomeScreen();
            }

            // Jika profil belum lengkap (misal baru daftar), paksa ke RegisterScreen
            return RegisterScreen(
              preFillEmail: user.email,
              preFillName: user.displayName,
              isGoogleRedirect: true,
            );
          },
        );
      },
    );
  }
}