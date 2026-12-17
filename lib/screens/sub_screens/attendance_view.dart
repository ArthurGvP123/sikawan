import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/group_service.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../models/attendance_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/custom_button.dart';

class AttendanceView extends StatefulWidget {
  final String groupId;
  final String activityId;
  final String activityTitle;

  const AttendanceView({
    super.key, 
    required this.groupId, 
    required this.activityId, 
    required this.activityTitle
  });

  @override
  State<AttendanceView> createState() => _AttendanceViewState();
}

class _AttendanceViewState extends State<AttendanceView> {
  final GroupService _groupService = GroupService();
  final AuthService _auth = AuthService();
  final NotificationService _notifService = NotificationService();

  String? _myRole;
  AttendanceConfig? _config;
  bool _isLoading = true;
  bool _isMarkingAttendance = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = _auth.currentUser;
    if (user != null) {
      final role = await _groupService.getUserRole(widget.groupId, user.uid);
      final config = await _groupService.getAttendanceConfig(widget.groupId, widget.activityId);
      if (mounted) {
        setState(() {
          _myRole = role;
          _config = config;
          _isLoading = false;
        });
      }
    }
  }

  void _handleAttendanceSubmit() async {
    if (_isMarkingAttendance) return;
    
    setState(() => _isMarkingAttendance = true);
    await _groupService.markAttendance(
      widget.groupId, 
      widget.activityId, 
      _auth.currentUser!.uid
    );
    await _loadData();
    if (mounted) {
      setState(() => _isMarkingAttendance = false);
    }
  }

  void _showSetupDialog() async {
    DateTime start = _config?.startTime ?? DateTime.now();
    DateTime end = _config?.endTime ?? DateTime.now().add(const Duration(hours: 2));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))),
              const SizedBox(height: 24),
              const Text("Konfigurasi absensi", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.5)),
              const SizedBox(height: 8),
              Text("Tentukan kapan anggota dapat melakukan presensi.", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
              const SizedBox(height: 24),
              
              _buildTimeTile("Waktu mulai", start, (newDate) => setModalState(() => start = newDate)),
              const SizedBox(height: 12),
              _buildTimeTile("Waktu selesai", end, (newDate) => setModalState(() => end = newDate)),
              
              const SizedBox(height: 32),
              SiKawanButton(
                text: _config?.isConfigured == true ? "Simpan perubahan" : "Buka absensi sekarang",
                onPressed: () async {
                  final newConfig = AttendanceConfig(startTime: start, endTime: end, isConfigured: true);
                  await _groupService.saveAttendanceConfig(widget.groupId, widget.activityId, newConfig);
                  
                  await _notifService.sendGroupNotification(
                    groupId: widget.groupId,
                    title: "Absensi dibuka!",
                    body: "Silahkan lakukan absensi untuk kegiatan ${widget.activityTitle}",
                  );

                  if (context.mounted) {
                    Navigator.pop(context);
                    _loadData();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeTile(String label, DateTime time, Function(DateTime) onPicked) {
    return Container(
      decoration: BoxDecoration(color: AppColors.bgSoft, borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        title: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
        subtitle: Text(DateFormat('HH:mm, dd MMMM yyyy', 'id').format(time), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
        trailing: const Icon(Icons.calendar_today_rounded, size: 20, color: AppColors.blue600),
        onTap: () async {
          final timePicked = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(time));
          if (timePicked != null) {
            onPicked(DateTime(time.year, time.month, time.day, timePicked.hour, timePicked.minute));
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    final now = DateTime.now();
    final bool isAdmin = _myRole == 'Admin';
    final bool isStarted = _config != null && now.isAfter(_config!.startTime);
    final bool isExpired = _config != null && now.isAfter(_config!.endTime);
    final bool canConfigure = isAdmin && !isStarted;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 30, offset: const Offset(0, 10))],
            ),
            child: Column(
              children: [
                Text(
                  isExpired ? "ABSENSI DITUTUP" : (isStarted ? "ABSENSI BERLANGSUNG" : "ABSENSI BELUM DIMULAI"),
                  style: TextStyle(
                    color: isExpired ? Colors.redAccent : (isStarted ? Colors.green : Colors.orange),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _config?.isConfigured == true
                      ? "${DateFormat('HH:mm').format(_config!.startTime)} — ${DateFormat('HH:mm').format(_config!.endTime)}"
                      : "Belum diatur",
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1),
                ),
                const SizedBox(height: 8),
                Text(
                  _config?.isConfigured == true ? DateFormat('dd MMMM yyyy', 'id').format(_config!.startTime) : "Admin belum menetapkan waktu",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontWeight: FontWeight.w500),
                ),
                if (canConfigure) ...[
                  const SizedBox(height: 20),
                  const Divider(),
                  TextButton.icon(
                    onPressed: _showSetupDialog,
                    icon: const Icon(Icons.settings_suggest_rounded, size: 18),
                    label: const Text("Modifikasi periode absensi", style: TextStyle(fontWeight: FontWeight.bold)),
                  )
                ]
              ],
            ),
          ),

          const SizedBox(height: 32),

          if (_config?.isConfigured == true && isStarted && !isExpired)
            SiKawanButton(
              text: _isMarkingAttendance ? "Memproses..." : "Klik untuk Hadir",
              // PERBAIKAN: Gunakan fungsi kosong () {} daripada null untuk tipe VoidCallback non-nullable
              onPressed: _isMarkingAttendance ? () {} : _handleAttendanceSubmit,
            ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),

          const SizedBox(height: 40),

          const Text("Daftar Kehadiran", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          const SizedBox(height: 20),
          
          _buildAttendanceLists(),
        ],
      ),
    );
  }

  Widget _buildAttendanceLists() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _groupService.getGroupMembers(widget.groupId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: LinearProgressIndicator());
        
        return StreamBuilder<List<String>>(
          stream: _groupService.getAttendedUserIds(widget.groupId, widget.activityId),
          builder: (context, attendSnapshot) {
            final attendedIds = attendSnapshot.data ?? [];
            final allMembers = snapshot.data!;
            
            final sudahAbsen = allMembers.where((m) => attendedIds.contains(m['uid'])).toList();
            final belumAbsen = allMembers.where((m) => !attendedIds.contains(m['uid'])).toList();

            return Column(
              children: [
                _buildSection("Sudah Hadir", sudahAbsen, Colors.green, true),
                const SizedBox(height: 24),
                _buildSection("Belum Hadir", belumAbsen, Colors.grey, false),
                const SizedBox(height: 100),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSection(String title, List<Map<String, dynamic>> members, Color color, bool isPresent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color, letterSpacing: 0.5)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
              child: Text("${members.length} Orang", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
            )
          ],
        ),
        const SizedBox(height: 12),
        if (members.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
            child: const Text("Tidak ada data", textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
          )
        else
          ...members.map((m) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isPresent ? color.withValues(alpha: 0.2) : Colors.grey.shade100),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: CircleAvatar(
                backgroundColor: AppColors.bgSoft,
                backgroundImage: m['photoUrl'] != null ? NetworkImage(m['photoUrl']) : null,
                child: m['photoUrl'] == null ? const Icon(Icons.person, color: Colors.grey) : null,
              ),
              title: Text(m['name'] ?? "User", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              subtitle: Text(m['role'] ?? "Anggota", style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              trailing: Icon(isPresent ? Icons.verified_rounded : Icons.pending_rounded, color: color.withValues(alpha: 0.5), size: 20),
            ),
          )),
      ],
    );
  }
}