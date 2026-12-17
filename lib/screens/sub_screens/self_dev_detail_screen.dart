import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class SelfDevDetailScreen extends StatelessWidget {
  final Map<String, dynamic> reflection;

  const SelfDevDetailScreen({super.key, required this.reflection});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: const Text("Detail Refleksi", style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    reflection['title'] ?? "Tanpa Judul",
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Direfleksikan oleh: ${reflection['uploaderName'] ?? "Anggota SiKawan"}",
                    style: TextStyle(color: AppColors.blue600, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  const Divider(),
                  const SizedBox(height: 10),
                  SelectableText(
                    reflection['content'] ?? "",
                    style: const TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}