import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/group_service.dart';
import '../models/user_model.dart';
import '../models/group_model.dart';
import '../theme/app_theme.dart';
import '../screens/home_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/group_info_screen.dart';
import '../screens/group_screen.dart';
import '../screens/group_finance_screen.dart';
import '../screens/groupv_profile_screen.dart';
import '../screens/about_screen.dart'; 
import '../screens/export_data_screen.dart'; // Pastikan import ini tetap ada

class SiKawanSidebar extends StatefulWidget {
  final bool isInGroup;
  final String? currentGroupId;

  const SiKawanSidebar({
    super.key,
    this.isInGroup = false,
    this.currentGroupId,
  });

  @override
  State<SiKawanSidebar> createState() => _SiKawanSidebarState();
}

class _SiKawanSidebarState extends State<SiKawanSidebar> {
  final AuthService _auth = AuthService();
  final GroupService _groupService = GroupService();
  UserModel? _userModel;
  GroupModel? _groupModel;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = _auth.currentUser;
    if (user != null) {
      final userData = await _auth.getUserData(user.uid);
      if (mounted) setState(() => _userModel = userData);
    }

    if (widget.isInGroup && widget.currentGroupId != null) {
      final groupData = await _groupService.getGroupDetails(widget.currentGroupId!);
      if (mounted) setState(() => _groupModel = groupData);
    }
  }

  Widget _buildGradientIcon(IconData icon) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (Rect bounds) => AppColors.primaryGradient.createShader(bounds),
      child: Icon(icon, size: 24),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
            color: AppColors.bgSoft,
            child: widget.isInGroup ? _buildGroupHeader() : _buildUserHeader(),
          ),

          Divider(thickness: 3, height: 1, color: Colors.grey.shade300),

          // Menu Utama
          Expanded(
            child: widget.isInGroup ? _buildInGroupMenu() : _buildDefaultMenu(),
          ),

          // Footer Beranda
          const Divider(thickness: 2, height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
            child: _buildMenuItem(
              context,
              icon: Icons.home_rounded,
              title: "Beranda",
              onTap: () {
                Navigator.pop(context);
                Navigator.pushAndRemoveUntil(
                  context, 
                  MaterialPageRoute(builder: (context) => const HomeScreen()), 
                  (route) => false
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: Colors.white,
          backgroundImage: _userModel?.photoUrl != null ? NetworkImage(_userModel!.photoUrl!) : null,
          child: _userModel?.photoUrl == null ? const Icon(Icons.account_circle, size: 60, color: Colors.black87) : null,
        ),
        const SizedBox(height: 16),
        Text(
          _userModel?.name ?? "Memuat...",
          style: const TextStyle(color: Colors.black87, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5),
        ),
        const SizedBox(height: 4),
        Text(
          _userModel?.institution ?? "",
          style: const TextStyle(color: Colors.black54, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildGroupHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _groupModel?.name ?? "Memuat grup...",
          style: const TextStyle(color: Colors.black87, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5),
        ),
        const SizedBox(height: 8),
        Text(
          _groupModel?.description ?? "",
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.black54, fontSize: 13, fontWeight: FontWeight.w500, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildDefaultMenu() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      children: [
        _buildMenuItem(
          context,
          icon: Icons.person_rounded,
          title: "Profil",
          onTap: () {
            Navigator.pop(context);
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
          },
        ),
        _buildMenuItem(
          context,
          icon: Icons.info_rounded,
          title: "Tentang",
          onTap: () {
            Navigator.pop(context);
            Navigator.pushReplacement(
              context, 
              MaterialPageRoute(builder: (context) => const AboutScreen(isInGroup: false))
            );
          },
        ),
      ],
    );
  }

  Widget _buildInGroupMenu() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      children: [
        _buildMenuItem(
          context,
          icon: Icons.person_rounded,
          title: "Profil",
          onTap: () {
            Navigator.pop(context);
            if (widget.currentGroupId != null) {
              Navigator.pushReplacement(
                context, 
                MaterialPageRoute(
                  builder: (context) => GroupvProfileScreen(groupId: widget.currentGroupId!)
                )
              );
            }
          },
        ),
        _buildMenuItem(
          context,
          icon: Icons.info_rounded,
          title: "Tentang",
          onTap: () {
            Navigator.pop(context);
            Navigator.pushReplacement(
              context, 
              MaterialPageRoute(
                builder: (context) => AboutScreen(
                  isInGroup: true, 
                  groupId: widget.currentGroupId
                )
              )
            );
          },
        ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            "Menu grup",
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.1),
          ),
        ),
        _buildMenuItem(
          context,
          icon: Icons.info_outline_rounded,
          title: "Informasi grup",
          onTap: () {
            Navigator.pop(context);
            if (widget.currentGroupId != null) {
              Navigator.push(context, MaterialPageRoute(builder: (context) => GroupInfoScreen(groupId: widget.currentGroupId!)));
            }
          },
        ),
        const SizedBox(height: 8),
        _buildMenuItem(
          context,
          icon: Icons.assignment_rounded,
          title: "Kegiatan",
          onTap: () {
            Navigator.pop(context);
            if (widget.currentGroupId != null) {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => GroupScreen(groupId: widget.currentGroupId!)));
            }
          },
        ),
        const SizedBox(height: 8),
        _buildMenuItem(
          context,
          icon: Icons.account_balance_wallet_rounded,
          title: "Keuangan",
          onTap: () {
            Navigator.pop(context);
            if (widget.currentGroupId != null) {
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => GroupFinanceScreen(groupId: widget.currentGroupId!)));
            }
          },
        ),
        const SizedBox(height: 8),
        // PERBAIKAN: Mengembalikan Tombol Ekspor Data
        _buildMenuItem(
          context,
          icon: Icons.ios_share_rounded,
          title: "Ekspor Data",
          onTap: () {
            Navigator.pop(context);
            if (widget.currentGroupId != null) {
              Navigator.pushReplacement(
                context, 
                MaterialPageRoute(
                  builder: (context) => ExportDataScreen(groupId: widget.currentGroupId!)
                )
              );
            }
          },
        ),
      ],
    );
  }

  Widget _buildMenuItem(BuildContext context, {
    required IconData icon, 
    required String title, 
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: _buildGradientIcon(icon),
      title: Text(
        title, 
        style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black87),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: onTap,
    );
  }
}