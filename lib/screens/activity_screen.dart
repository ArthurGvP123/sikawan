import 'package:flutter/material.dart';
import '../widgets/app_header.dart';
import '../widgets/app_sidebar.dart';
import '../theme/app_theme.dart';
import 'sub_screens/attendance_view.dart';
import 'sub_screens/documentation_view.dart';
import 'sub_screens/material_view.dart';
import 'sub_screens/notulensi_view.dart';
import 'sub_screens/self_dev_view.dart';

class ActivityScreen extends StatefulWidget {
  final String groupId;
  final String activityId;
  final String activityTitle;

  const ActivityScreen({
    super.key, 
    required this.groupId, 
    required this.activityId, 
    required this.activityTitle
  });

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  // Hanya mempertahankan state indeks untuk navigasi navbar
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    // 1. Definisikan List Halaman (Pages)
    final List<Widget> pages = [
      AttendanceView(
        groupId: widget.groupId, 
        activityId: widget.activityId, 
        activityTitle: widget.activityTitle
      ),
      DocumentationView(
        groupId: widget.groupId, 
        activityId: widget.activityId
      ),
      MaterialView(
        groupId: widget.groupId,
        activityId: widget.activityId
      ),
      NotulensiView(
        groupId: widget.groupId, 
        activityId: widget.activityId,
        activityTitle: widget.activityTitle,
      ),
      SelfDevView(
        groupId: widget.groupId, 
        activityId: widget.activityId,
        activityTitle: widget.activityTitle,
      ),
    ];

    // 2. Definisikan Item Navbar
    final List<BottomNavigationBarItem> navItems = [
      const BottomNavigationBarItem(
        icon: Icon(Icons.how_to_reg_rounded), 
        label: "Absensi"
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.camera_alt_rounded), 
        label: "Dokumen"
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.auto_stories_rounded), 
        label: "Materi"
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.description_rounded), 
        label: "Notulensi"
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.psychology_rounded), 
        label: "Refleksi"
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.bgSoft,
      appBar: SiKawanHeader(title: widget.activityTitle),
      drawer: SiKawanSidebar(isInGroup: true, currentGroupId: widget.groupId),
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08), 
              blurRadius: 20, 
              offset: const Offset(0, -5)
            )
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppColors.blue600,
          unselectedItemColor: Colors.grey.shade400,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold, 
            fontSize: 10
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500, 
            fontSize: 10
          ),
          items: navItems,
        ),
      ),
    );
  }
}