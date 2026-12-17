import 'package:flutter/material.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/group_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart'; // Import tema aplikasi
import '../../widgets/custom_button.dart';

class NoteEditorScreen extends StatefulWidget {
  final String groupId;
  final String activityId;
  final Map<String, dynamic>? existingNote;

  const NoteEditorScreen({
    super.key, 
    required this.groupId, 
    required this.activityId, 
    this.existingNote
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final GroupService _groupService = GroupService();
  final AuthService _auth = AuthService();
  
  Timer? _autosaveTimer;
  bool _isSavingLocal = false;
  String _userName = "User";

  @override
  void initState() {
    super.initState();
    _fetchUserName();
    if (widget.existingNote != null) {
      _titleController.text = widget.existingNote!['title'];
      _contentController.text = widget.existingNote!['content'];
    } else {
      _loadDraft();
    }
    _autosaveTimer = Timer.periodic(const Duration(seconds: 3), (timer) => _saveDraft());
  }

  Future<void> _fetchUserName() async {
    final user = _auth.currentUser;
    if (user != null) {
      if (user.displayName != null && user.displayName!.isNotEmpty) {
        setState(() => _userName = user.displayName!);
      } else {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists && mounted) {
          setState(() => _userName = doc.data()?['name'] ?? "Anggota");
        }
      }
    }
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _saveDraft() async {
    if (widget.existingNote != null) return; 
    if (_titleController.text.isEmpty && _contentController.text.isEmpty) return;
    
    if (mounted) setState(() => _isSavingLocal = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('draft_title_${widget.activityId}', _titleController.text);
    await prefs.setString('draft_content_${widget.activityId}', _contentController.text);
    
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _isSavingLocal = false);
  }

  Future<void> _loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _titleController.text = prefs.getString('draft_title_${widget.activityId}') ?? "";
      _contentController.text = prefs.getString('draft_content_${widget.activityId}') ?? "";
    });
  }

  Future<void> _clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('draft_title_${widget.activityId}');
    await prefs.remove('draft_content_${widget.activityId}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: Text(
          widget.existingNote == null ? "Notulensi Baru" : "Edit Notulensi", 
          style: const TextStyle(fontWeight: FontWeight.bold)
        ),
        actions: [
          if (_isSavingLocal) 
            const Center(
              child: Padding(
                padding: EdgeInsets.only(right: 20), 
                child: Text(
                  "Tersimpan...", 
                  style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold)
                )
              )
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleController,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                    decoration: const InputDecoration(
                      hintText: "Judul Catatan", 
                      border: InputBorder.none, 
                      hintStyle: TextStyle(color: Colors.grey)
                    ),
                  ),
                  Text("Ditulis oleh: $_userName", style: TextStyle(color: AppColors.blue600, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  const Divider(),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _contentController,
                    maxLines: null,
                    style: const TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
                    decoration: const InputDecoration(
                      hintText: "Tulis hasil rapat atau kegiatan di sini...", 
                      border: InputBorder.none
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // AREA TOMBOL BAWAH PREMIUM & SIMETRIS
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05), 
                  blurRadius: 20, 
                  offset: const Offset(0, -5)
                )
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: SiKawanButton(
                  text: "Upload Notulensi",
                  onPressed: () async {
                    if (_titleController.text.isEmpty || _contentController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Judul dan isi tidak boleh kosong"))
                      );
                      return;
                    }
                    
                    await _groupService.saveNote(widget.groupId, widget.activityId, {
                      'title': _titleController.text.trim(),
                      'content': _contentController.text.trim(),
                      'uploaderId': _auth.currentUser!.uid,
                      'uploaderName': _userName,
                      'timestamp': DateTime.now().toIso8601String(),
                    }, noteId: widget.existingNote?['id']);

                    await _clearDraft();
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}