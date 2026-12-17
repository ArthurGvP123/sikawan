import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/subtle_background.dart'; // Import widget background animasi
import 'home_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Latar belakang putih bersih tetap dijaga
      body: Stack(
        children: [
          // Latar belakang animasi halus
          const SubtleAnimatedBackground(),
          
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  
                  // SEKSI LOGO: Micro-animation scale & fade
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.bgSoft,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 0),
                          )
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/Logo.png',
                        width: 100,
                        height: 100,
                      ),
                    )
                    .animate()
                    .fadeIn(duration: 800.ms, curve: Curves.easeOut)
                    .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1)),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // SEKSI HEADER: Tipografi modern dengan letter spacing
                  Column(
                    children: [
                      Text(
                        "SELAMAT DATANG DI",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.blue600.withValues(alpha: 0.6),
                          letterSpacing: 3,
                        ),
                      ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.5, end: 0),
                      
                      const SizedBox(height: 12),
                      
                      const Text(
                        "SiKawan",
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          color: Colors.black87,
                          letterSpacing: -1.5,
                          height: 1,
                        ),
                      ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.3, end: 0),
                      
                      const SizedBox(height: 8),
                      
                      const Text(
                        "Sistem Informasi Kegiatan dan Wawasan",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.blue600,
                        ),
                      ).animate().fadeIn(delay: 800.ms).slideY(begin: 0.3, end: 0),
                    ],
                  ),
                  
                  const Spacer(),
                  
                  // SEKSI DESKRIPSI: Rapi dengan line height yang nyaman
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: const Text(
                      "Sistem informasi administrasi berbasis teknologi yang dirancang untuk mendukung pengelolaan kegiatan Kelompok Kerja Guru (KKG) secara lebih tertib, transparan, dan terintegrasi.\n\nSiKawan membantu guru dalam mengelola administrasi, dokumentasi, serta berbagi wawasan dalam satu sistem yang praktis dan efisien.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.6,
                        color: Colors.black45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ).animate().fadeIn(delay: 1000.ms),
                  
                  const Spacer(flex: 2),
                  
                  // SEKSI ACTION: Button yang simetris dan menonjol
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: SiKawanButton(
                      text: "Mulai",
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (context) => const HomeScreen()),
                        );
                      },
                    ),
                  ).animate().fadeIn(delay: 1200.ms).slideY(begin: 0.8, end: 0),
                  
                  const SizedBox(height: 10),
                  
                  // Micro-text footer
                  const Text(
                    "v2.1 Stable Release",
                    style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold),
                  ).animate().fadeIn(delay: 1400.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}