import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/custom_button.dart';
import '../widgets/subtle_background.dart';
import '../widgets/double_back_pop_scope.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _auth = AuthService();
  final _nameController = TextEditingController();
  final _instansiController = TextEditingController();
  
  UserModel? _userModel;
  bool _isEditing = false;
  bool _isLoading = true;

  // Inisialisasi Cloudinary dari .env
  final cloudinary = CloudinaryPublic(
    dotenv.get('CLOUDINARY_CLOUD_NAME', fallback: ''), 
    dotenv.get('CLOUDINARY_UPLOAD_PRESET', fallback: ''), 
    cache: false
  );

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    final user = _auth.currentUser;
    if (user != null) {
      final data = await _auth.getUserData(user.uid);
      if (mounted) {
        setState(() {
          _userModel = data;
          if (data != null) {
            _nameController.text = data.name;
            _instansiController.text = data.institution;
          }
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final picker = ImagePicker();
      
      // 1. Ambil gambar dengan kompresi awal
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery, 
        imageQuality: 70, 
      );

      if (pickedFile == null) return;

      // 2. Proses Cropping yang disederhanakan (Fixing the Error)
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 80,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1), // Kunci 1:1
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Sesuaikan Foto',
            toolbarColor: Colors.white,
            toolbarWidgetColor: Colors.black87,
            activeControlsWidgetColor: Colors.grey,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
            hideBottomControls: true, // Menyederhanakan UI
            showCropGrid: true,
          ),
          IOSUiSettings(
            title: 'Sesuaikan Foto',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
            aspectRatioPickerButtonHidden: true, // Menghilangkan pemilih rasio
          ),
        ],
      );

      if (croppedFile == null) return;

      if (mounted) setState(() => _isLoading = true);
      
      // 3. Upload ke Cloudinary
      CloudinaryResponse response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(croppedFile.path, folder: 'profile_pictures'),
      );
      
      if (!mounted) return;
      
      await _auth.updateProfilePicture(_userModel!.uid, response.secureUrl);
      await _fetchProfile();

    } catch (e) {
      debugPrint("Gagal memproses gambar: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteImage() async {
    if (mounted) setState(() => _isLoading = true);
    await _auth.updateProfilePicture(_userModel!.uid, null);
    
    if (!mounted) return;
    await _fetchProfile();
  }

  void _cancelEdit() {
    setState(() {
      _isEditing = false;
      if (_userModel != null) {
        _nameController.text = _userModel!.name;
        _instansiController.text = _userModel!.institution;
      }
    });
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.isEmpty || _instansiController.text.isEmpty) return;
    
    if (mounted) setState(() => _isLoading = true);
    
    final success = await _auth.updateUserData(
      _userModel!.uid,
      name: _nameController.text.trim(),
      institution: _instansiController.text.trim(),
    );

    if (!mounted) return;

    setState(() {
      _isEditing = false;
      _isLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? "Profil diperbarui" : "Gagal memperbarui profil"),
        behavior: SnackBarBehavior.floating,
        backgroundColor: success ? AppColors.green500 : Colors.redAccent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
      ),
    );
    
    if (success) _fetchProfile();
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Konfirmasi", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Apakah Anda yakin ingin keluar dari akun?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext), 
            child: const Text("Batal", style: TextStyle(color: Colors.grey))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent, 
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              await _auth.signOut();
              if (!mounted) return;
              Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
            },
            child: const Text("Ya, Keluar"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DoubleBackPopScope(
      child: Scaffold(
        backgroundColor: AppColors.bgSoft,
        appBar: const SiKawanHeader(title: "Profil"),
        drawer: const SiKawanSidebar(),
        body: Stack(
          children: [
            const SubtleAnimatedBackground(),
            _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 450),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // BAGIAN FOTO PROFIL
                        Center(
                          child: Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: AppColors.primaryGradient,
                                ),
                                child: CircleAvatar(
                                  radius: 54,
                                  backgroundColor: Colors.white,
                                  backgroundImage: _userModel?.photoUrl != null 
                                    ? NetworkImage(_userModel!.photoUrl!) 
                                    : null,
                                  child: _userModel?.photoUrl == null 
                                    ? const Icon(Icons.person, size: 50, color: Colors.grey) // Ikon anonim abu-abu
                                    : null,
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: _showImageActionSheet,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: const BoxDecoration(
                                      color: Colors.grey, // Tombol edit abu-abu
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.camera_alt_rounded, size: 18, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
                        
                        const SizedBox(height: 32),
                        
                        // Card Informasi
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05), 
                                blurRadius: 30, 
                                offset: const Offset(0, 10)
                              )
                            ],
                          ),
                          child: Column(
                            children: [
                              _buildProfileField("Email Pengguna", TextEditingController(text: _userModel?.email), enabled: false, icon: Icons.alternate_email_rounded),
                              const SizedBox(height: 20),
                              _buildProfileField("Nama Lengkap", _nameController, enabled: _isEditing, icon: Icons.badge_outlined),
                              const SizedBox(height: 20),
                              _buildProfileField("Unit Kerja / Sekolah", _instansiController, enabled: _isEditing, icon: Icons.account_balance_outlined),
                            ],
                          ),
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),
                        
                        const SizedBox(height: 40),
                        
                        if (!_isEditing)
                          SiKawanButton(
                            text: "Edit Informasi",
                            onPressed: () => setState(() => _isEditing = true),
                          ).animate().fadeIn()
                        else
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 55,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    ),
                                    onPressed: _cancelEdit,
                                    child: const Text("Batal", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: SiKawanButton(
                                  text: "Simpan",
                                  onPressed: _saveProfile,
                                ),
                              ),
                            ],
                          ).animate().fadeIn().slideX(begin: 0.05, end: 0),
                        
                        const SizedBox(height: 16),
                        
                        SizedBox(
                          height: 56,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.redAccent, width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: _confirmLogout,
                            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20),
                            label: const Text("Keluar Akun", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                          ),
                        ).animate().fadeIn(delay: 400.ms),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showImageActionSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            const SizedBox(height: 12, width: double.infinity),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: Colors.grey),
              title: const Text('Ganti / Upload Foto', style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadImage();
              },
            ),
            if (_userModel?.photoUrl != null)
              ListTile(
                leading: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
                title: const Text('Hapus Foto Profil', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteImage();
                },
              ),
            const SizedBox(height: 12, width: double.infinity),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileField(String label, TextEditingController controller, {bool enabled = true, required IconData icon}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.5)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          enabled: enabled,
          style: TextStyle(fontWeight: FontWeight.w600, color: enabled ? Colors.black87 : Colors.grey),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20, color: enabled ? AppColors.blue600 : Colors.grey),
            filled: !enabled,
            fillColor: enabled ? Colors.white : AppColors.bgSoft,
            contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
            disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }
}