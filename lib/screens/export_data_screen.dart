import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Ditambahkan untuk memuat font lokal
import 'package:intl/intl.dart';
import 'package:excel/excel.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/group_service.dart';
import '../../models/activity_model.dart';
import '../../models/group_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';
import '../../widgets/app_sidebar.dart';
import '../../widgets/custom_button.dart';
import '../../services/permission_service.dart';

class ExportDataScreen extends StatefulWidget {
  final String groupId;

  const ExportDataScreen({super.key, required this.groupId});

  @override
  State<ExportDataScreen> createState() => _ExportDataScreenState();
}

class _ExportDataScreenState extends State<ExportDataScreen> {
  final GroupService _groupService = GroupService();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  bool _isLoading = true;
  bool _isExporting = false; 
  String _exportStatus = "";
  GroupModel? _group;
  List<ActivityModel> _allActivities = [];
  final Set<String> _selectedActivityIds = {};

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final groupData = await _groupService.getGroupDetails(widget.groupId);
    _groupService.getActivities(widget.groupId).listen((data) {
      if (mounted) {
        setState(() {
          _group = groupData;
          _allActivities = data..sort((a, b) => b.startDate.compareTo(a.startDate));
          _isLoading = false;
        });
      }
    });
  }

  void _toggleSelectAll(bool? value) {
    setState(() {
      if (value == true) {
        _selectedActivityIds.addAll(_allActivities.map((a) => a.id!));
      } else {
        _selectedActivityIds.clear();
      }
    });
  }

  Map<String, List<ActivityModel>> _groupActivitiesByMonth() {
    Map<String, List<ActivityModel>> grouped = {};
    for (var activity in _allActivities) {
      String month = DateFormat('MMMM yyyy', 'id_ID').format(activity.startDate);
      if (!grouped.containsKey(month)) grouped[month] = [];
      grouped[month]!.add(activity);
    }
    return grouped;
  }

  Future<void> _startExportProcess() async {
    if (_selectedActivityIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Pilih minimal satu kegiatan")));
      return;
    }

    final isGranted = await PermissionService.requestStoragePermission();
    if (!isGranted) return;

    setState(() {
      _isExporting = true;
      _exportStatus = "Menghubungkan ke server...";
    });

    try {
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final baseExportName = "Ekspor_${_group?.name}_$timestamp".replaceAll(RegExp(r'[^\w\s]+'), '_');
      
      final rootExportDir = Directory('${tempDir.path}/$baseExportName');
      if (await rootExportDir.exists()) await rootExportDir.delete(recursive: true);
      await rootExportDir.create(recursive: true);

      // 1. REKAP SELURUH KEGIATAN (GLOBAL)
      setState(() => _exportStatus = "Merekap seluruh riwayat grup...");
      final excel = Excel.createExcel();
      Sheet sheet = excel['Rekap Kegiatan'];
      sheet.appendRow([
        TextCellValue('Nama Kegiatan'), 
        TextCellValue('Deskripsi'), 
        TextCellValue('Tanggal Mulai'), 
        TextCellValue('Tanggal Selesai')
      ]);
      
      for (var act in _allActivities) {
        sheet.appendRow([
          TextCellValue(act.title), 
          TextCellValue(act.description), 
          TextCellValue(DateFormat('dd/MM/yyyy').format(act.startDate)),
          TextCellValue(act.endDate != null ? DateFormat('dd/MM/yyyy').format(act.endDate!) : "-")
        ]);
      }
      
      final excelBytes = excel.encode();
      if (excelBytes != null) {
        final f = File('${rootExportDir.path}/rekap_kegiatan_${_group?.name}.xlsx');
        await f.writeAsBytes(excelBytes);
      }

      // 2. PROSES DATA KEGIATAN TERPILIH
      int current = 0;
      for (var id in _selectedActivityIds) {
        final act = _allActivities.firstWhere((a) => a.id == id);
        current++;
        setState(() => _exportStatus = "Memproses ($current/${_selectedActivityIds.length}): ${act.title}");
        await _processActivityData(act, rootExportDir);
      }

      // 3. MEMBUAT FILE ZIP DARI STRUKTUR FOLDER TERSEBUT
      setState(() => _exportStatus = "Mengemas data ke .zip...");
      final zipFileName = "$baseExportName.zip";
      final zipPath = '${tempDir.path}/$zipFileName';
      final encoder = ZipFileEncoder();
      encoder.create(zipPath);
      await encoder.addDirectory(rootExportDir);
      encoder.close();

      // 4. SIMPAN HASIL KE DOWNLOAD/SIKAWAN (ZIP & FOLDER)
      await _saveExportToDownload(zipPath, zipFileName, rootExportDir, baseExportName);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ekspor selesai! Cek folder Download/SiKawan"), backgroundColor: Colors.green)
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal ekspor: $e")));
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _processActivityData(ActivityModel act, Directory rootExportDir) async {
    final folderName = act.title.replaceAll(RegExp(r'[^\w\s]+'), '_');
    final activityPath = '${rootExportDir.path}/$folderName';
    await Directory(activityPath).create(recursive: true);

    // Memuat Font Unicode Roboto sekali per kegiatan untuk digunakan di PDF Notulensi & Refleksi
    final fontData = await rootBundle.load("assets/fonts/Roboto-Regular.ttf");
    final fontBoldData = await rootBundle.load("assets/fonts/Roboto-Bold.ttf");
    final myFont = pw.Font.ttf(fontData);
    final myFontBold = pw.Font.ttf(fontBoldData);

    // A. ABSENSI
    final absensiExcel = Excel.createExcel();
    Sheet aSheet = absensiExcel['Absensi'];
    aSheet.appendRow([TextCellValue('Nama Anggota'), TextCellValue('Status Kehadiran')]);
    
    final membersSnap = await _db.collection('groups').doc(widget.groupId).collection('members').get();
    final attendanceSnap = await _db.collection('groups').doc(widget.groupId).collection('activities').doc(act.id).collection('attendance').get();
    Map<String, String> attendanceMap = {for (var doc in attendanceSnap.docs) doc.id: doc.data()['status'] ?? "Hadir"};

    for (var mDoc in membersSnap.docs) {
      final userProfile = await _db.collection('users').doc(mDoc.id).get();
      String accountName = userProfile.data()?['name'] ?? "Pengguna";
      String status = attendanceMap[mDoc.id] ?? "Tidak Hadir";
      aSheet.appendRow([TextCellValue(accountName), TextCellValue(status)]);
    }

    final aBytes = absensiExcel.encode();
    if (aBytes != null) {
      await File('$activityPath/rekap_absensi_${act.title}.xlsx').writeAsBytes(aBytes);
    }

    // B. DOKUMENTASI
    final docSnap = await _db.collection('groups').doc(widget.groupId).collection('activities').doc(act.id).collection('documentation').get();
    if (docSnap.docs.isNotEmpty) {
      final docDir = await Directory('$activityPath/Dokumentasi').create(recursive: true);
      for (var doc in docSnap.docs) {
        String photoUrl = doc.data()['photoUrl'] ?? ""; 
        if (photoUrl.isNotEmpty) {
          try {
            final res = await http.get(Uri.parse(photoUrl));
            await File('${docDir.path}/${doc.id}.jpg').writeAsBytes(res.bodyBytes);
          } catch (_) {}
        }
      }
    }

    // C. MATERI (DENGAN REKONSTRUKSI STRUKTUR FOLDER LENGKAP)
    final matSnap = await _db.collection('groups').doc(widget.groupId).collection('activities').doc(act.id).collection('materials').get();
    if (matSnap.docs.isNotEmpty) {
      final baseMatPath = '$activityPath/Materi';
      await Directory(baseMatPath).create(recursive: true);
      
      Map<String, Map<String, dynamic>> folderMap = {};
      for (var doc in matSnap.docs) {
        if (doc.data()['type'] == 'folder') folderMap[doc.id] = doc.data();
      }

      String getFolderPath(String? folderId) {
        if (folderId == null || !folderMap.containsKey(folderId)) return "";
        String currentTitle = folderMap[folderId]!['title'].replaceAll(RegExp(r'[^\w\s]+'), '_');
        String parentPath = getFolderPath(folderMap[folderId]!['parentFolderId']);
        return parentPath.isEmpty ? currentTitle : "$parentPath/$currentTitle";
      }

      for (var folderId in folderMap.keys) {
        final relativePath = getFolderPath(folderId);
        await Directory('$baseMatPath/$relativePath').create(recursive: true);
      }

      for (var doc in matSnap.docs) {
        if (doc.data()['type'] == 'file') {
          String url = doc.data()['fileUrl'] ?? "";
          String title = (doc.data()['title'] ?? "materi_${doc.id}").replaceAll(RegExp(r'[^\w\s]+'), '_');
          String? parentId = doc.data()['parentFolderId'];

          if (url.isNotEmpty) {
            try {
              final relativePath = getFolderPath(parentId);
              final targetFolder = Directory('$baseMatPath/$relativePath');
              
              final res = await http.get(Uri.parse(url));
              String finalName = title;
              if (!finalName.contains('.')) {
                String ext = url.split('?').first.split('.').last;
                finalName += ".$ext";
              }
              await File('${targetFolder.path}/$finalName').writeAsBytes(res.bodyBytes);
            } catch (_) {}
          }
        }
      }
    }

    // D. NOTULENSI (SINRON DENGAN notulensi_view.dart)
    final noteSnap = await _db.collection('groups').doc(widget.groupId).collection('activities').doc(act.id).collection('notes').get();
    if (noteSnap.docs.isNotEmpty) {
      final noteDir = await Directory('$activityPath/Notulensi').create(recursive: true);
      for (var doc in noteSnap.docs) {
        final data = doc.data();
        final pdf = pw.Document();
        
        pdf.addPage(pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          theme: pw.ThemeData.withFont(base: myFont, bold: myFontBold),
          build: (pw.Context context) {
            final String rawContent = data['content'] ?? "";
            final List<String> paragraphs = rawContent.split('\n');

            return [
              pw.Text(data['title'] ?? "Tanpa Judul", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.Text("Kegiatan: ${act.title}"),
              pw.Text("Penulis: ${data['uploaderName'] ?? "User"}"),
              pw.Divider(thickness: 1),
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
        await File('${noteDir.path}/${data['title'].replaceAll(RegExp(r'[^\w\s]+'), '_')}_${data['uploaderName']}_${act.title}.pdf').writeAsBytes(await pdf.save());
      }
    }

    // E. REFLEKSI (SINRON DENGAN self_dev_view.dart)
    final refSnap = await _db.collection('groups').doc(widget.groupId).collection('activities').doc(act.id).collection('reflections').get();
    if (refSnap.docs.isNotEmpty) {
      final refDir = await Directory('$activityPath/Hasil Refleksi').create(recursive: true);
      for (var doc in refSnap.docs) {
        final data = doc.data();
        final pdf = pw.Document();

        pdf.addPage(pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          theme: pw.ThemeData.withFont(base: myFont, bold: myFontBold),
          build: (pw.Context context) {
            final String rawContent = data['content'] ?? "";
            final List<String> paragraphs = rawContent.split('\n');

            return [
              pw.Text(data['title'], style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
              pw.Text("Kegiatan: ${act.title}"),
              pw.Text("Penulis: ${data['uploaderName'] ?? "User"}"),
              pw.Divider(thickness: 1),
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
        await File('${refDir.path}/${data['title'].replaceAll(RegExp(r'[^\w\s]+'), '_')}_${data['uploaderName']}_${act.title}.pdf').writeAsBytes(await pdf.save());
      }
    }
  }

  Future<void> _saveExportToDownload(String zipSourcePath, String zipName, Directory sourceFolder, String folderName) async {
    Directory? baseDir;
    if (Platform.isAndroid) {
      baseDir = Directory('/storage/emulated/0/Download');
    } else {
      baseDir = await getApplicationDocumentsDirectory();
    }
    
    final sikawanPath = Directory('${baseDir.path}/SiKawan');
    if (!await sikawanPath.exists()) await sikawanPath.create(recursive: true);

    await File(zipSourcePath).copy("${sikawanPath.path}/$zipName");

    final targetFolder = Directory("${sikawanPath.path}/$folderName");
    if (await targetFolder.exists()) await targetFolder.delete(recursive: true);
    await targetFolder.create(recursive: true);
    
    await _copyDirectory(sourceFolder, targetFolder);
  }

  Future<void> _copyDirectory(Directory source, Directory destination) async {
    await for (var entity in source.list(recursive: false)) {
      if (entity is Directory) {
        final newDir = Directory('${destination.path}/${entity.path.split(Platform.pathSeparator).last}');
        await newDir.create(recursive: true);
        await _copyDirectory(entity, newDir);
      } else if (entity is File) {
        await entity.copy('${destination.path}/${entity.path.split(Platform.pathSeparator).last}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final grouped = _groupActivitiesByMonth();

    return Scaffold(
      backgroundColor: AppColors.bgSoft,
      appBar: const SiKawanHeader(title: "Ekspor Data"),
      drawer: SiKawanSidebar(isInGroup: true, currentGroupId: widget.groupId),
      body: Column(
        children: [
          _buildHeaderSection(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 150),
              children: grouped.keys.map((month) => _buildMonthSection(month, grouped[month]!)).toList(),
            ),
          ),
        ],
      ),
      bottomSheet: _buildBottomAction(),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)]
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Pilih Kegiatan", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.5)),
              Text("Data akan dikemas dalam Zip & Folder", style: TextStyle(color: Colors.grey, fontSize: 13)),
            ],
          ),
          IconButton(
            onPressed: () => _toggleSelectAll(_selectedActivityIds.length != _allActivities.length),
            icon: Icon(
              _selectedActivityIds.length == _allActivities.length ? Icons.deselect_rounded : Icons.select_all_rounded, 
              color: AppColors.blue600
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMonthSection(String month, List<ActivityModel> items) {
    final bool isAllSelected = items.every((a) => _selectedActivityIds.contains(a.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Row(
          children: [
            Checkbox(
              value: isAllSelected,
              activeColor: AppColors.blue600,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              onChanged: (val) {
                setState(() {
                  for (var a in items) {
                    val == true ? _selectedActivityIds.add(a.id!) : _selectedActivityIds.remove(a.id!);
                  }
                });
              },
            ),
            Text(month, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
          ],
        ),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Divider()),
        ...items.map((act) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.white, 
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 5, offset: const Offset(0, 2))]
          ),
          child: CheckboxListTile(
            value: _selectedActivityIds.contains(act.id),
            title: Text(act.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            subtitle: Text(DateFormat('dd MMMM yyyy', 'id_ID').format(act.startDate), style: const TextStyle(fontSize: 12)),
            activeColor: AppColors.blue600,
            checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            onChanged: (val) {
              setState(() {
                val == true ? _selectedActivityIds.add(act.id!) : _selectedActivityIds.remove(act.id!);
              });
            },
          ),
        )),
      ],
    );
  }

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 25, offset: const Offset(0, -5))]
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isExporting) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade100, 
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.blue600)
                ),
              ),
              const SizedBox(height: 12),
              Text(_exportStatus, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.blue600)),
              const SizedBox(height: 16),
            ],
            SizedBox(
              width: double.infinity,
              height: 55,
              child: SiKawanButton(
                text: _isExporting ? "Sedang Memproses..." : "Ekspor ${_selectedActivityIds.length} Data Kegiatan",
                onPressed: _isExporting ? () {} : () => _startExportProcess(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}