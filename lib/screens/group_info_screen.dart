import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/group_service.dart';
import '../services/auth_service.dart';
import '../models/group_model.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/custom_button.dart';
import '../screens/home_screen.dart';

class GroupInfoScreen extends StatefulWidget {
  final String groupId;
  const GroupInfoScreen({super.key, required this.groupId});

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  final GroupService _groupService = GroupService();
  final AuthService _auth = AuthService();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _searchController = TextEditingController();

  GroupModel? _group;
  String? _myRole;
  String _searchQuery = "";
  bool _isEditing = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final user = _auth.currentUser;
    final group = await _groupService.getGroupDetails(widget.groupId);
    if (user != null && group != null) {
      final role = await _groupService.getUserRole(widget.groupId, user.uid);
      if (mounted) {
        setState(() {
          _group = group;
          _myRole = role;
          _nameController.text = group.name;
          _descController.text = group.description;
          _isLoading = false;
        });
      }
    }
  }

  void _handleLeaveGroup() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    setState(() => _isLoading = true);
    
    int totalMembers = await _groupService.getTotalMemberCount(widget.groupId);

    // Cek mounted menggunakan konteks utama
    if (!context.mounted) return;

    if (totalMembers <= 1) {
      setState(() => _isLoading = false);
      _showConfirmDeleteGroupDialog();
      return;
    }

    if (_myRole == 'Admin') {
      int adminCount = await _groupService.getAdminCount(widget.groupId);
      
      if (!context.mounted) return;

      if (adminCount <= 1) {
        setState(() => _isLoading = false);
        _showErrorDialog("Anda adalah satu-satunya admin. Harap promosikan anggota lain menjadi admin sebelum keluar.");
        return;
      }
    }

    setState(() => _isLoading = false);
    _showConfirmLeaveDialog(uid);
  }

  void _showConfirmDeleteGroupDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog( // Gunakan dialogContext
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Hapus grup", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Anda adalah anggota terakhir. Jika anda keluar, grup ini akan dihapus secara permanen. Lanjutkan?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext), 
            child: const Text("Batal", style: TextStyle(color: Colors.grey))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent, 
              foregroundColor: Colors.white, 
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
            ),
            onPressed: () async {
              Navigator.pop(dialogContext); // Tutup dialog
              setState(() => _isLoading = true);
              final success = await _groupService.deleteGroup(widget.groupId);
              
              // Gunakan mounted check dari State untuk konteks utama
              if (!mounted) return;

              if (success) {
                Navigator.pushAndRemoveUntil(
                  context, 
                  MaterialPageRoute(builder: (context) => const HomeScreen()), 
                  (route) => false
                );
              } else {
                setState(() => _isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Gagal menghapus grup"))
                );
              }
            },
            child: const Text("Ya, hapus"),
          ),
        ],
      ),
    );
  }

  void _showConfirmLeaveDialog(String uid) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog( // Gunakan dialogContext
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Keluar Grup", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Apakah anda yakin ingin keluar dari grup ini?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext), 
            child: const Text("Batal", style: TextStyle(color: Colors.grey))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent, 
              foregroundColor: Colors.white, 
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _isLoading = true);
              final success = await _groupService.leaveGroup(widget.groupId, uid);
              
              if (!mounted) return;

              if (success) {
                Navigator.pushAndRemoveUntil(
                  context, 
                  MaterialPageRoute(builder: (context) => const HomeScreen()), 
                  (route) => false
                );
              } else {
                setState(() => _isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Gagal keluar dari grup"))
                );
              }
            },
            child: const Text("Ya, keluar"),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Perhatian", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Mengerti", style: TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  void _showMemberOptions(Map<String, dynamic> member) {
    final String targetUid = member['uid'];
    final String targetRole = member['role'];
    final String targetName = member['name'];
    if (targetUid == _auth.currentUser?.uid) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (modalContext) => SafeArea( // Gunakan modalContext
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(targetName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 20),
              if (targetRole == 'Anggota') ...[
                ListTile(
                  leading: const Icon(Icons.keyboard_double_arrow_up_rounded, color: Colors.green),
                  title: const Text("Promosikan jadi admin", style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () async {
                    Navigator.pop(modalContext);
                    _updateRole(targetUid, 'Admin');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.person_remove_rounded, color: Colors.redAccent),
                  title: const Text("Keluarkan dari grup", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.redAccent)),
                  onTap: () async {
                    Navigator.pop(modalContext);
                    _kickMember(targetUid, targetName);
                  },
                ),
              ] else
                ListTile(
                  leading: const Icon(Icons.keyboard_double_arrow_down_rounded, color: Colors.orange),
                  title: const Text("Turunkan jadi anggota", style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () async {
                    Navigator.pop(modalContext);
                    _updateRole(targetUid, 'Anggota');
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _kickMember(String uid, String name) async {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog( // Gunakan dialogContext
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Konfirmasi", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text("Apakah anda yakin ingin mengeluarkan $name dari grup?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext), 
            child: const Text("Batal", style: TextStyle(color: Colors.grey))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent, 
              foregroundColor: Colors.white, 
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _isLoading = true);
              final success = await _groupService.leaveGroup(widget.groupId, uid);
              
              if (!mounted) return;

              setState(() => _isLoading = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(success ? "$name telah dikeluarkan" : "Gagal mengeluarkan anggota"))
              );
            },
            child: const Text("Ya, keluarkan"),
          ),
        ],
      ),
    );
  }

  Future<void> _updateRole(String uid, String newRole) async {
    setState(() => _isLoading = true);
    final success = await _groupService.updateMemberRole(widget.groupId, uid, newRole);
    
    if (!mounted) return;

    setState(() => _isLoading = false);
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal memperbarui peran"))
      );
    }
  }

  Future<void> _saveChanges() async {
    if (_nameController.text.isEmpty) return;
    setState(() => _isLoading = true);
    final success = await _groupService.updateGroupInfo(
      widget.groupId, 
      name: _nameController.text.trim(), 
      description: _descController.text.trim()
    );
    
    if (!mounted) return;

    setState(() { _isEditing = false; _isLoading = false; });
    if (success) _fetchData();
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = _myRole == 'Admin';

    return Scaffold(
      backgroundColor: AppColors.bgSoft,
      appBar: const SiKawanHeader(title: "Informasi Grup"),
      drawer: SiKawanSidebar(isInGroup: true, currentGroupId: widget.groupId),
      body: _isLoading 
      ? const Center(child: CircularProgressIndicator())
      : SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white, 
                  borderRadius: BorderRadius.circular(24), 
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 20
                    )
                  ]
                ),
                child: Column(
                  children: [
                    _buildField("Nama grup", _nameController, enabled: _isEditing),
                    const SizedBox(height: 16),
                    _buildField("Deskripsi", _descController, enabled: _isEditing),
                    const SizedBox(height: 16),
                    _buildIdField(),
                  ],
                ),
              ).animate().fadeIn().slideY(begin: 0.1, end: 0),
              
              const SizedBox(height: 16),

              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  side: const BorderSide(color: Colors.redAccent, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _handleLeaveGroup,
                icon: const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20),
                label: const Text("Keluar Grup", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              ),

              const SizedBox(height: 24),
              if (isAdmin) ...[
                if (!_isEditing)
                  SiKawanButton(text: "Edit Informasi Grup", onPressed: () => setState(() => _isEditing = true))
                else
                  Row(children: [
                    Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(55), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), onPressed: () => setState(() => _isEditing = false), child: const Text("Batal", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)))),
                    const SizedBox(width: 12),
                    Expanded(child: SiKawanButton(text: "Simpan", onPressed: _saveChanges)),
                  ]),
                const SizedBox(height: 32),
              ],

              const Text("Anggota", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: -0.5)),
              const SizedBox(height: 12),
              
              TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                decoration: InputDecoration(
                  hintText: "Cari nama anggota...",
                  prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              
              const SizedBox(height: 8),
              const Divider(thickness: 1),
              const SizedBox(height: 8),

              StreamBuilder<List<Map<String, dynamic>>>(
                stream: _groupService.getGroupMembers(widget.groupId),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  
                  final members = snapshot.data!.where((m) => 
                    m['name'].toString().toLowerCase().contains(_searchQuery)
                  ).toList();

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: members.length,
                    itemBuilder: (context, index) {
                      final m = members[index];
                      final bool isMemberAdmin = m['role'] == 'Admin';
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: isMemberAdmin ? const EdgeInsets.all(2) : EdgeInsets.zero,
                        decoration: BoxDecoration(
                          gradient: isMemberAdmin ? AppColors.primaryGradient : null,
                          borderRadius: BorderRadius.circular(16),
                          border: isMemberAdmin ? null : Border.all(color: Colors.grey.shade200),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(isMemberAdmin ? 14 : 16),
                          ),
                          child: ListTile(
                            onTap: isAdmin ? () => _showMemberOptions(m) : null,
                            leading: CircleAvatar(
                              backgroundColor: AppColors.bgSoft,
                              backgroundImage: m['photoUrl'] != null ? NetworkImage(m['photoUrl']) : null,
                              child: m['photoUrl'] == null ? const Icon(Icons.person, color: Colors.grey) : null,
                            ),
                            title: Text(m['name'] ?? "User", style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(m['institution'] ?? "-", style: const TextStyle(fontSize: 12)),
                            trailing: isMemberAdmin 
                            ? ShaderMask(
                                shaderCallback: (bounds) => AppColors.primaryGradient.createShader(bounds),
                                child: const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 22),
                              )
                            : null,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, {required bool enabled}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
      const SizedBox(height: 6),
      TextField(controller: controller, enabled: enabled, style: TextStyle(fontWeight: FontWeight.w600, color: enabled ? Colors.black : Colors.grey.shade700), decoration: InputDecoration(filled: !enabled, fillColor: enabled ? Colors.white : AppColors.bgSoft, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)))),
    ]);
  }

  Widget _buildIdField() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text("Kode akses (ID)", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(color: AppColors.bgSoft, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Expanded(child: Text(_group?.groupId ?? "-", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 2))),
          IconButton(icon: const Icon(Icons.copy_rounded, size: 20, color: AppColors.blue600), onPressed: () {
            Clipboard.setData(ClipboardData(text: _group?.groupId ?? ""));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kode ID disalin ke papan klip"), behavior: SnackBarBehavior.floating));
          }),
        ]),
      ),
    ]);
  }
}