import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class DoubleBackPopScope extends StatefulWidget {
  final Widget child;

  const DoubleBackPopScope({super.key, required this.child});

  @override
  State<DoubleBackPopScope> createState() => _DoubleBackPopScopeState();
}

class _DoubleBackPopScopeState extends State<DoubleBackPopScope> {
  DateTime? _lastPressedAt;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Mencegah navigasi back default di semua halaman
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final now = DateTime.now();
        // Cek jeda waktu tekan tombol back
        if (_lastPressedAt == null || 
            now.difference(_lastPressedAt!) > const Duration(seconds: 2)) {
          _lastPressedAt = now;

          // Menampilkan peringatan kepada pengguna
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("Tekan tombol back sekali lagi untuk keluar"),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              backgroundColor: AppColors.blue600.withValues(alpha: 0.8), // Standar modern
            ),
          );
        } else {
          // Menutup aplikasi secara paksa jika ditekan 2x dalam 2 detik
          SystemNavigator.pop();
        }
      },
      child: widget.child,
    );
  }
}