import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../widgets/subtle_background.dart';
import '../widgets/double_back_pop_scope.dart'; // Import Wrapper
import '../main.dart'; 

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 3500), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const AuthWrapper()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DoubleBackPopScope( // Implementasi Wrapper
      child: Scaffold(
        backgroundColor: AppColors.bgSoft,
        body: Stack(
          children: [
            const SubtleAnimatedBackground(),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.2),
                    Colors.transparent,
                    AppColors.blue600.withValues(alpha: 0.05),
                  ],
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/LogoSplash.png',
                    width: 140, 
                    height: 140,
                  )
                  .animate()
                  .fadeIn(duration: 1000.ms)
                  .scale(begin: const Offset(0.7, 0.7), curve: Curves.easeOutBack, duration: 1000.ms),
                  const SizedBox(height: 24),
                  Text(
                    "SiKawan",
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w900,
                      color: AppColors.blue600,
                      letterSpacing: -2.5,
                    ),
                  )
                  .animate()
                  .fadeIn(duration: 1000.ms, delay: 300.ms)
                  .scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack, duration: 1000.ms)
                  .shimmer(delay: 1800.ms, duration: 1500.ms, color: AppColors.green500.withValues(alpha: 0.4)),
                  const SizedBox(height: 12),
                  Text(
                    "Kawan Guru Indonesia",
                    style: TextStyle(
                      color: Colors.black38,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2.5,
                    ),
                  )
                  .animate()
                  .fadeIn(delay: 1000.ms, duration: 800.ms)
                  .slideY(begin: 0.5, end: 0),
                ],
              ),
            ),
            Positioned(
              bottom: 80,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 30,
                  height: 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      backgroundColor: AppColors.blue600.withValues(alpha: 0.1),
                      color: AppColors.blue600,
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 2200.ms),
            ),
          ],
        ),
      ),
    );
  }
}