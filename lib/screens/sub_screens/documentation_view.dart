import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:dio/dio.dart'; 
import 'package:path_provider/path_provider.dart'; // Import tambahan untuk direktori dokumen
import 'dart:io';
import '../../services/group_service.dart';
import '../../services/auth_service.dart';
import '../../services/permission_service.dart'; 
import '../../theme/app_theme.dart';

class DocumentationView extends StatefulWidget {
  final String groupId;
  final String activityId;

  const DocumentationView({super.key, required this.groupId, required this.activityId});

  @override
  State<DocumentationView> createState() => _DocumentationViewState();
}

class _DocumentationViewState extends State<DocumentationView> {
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

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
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

  Future<void> _downloadImage(String url) async {
    try {
      // 1. Cek Izin melalui PermissionService
      final isGranted = await PermissionService.requestStoragePermission();
      if (!isGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Izin akses penyimpanan ditolak")),
        );
        return;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Sedang mengunduh foto..."), duration: Duration(seconds: 1)),
      );

      // 2. Tentukan Folder Tujuan spesifik: Download/SiKawan (Sama seperti material_view)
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

      // Generate nama file unik berdasarkan timestamp
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savePath = '${customPath.path}/$fileName';
      
      // 3. Eksekusi Unduh langsung ke folder target
      await Dio().download(url, savePath);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Berhasil disimpan ke folder Download/SiKawan"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal mengunduh foto"), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _uploadImage() async {
    final isGranted = await PermissionService.requestCameraPermission();
    if (!isGranted) return;

    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 60);

    if (image == null) return;

    setState(() => _isUploading = true);

    try {
      CloudinaryResponse response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(image.path, folder: 'activity_docs'),
      );

      await _groupService.addDocumentation(widget.groupId, widget.activityId, {
        'photoUrl': response.secureUrl,
        'uploaderId': _myUid,
        'uploaderName': _auth.currentUser?.displayName ?? "Anggota",
        'timestamp': DateTime.now().toIso8601String(),
      });
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _confirmDelete(String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Hapus Foto", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Apakah Anda yakin ingin menghapus foto dokumentasi ini?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              await _groupService.deleteDocumentation(widget.groupId, widget.activityId, docId);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgSoft,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.blue600,
        onPressed: _isUploading ? null : _uploadImage,
        child: _isUploading 
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.add_a_photo_rounded, color: Colors.white),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _groupService.getDocumentation(widget.groupId, widget.activityId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!;

          if (docs.isEmpty) return const Center(child: Text("Belum ada dokumentasi foto", style: TextStyle(color: Colors.grey)));

          return MasonryGridView.count(
            padding: const EdgeInsets.all(16),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final bool isOwner = doc['uploaderId'] == _myUid;
              final bool isAdmin = _myRole == 'Admin';
              final bool canDelete = isOwner || isAdmin;

              return Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)]),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Image.network(doc['photoUrl'], fit: BoxFit.cover),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => _downloadImage(doc['photoUrl']),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                          child: const Icon(Icons.download_rounded, color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                    if (canDelete)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: GestureDetector(
                          onTap: () => _confirmDelete(doc['id']),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                            child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}