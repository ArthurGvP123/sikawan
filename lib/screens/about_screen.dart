import 'package:flutter/material.dart';
import '../widgets/app_header.dart';
import '../widgets/app_sidebar.dart';
import '../theme/app_theme.dart';

class AboutScreen extends StatelessWidget {
  final bool isInGroup;
  final String? groupId;

  const AboutScreen({super.key, this.isInGroup = false, this.groupId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgSoft,
      appBar: const SiKawanHeader(title: "Tentang"),
      drawer: SiKawanSidebar(isInGroup: isInGroup, currentGroupId: groupId),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // SEKSI PENGEMBANG PERTAMA
            const Text(
              "Profil Peneliti I",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/Dista.png',
                      width: 140,
                      height: 180,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "Dhimas Adista, S.Pd.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Pengembang Aplikasi",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.blue600,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(),
                  ),
                  const Text(
                    "Dhimas Adista, S.Pd. merupakan mahasiswa Magister Pendidikan Olahraga di Universitas Negeri Semarang (UNNES) sekaligus guru Pendidikan Jasmani, Olahraga, dan Kesehatan (PJOK) di tingkat sekolah dasar. Ia juga aktif dalam kegiatan KKG (Kelompok Kerja Guru) sebagai bagian dari upaya peningkatan profesionalisme dan kolaborasi antar pendidik.\n\nSebagai akademisi dan praktisi pendidikan, Dhimas memiliki minat yang kuat dalam pengembangan inovasi pembelajaran serta pemanfaatan teknologi untuk mendukung efektivitas kegiatan sekolah. Salah satu karya inovatifnya adalah Sikawan (Sistem Informasi Kegiatan dan Wawasan), sebuah aplikasi yang dirancang untuk membantu pengelolaan kegiatan sekolah sekaligus menjadi media informasi dan pengembangan wawasan secara sistematis, efektif, dan terintegrasi.\n\nMelalui pengembangan aplikasi Sikawan, Dhimas berkomitmen untuk menghadirkan solusi digital yang adaptif, edukatif, dan relevan dengan kebutuhan sekolah di era transformasi teknologi, serta memberikan kontribusi nyata dalam mendukung peningkatan mutu pendidikan melalui forum KKG.",
                    textAlign: TextAlign.justify,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // SEKSI PENELITI KEDUA (TAMBAHAN BARU)
            const Text(
              "Profil Peneliti II",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/Dosen.png',
                      width: 140,
                      height: 180,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "Dr. Ranu Baskora Aji Putra, S.Pd., M.Pd.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Pembimbing Akademik",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.blue600,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(),
                  ),
                  const Text(
                    "Dr. Ranu Baskora Aji Putra, S.Pd., M.Pd. merupakan dosen di bidang pendidikan olahraga di Universitas Negeri Semarang (UNNES). Beliau memiliki kompetensi dalam pengembangan ilmu pendidikan jasmani, olahraga, serta inovasi pembelajaran berbasis penelitian dan teknologi.\n\nSebagai akademisi, Dr. Ranu Baskora Aji Putra aktif dalam kegiatan pendidikan, penelitian, serta pembinaan mahasiswa dalam pengembangan karya ilmiah dan inovasi di bidang pendidikan olahraga. Melalui perannya sebagai dosen pembimbing, beliau memberikan arahan dan pendampingan dalam pengembangan berbagai karya inovatif mahasiswa, termasuk pengembangan sistem informasi dan media yang mendukung peningkatan kualitas pendidikan.\n\nDengan pengalaman akademik dan penelitian yang dimiliki, beliau berkomitmen untuk terus mendorong lahirnya inovasi yang dapat memberikan kontribusi nyata bagi perkembangan ilmu pengetahuan, khususnya dalam bidang pendidikan jasmani dan olahraga.",
                    textAlign: TextAlign.justify,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // SEKSI APLIKASI
            const Text(
              "Tentang Aplikasi",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'assets/images/Logo.png',
                    width: 60,
                    height: 60,
                  ),
                  const SizedBox(width: 20),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Sikawan",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.black87,
                          ),
                        ),
                        Text(
                          "(Sistem Informasi Kegiatan dan Wawasan)",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.blue600,
                          ),
                        ),
                        SizedBox(height: 12),
                        Text(
                          "Sistem informasi administrasi berbasis teknologi yang dirancang untuk mendukung pengelolaan kegiatan Kelompok Kerja Guru (KKG) secara lebih tertib, transparan, dan terintegrasi.\n\nSikawan membantu guru dalam mengelola administrasi, dokumentasi, serta berbagi wawasan dalam satu sistem yang praktis dan efisien.",
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}