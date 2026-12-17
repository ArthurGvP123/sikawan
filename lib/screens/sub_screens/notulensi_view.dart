import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Diperlukan untuk rootBundle
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart'; 
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import '../../services/group_service.dart';
import '../../services/auth_service.dart';
import '../../services/permission_service.dart';
import '../../theme/app_theme.dart';
import 'note_editor_screen.dart';
import 'note_detail_screen.dart';

class NotulensiView extends StatefulWidget {
  final String groupId;
  final String activityId;
  final String activityTitle; 

  const NotulensiView({
    super.key, 
    required this.groupId, 
    required this.activityId,
    required this.activityTitle,
  });

  @override
  State<NotulensiView> createState() => _NotulensiViewState();
}

class _NotulensiViewState extends State<NotulensiView> {
  final GroupService _groupService = GroupService();
  final AuthService _auth = AuthService();
  String? _myRole;
  Map<String, String>? _localDraft;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final role = await _groupService.getUserRole(widget.groupId, _auth.currentUser!.uid);
    await _checkLocalDraft();
    if (mounted) setState(() => _myRole = role);
  }

  Future<void> _checkLocalDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final title = prefs.getString('draft_title_${widget.activityId}');
    final content = prefs.getString('draft_content_${widget.activityId}');

    if ((title != null && title.isNotEmpty) || (content != null && content.isNotEmpty)) {
      setState(() {
        _localDraft = {
          'title': (title == null || title.isEmpty) ? "Tanpa Judul" : title,
          'content': content ?? "",
        };
      });
    } else {
      setState(() => _localDraft = null);
    }
  }

  Future<void> _deleteLocalDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('draft_title_${widget.activityId}');
    await prefs.remove('draft_content_${widget.activityId}');
    setState(() => _localDraft = null);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Draf berhasil dihapus")),
      );
    }
  }

  Future<void> _exportToPdf(Map<String, dynamic> note) async {
    final isGranted = await PermissionService.requestStoragePermission();
    if (!isGranted) return;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Menyiapkan dokumen PDF..."), duration: Duration(seconds: 1)),
      );
    }

    try {
      final fontData = await rootBundle.load("assets/fonts/Roboto-Regular.ttf");
      final fontBoldData = await rootBundle.load("assets/fonts/Roboto-Bold.ttf");

      final myFont = pw.Font.ttf(fontData);
      final myFontBold = pw.Font.ttf(fontBoldData);

      final pdf = pw.Document();

      pdf.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        theme: pw.ThemeData.withFont(base: myFont, bold: myFontBold),
        build: (pw.Context context) {
          final String rawContent = note['content'] ?? "";
          final List<String> paragraphs = rawContent.split('\n');

          return [
            // PERBAIKAN TATA LETAK: Judul dan Penulis tanpa spasi/garis di tengah
            pw.Text(
              note['title'] ?? "Tanpa Judul", 
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)
            ),
            pw.Text("Kegiatan: ${widget.activityTitle}"),
            pw.Text("Penulis: ${note['uploaderName'] ?? "User"}"),
            pw.Divider(thickness: 1), // Garis pembatas dipindah ke bawah penulis
            pw.SizedBox(height: 20),
            
            ...paragraphs.map((para) => pw.Paragraph(
              text: para,
              style: const pw.TextStyle(fontSize: 12),
              textAlign: pw.TextAlign.justify,
              margin: const pw.EdgeInsets.only(bottom: 8),
            )),
          ];
        },
      ));

      Directory? baseDir;
      if (Platform.isAndroid) {
        baseDir = Directory('/storage/emulated/0/Download');
      } else {
        baseDir = await getApplicationDocumentsDirectory();
      }
      
      final customPath = Directory('${baseDir.path}/SiKawan');
      if (!await customPath.exists()) await customPath.create(recursive: true);

      String uploader = note['uploaderName'] ?? "User";
      final fileName = "${note['title']}_${uploader}_${widget.activityTitle}.pdf";
      
      final safeFileName = fileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
      final file = File("${customPath.path}/$safeFileName");
      
      await file.writeAsBytes(await pdf.save());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Notula berhasil disimpan di Download/SiKawan"), backgroundColor: Colors.green)
        );
      }
    } catch (e) {
      debugPrint("PDF Error Detail: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal membuat PDF: $e"), backgroundColor: Colors.redAccent)
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgSoft,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.blue600,
        onPressed: () {
          Navigator.push(
            context, 
            MaterialPageRoute(builder: (context) => NoteEditorScreen(groupId: widget.groupId, activityId: widget.activityId))
          ).then((_) => _checkLocalDraft());
        },
        child: Icon(_localDraft != null ? Icons.edit_document : Icons.add_comment_rounded, color: Colors.white),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _groupService.getNotes(widget.groupId, widget.activityId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final allNotes = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (_localDraft != null) ...[
                _buildDraftCard(),
                const SizedBox(height: 24),
              ],

              const Divider(thickness: 1),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text("Notulensi", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -0.5)),
              ),
              const SizedBox(height: 12),

              if (allNotes.isEmpty && _localDraft == null)
                const Center(child: Padding(padding: EdgeInsets.only(top: 40), child: Text("Belum ada notulensi", style: TextStyle(color: Colors.grey)))),

              ...allNotes.map((n) => _buildNoteCard(n)),
              const SizedBox(height: 100),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDraftCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.shade300),
        boxShadow: [BoxShadow(color: Colors.orange.withValues(alpha: 0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _localDraft!['title']!, 
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Lanjutkan menulis catatan Anda...", 
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12)
                    ),
                  ],
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent, size: 24),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text("Hapus Draf?"),
                      content: const Text("Seluruh tulisan yang belum diupload akan hilang secara permanen."),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _deleteLocalDraft();
                          }, 
                          child: const Text("Hapus", style: TextStyle(color: Colors.redAccent))
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.orange, 
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                side: BorderSide(color: Colors.orange.shade300),
              ),
              onPressed: () => Navigator.push(
                context, 
                MaterialPageRoute(builder: (context) => NoteEditorScreen(groupId: widget.groupId, activityId: widget.activityId))
              ).then((_) => _checkLocalDraft()),
              child: const Text("Buka Draf", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildNoteCard(Map<String, dynamic> note) {
    final bool isAdmin = _myRole == 'Admin';
    final bool isOwner = note['uploaderId'] == _auth.currentUser?.uid;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => NoteDetailScreen(note: note))),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white, 
            borderRadius: BorderRadius.circular(20), 
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 15, offset: const Offset(0, 4))]
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(note['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: -0.3)),
                    const SizedBox(height: 4),
                    Text(
                      "Penulis: ${note['uploaderName'] ?? "Anggota SiKawan"}", 
                      style: TextStyle(color: AppColors.blue600, fontSize: 11, fontWeight: FontWeight.w600)
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.redAccent, size: 22), 
                onPressed: () => _exportToPdf(note)
              ),
              if (isOwner || isAdmin)
                PopupMenuButton(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
                  itemBuilder: (context) => [
                    if (isOwner)
                      const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text("Edit")])),
                    const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, size: 18, color: Colors.redAccent), SizedBox(width: 8), Text("Hapus", style: TextStyle(color: Colors.redAccent))])),
                  ],
                  onSelected: (val) {
                    if (val == 'edit') {
                      Navigator.push(
                        context, 
                        MaterialPageRoute(builder: (context) => NoteEditorScreen(groupId: widget.groupId, activityId: widget.activityId, existingNote: note))
                      ).then((_) => _checkLocalDraft());
                    } else {
                      _groupService.deleteNote(widget.groupId, widget.activityId, note['id']);
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}