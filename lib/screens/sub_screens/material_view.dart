import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:io';
import '../../services/group_service.dart';
import '../../services/auth_service.dart';
import '../../services/permission_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/custom_button.dart';

class MaterialView extends StatefulWidget {
  final String groupId;
  final String activityId;

  const MaterialView({super.key, required this.groupId, required this.activityId});

  @override
  State<MaterialView> createState() => _MaterialViewState();
}

class _MaterialViewState extends State<MaterialView> {
  final GroupService _groupService = GroupService();
  final AuthService _auth = AuthService();
  final cloudinary = CloudinaryPublic(
    dotenv.get('CLOUDINARY_CLOUD_NAME'), 
    dotenv.get('CLOUDINARY_UPLOAD_PRESET'), 
    cache: false
  );

  String? _myRole;
  String? _myUid;
  bool _isUploading = false;

  // Navigasi Folder Aktif
  String? _currentFolderId; 
  // Hirarki Breadcrumb (Materi Utama > Folder > ...)
  final List<Map<String, String?>> _breadcrumbStack = [{'id': null, 'name': 'Materi Utama'}];

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _ensureDefaultFolders(); 
  }

  Future<void> _loadUserInfo() async {
    final user = _auth.currentUser;
    if (user != null) {
      final role = await _groupService.getUserRole(widget.groupId, user.uid);
      if (mounted) {
        setState(() {
          _myRole = role;
          _myUid = user.uid;
        });
      }
    }
  }

  Future<void> _ensureDefaultFolders() async {
    await _groupService.checkAndCreateDefaultFolders(widget.groupId, widget.activityId);
  }

  void _navigateToFolder(String? id, String name) {
    setState(() {
      _currentFolderId = id;
      _breadcrumbStack.add({'id': id, 'name': name});
    });
  }

  void _navigateBackTo(int index) {
    setState(() {
      while (_breadcrumbStack.length > index + 1) {
        _breadcrumbStack.removeLast();
      }
      _currentFolderId = _breadcrumbStack[index]['id'];
    });
  }

  // --- PERBAIKAN FUNGSI UNDUH FILE: MENCEGAH ERROR 401 & CORRUPT ---
  Future<void> _downloadFile(String url, String fileName) async {
    if (url.isEmpty) return;

    try {
      // 1. Meminta Izin Penyimpanan
      final isGranted = await PermissionService.requestStoragePermission();
      if (!isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Izin penyimpanan ditolak. Gagal mengunduh.")),
          );
        }
        return;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Memulai unduhan..."), duration: Duration(seconds: 1)),
        );
      }

      // 2. Menentukan Direktori Penyimpanan ke folder Download/SiKawan
      Directory? baseDir;
      if (Platform.isAndroid) {
        baseDir = Directory('/storage/emulated/0/Download');
      } else {
        baseDir = await getApplicationDocumentsDirectory();
      }

      final customPath = Directory('${baseDir.path}/SiKawan');
      if (!await customPath.exists()) {
        await customPath.create(recursive: true);
      }

      final savePath = '${customPath.path}/$fileName';
      
      // PERBAIKAN: Gunakan URL HTTPS dan sanitasi string
      final cleanUrl = url.trim().startsWith('http://') 
          ? url.trim().replaceFirst('http://', 'https://') 
          : url.trim();

      // 3. Eksekusi Unduhan dengan Dio dan penambahan Header User-Agent
      await Dio().download(
        cleanUrl, 
        savePath,
        options: Options(
          followRedirects: true,
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
          },
        ),
        onReceiveProgress: (received, total) {
          if (total != -1) {
            debugPrint("${(received / total * 100).toStringAsFixed(0)}%");
          }
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Berhasil diunduh ke: Download/SiKawan"), 
            backgroundColor: Colors.green
          ),
        );
      }
    } catch (e) {
      debugPrint("Download error: $e");
      if (mounted) {
        String errorMessage = "Gagal mengunduh file.";
        
        if (e is DioException) {
          if (e.response?.statusCode == 401) {
            errorMessage = "Akses ditolak (401). Pastikan file di Cloudinary bersifat Public.";
          } else if (e.response?.statusCode == 404) {
            errorMessage = "File tidak ditemukan di server (404).";
          }
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _showFileOptions(Map<String, dynamic> item) {
    final bool isOwner = item['uploaderId'] == _myUid;
    final bool isAdmin = _myRole == 'Admin';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 24),
            const Icon(Icons.insert_drive_file_rounded, size: 48, color: AppColors.blue600),
            const SizedBox(height: 16),
            Text(
              item['fileName'] ?? item['title'],
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const CircleAvatar(backgroundColor: AppColors.blue600, child: Icon(Icons.download_rounded, color: Colors.white)),
              title: const Text("Unduh File", style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                _downloadFile(item['fileUrl'] ?? "", item['fileName'] ?? "materi");
              },
            ),
            if (isAdmin || isOwner)
              ListTile(
                leading: const CircleAvatar(backgroundColor: Colors.redAccent, child: Icon(Icons.delete_rounded, color: Colors.white)),
                title: const Text("Hapus File", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDelete(item['id'], item['type']);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _handleFabAction() {
    if (_currentFolderId == null) {
      _showActionOptions();
    } else {
      _showUploadForm();
    }
  }

  void _showActionOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const CircleAvatar(backgroundColor: AppColors.blue600, child: Icon(Icons.create_new_folder_rounded, color: Colors.white)),
              title: const Text("Buat Folder Baru", style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                _showCreateFolderDialog();
              },
            ),
            ListTile(
              leading: const CircleAvatar(backgroundColor: Colors.orange, child: Icon(Icons.upload_file_rounded, color: Colors.white)),
              title: const Text("Upload File Langsung", style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                _showUploadForm();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateFolderDialog() {
    final folderController = TextEditingController();
    final String? currentParentId = _currentFolderId;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Folder Baru", style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          SiKawanButton(
            text: "Buat",
            onPressed: () async {
              if (folderController.text.isEmpty) return;
              Navigator.pop(context);
              
              await _groupService.addMaterial(widget.groupId, widget.activityId, {
                'title': folderController.text.trim(),
                'type': 'folder',
                'parentFolderId': currentParentId, 
                'uploaderId': _myUid,
                'timestamp': DateTime.now().toIso8601String(),
              });
            },
          ),
        ],
        // PERBAIKAN: Menggunakan properti 'content' (bukan child) dan diletakkan di akhir
        content: Container(
          padding: const EdgeInsets.only(top: 10),
          child: TextField(
            controller: folderController,
            autofocus: true,
            decoration: const InputDecoration(hintText: "Nama folder", border: OutlineInputBorder()),
          ),
        ),
      ),
    );
  }

  void _showUploadForm() async {
    final isGranted = await PermissionService.requestStoragePermission();
    if (!isGranted) return;

    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'xls', 'xlsx', 'txt'],
    );

    if (result == null || result.files.single.path == null) return;

    final file = File(result.files.single.path!);
    final fileName = result.files.single.name;
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final String? uploadParentId = _currentFolderId;

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text("Informasi materi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 20),
            TextField(controller: titleController, decoration: const InputDecoration(labelText: "Judul materi")),
            const SizedBox(height: 16),
            TextField(controller: descController, decoration: const InputDecoration(labelText: "Deskripsi singkat")),
            const SizedBox(height: 24),
            SiKawanButton(
              text: "Upload materi",
              onPressed: () async {
                if (titleController.text.isEmpty || _isUploading) return;
                Navigator.pop(context);
                setState(() => _isUploading = true);

                try {
                  CloudinaryResponse response = await cloudinary.uploadFile(
                    CloudinaryFile.fromFile(file.path, folder: 'activity_materials', resourceType: CloudinaryResourceType.Auto),
                  );

                  await _groupService.addMaterial(widget.groupId, widget.activityId, {
                    'fileUrl': response.secureUrl,
                    'fileName': fileName,
                    'title': titleController.text.trim(),
                    'description': descController.text.trim(),
                    'type': 'file',
                    'parentFolderId': uploadParentId, 
                    'uploaderId': _myUid,
                    'uploaderName': _auth.currentUser?.displayName ?? "User",
                    'timestamp': DateTime.now().toIso8601String(),
                  });
                } finally {
                  if (mounted) setState(() => _isUploading = false);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(String materialId, String type) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Hapus ${type == 'folder' ? 'Folder' : 'Materi'}", style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text("Apakah Anda yakin ingin menghapus ${type == 'folder' ? 'seluruh folder' : 'file materi'} ini?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              await _groupService.deleteMaterial(widget.groupId, widget.activityId, materialId);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildBreadcrumbs() {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.black12, width: 0.5))
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _breadcrumbStack.length,
        separatorBuilder: (context, index) => const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
        itemBuilder: (context, index) {
          bool isLast = index == _breadcrumbStack.length - 1;
          return GestureDetector(
            onTap: isLast ? null : () => _navigateBackTo(index),
            child: Center(
              child: Text(
                _breadcrumbStack[index]['name'] ?? "Materi",
                style: TextStyle(
                  fontWeight: isLast ? FontWeight.bold : FontWeight.normal,
                  color: isLast ? AppColors.blue600 : Colors.black54,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgSoft,
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        backgroundColor: AppColors.blue600,
        onPressed: _isUploading ? null : _handleFabAction, 
        child: _isUploading 
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Icon(_currentFolderId == null ? Icons.add_rounded : Icons.upload_file_rounded, color: Colors.white),
      ),
      body: Column(
        children: [
          _buildBreadcrumbs(),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _groupService.getMaterials(widget.groupId, widget.activityId, parentFolderId: _currentFolderId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                
                final List<Map<String, dynamic>> allItems = snapshot.data ?? [];
                List<Map<String, dynamic>> items = allItems.where((item) => item['parentFolderId'] == _currentFolderId).toList();

                items.sort((a, b) {
                  bool isAFolder = a['type'] == 'folder';
                  bool isBFolder = b['type'] == 'folder';
                  if (isAFolder && !isBFolder) return -1;
                  if (!isAFolder && isBFolder) return 1;
                  String titleA = (a['title'] ?? '').toLowerCase();
                  String titleB = (b['title'] ?? '').toLowerCase();
                  return titleA.compareTo(titleB);
                });

                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.folder_open_rounded, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        const Text("Folder ini masih kosong", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 15,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final bool isFolder = item['type'] == 'folder';

                    return GestureDetector(
                      onTap: () {
                        if (isFolder) {
                          _navigateToFolder(item['id'], item['title']);
                        } else {
                          _showFileOptions(item);
                        }
                      },
                      onLongPress: isFolder ? () => _confirmDelete(item['id'], item['type']) : null,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isFolder ? Icons.folder_rounded : Icons.insert_drive_file_rounded,
                              size: 48,
                              color: isFolder ? Colors.orange : AppColors.blue600,
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                item['title'] ?? "Materi",
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.black87),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(delay: (index * 30).ms).scale(begin: const Offset(0.9, 0.9)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}