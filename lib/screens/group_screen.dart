import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/group_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../models/activity_model.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/custom_button.dart';
import 'activity_screen.dart'; // Import halaman baru

class GroupScreen extends StatefulWidget {
  final String groupId;
  const GroupScreen({super.key, required this.groupId});

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen> {
  final GroupService _groupService = GroupService();
  final AuthService _auth = AuthService();
  final NotificationService _notifService = NotificationService();
  
  String? _myRole;
  String _archiveSearchQuery = "";
  DateTime _focusedDay = DateTime.now();
  bool _isLoading = true;
  List<ActivityModel> _allActivities = [];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    try {
      await initializeDateFormatting('id_ID', null);
      final user = _auth.currentUser;
      if (user != null) {
        final role = await _groupService.getUserRole(widget.groupId, user.uid);
        if (mounted) setState(() { _myRole = role; _isLoading = false; });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // OPSI MANAJEMEN UNTUK ADMIN
  void _showAdminOptions(ActivityModel activity) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(activity.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.open_in_new_rounded, color: Colors.black87),
                title: const Text("Buka Kegiatan", style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(context);
                  _openActivity(activity);
                },
              ),
              ListTile(
                leading: const Icon(Icons.archive_rounded, color: Colors.orange),
                title: const Text("Arsipkan Kegiatan", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.orange)),
                onTap: () async {
                  Navigator.pop(context);
                  await _groupService.archiveActivity(widget.groupId, activity.id!);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                title: const Text("Hapus Permanen", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.redAccent)),
                onTap: () async {
                  Navigator.pop(context);
                  _confirmDelete(activity);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(ActivityModel activity) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hapus kegiatan", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Apakah anda yakin ingin menghapus kegiatan ini secara permanen?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(context);
              await _groupService.deleteActivity(widget.groupId, activity.id!);
            }, 
            child: const Text("Ya, hapus")
          ),
        ],
      ),
    );
  }

  void _openActivity(ActivityModel activity) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ActivityScreen(
          groupId: widget.groupId, 
          activityId: activity.id!, // FIXED: Added missing required parameter
          activityTitle: activity.title
        ),
      ),
    );
  }

// ... (Sisa kode tetap sama)

  // --- LOGIKA KALENDER DAN FORM TETAP SAMA SEPERTI VERSI SEBELUMNYA ---
  List<ActivityModel> _getActivitiesForDay(DateTime day) {
    return _allActivities.where((activity) {
      final start = DateTime(activity.startDate.year, activity.startDate.month, activity.startDate.day);
      final current = DateTime(day.year, day.month, day.day);
      if (!activity.isRange) return start == current;
      final end = DateTime(activity.endDate!.year, activity.endDate!.month, activity.endDate!.day);
      return (current.isAtSameMomentAs(start) || current.isAfter(start)) && (current.isAtSameMomentAs(end) || current.isBefore(end));
    }).toList();
  }

  void _showActivityPopup(DateTime day, List<ActivityModel> activities) {
    if (activities.isEmpty) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(DateFormat('dd MMMM yyyy', 'id').format(day), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: activities.map((a) => ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: () { Navigator.pop(context); _openActivity(a); },
            title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            subtitle: Text(a.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
            trailing: const Icon(Icons.chevron_right_rounded, size: 18),
          )).toList(),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Tutup"))],
      ),
    );
  }

  void _showAddActivityForm() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    DateTime start = DateTime.now();
    DateTime? end;
    bool isRange = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text("Tambah kegiatan baru", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextField(controller: titleController, decoration: const InputDecoration(labelText: "Nama kegiatan", prefixIcon: Icon(Icons.event_note_rounded))),
              const SizedBox(height: 16),
              TextField(controller: descController, decoration: const InputDecoration(labelText: "Deskripsi singkat", prefixIcon: Icon(Icons.description_outlined))),
              const SizedBox(height: 16),
              SwitchListTile(title: const Text("Gunakan rentang tanggal (periode)", style: TextStyle(fontSize: 14)), value: isRange, onChanged: (val) => setModalState(() => isRange = val)),
              ListTile(
                title: Text(isRange ? "Mulai: ${DateFormat('dd MMM yyyy', 'id').format(start)}" : "Tanggal: ${DateFormat('dd MMM yyyy', 'id').format(start)}"),
                trailing: const Icon(Icons.calendar_month_rounded),
                onTap: () async {
                  final picked = await showDatePicker(context: context, initialDate: start, firstDate: DateTime(2020), lastDate: DateTime(2100));
                  if (picked != null) setModalState(() => start = picked);
                },
              ),
              if (isRange)
                ListTile(
                  title: Text("Selesai: ${end != null ? DateFormat('dd MMM yyyy', 'id').format(end!) : 'Pilih tanggal'}"),
                  trailing: const Icon(Icons.calendar_month_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(context: context, initialDate: end ?? start, firstDate: start, lastDate: DateTime(2100));
                    if (picked != null) setModalState(() => end = picked);
                  },
                ),
              const SizedBox(height: 24),
              SiKawanButton(
                text: "Simpan kegiatan",
                onPressed: () async {
                  if (titleController.text.isNotEmpty && descController.text.isNotEmpty) {
                    final activity = ActivityModel(
                      title: titleController.text.trim(),
                      description: descController.text.trim(),
                      startDate: start,
                      endDate: isRange ? end : null,
                      isRange: isRange,
                    );
                    await _groupService.addActivity(widget.groupId, activity);
                    await _notifService.sendGroupNotification(groupId: widget.groupId, title: "Kegiatan Baru!", body: "Admin menambahkan kegiatan: ${activity.title}");
                    if (context.mounted) Navigator.pop(context);
                  }
                },
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = _myRole == 'Admin';
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

    return Scaffold(
      backgroundColor: AppColors.bgSoft,
      appBar: const SiKawanHeader(title: "Kegiatan"),
      drawer: SiKawanSidebar(isInGroup: true, currentGroupId: widget.groupId),
      floatingActionButton: isAdmin 
          ? Container(
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.primaryGradient),
              child: FloatingActionButton(backgroundColor: Colors.transparent, elevation: 0, onPressed: _showAddActivityForm, child: const Icon(Icons.add_task_rounded, color: Colors.white, size: 28)),
            )
          : null,
      body: _isLoading 
      ? const Center(child: CircularProgressIndicator())
      : StreamBuilder<List<ActivityModel>>(
          stream: _groupService.getActivities(widget.groupId),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            _allActivities = snapshot.data!;
            
            final activeList = _allActivities.where((a) {
              final checkDate = a.endDate ?? a.startDate;
              return !checkDate.isBefore(today);
            }).toList();
            
            final archiveList = _allActivities.where((a) {
              final checkDate = a.endDate ?? a.startDate;
              return checkDate.isBefore(today);
            }).toList();

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCalendarCard(),
                  const Padding(padding: EdgeInsets.fromLTRB(24, 32, 24, 16), child: Text("Kegiatan Aktif", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  
                  if (activeList.isEmpty) _buildEmptyState("Tidak ada kegiatan aktif saat ini")
                  else ListView.builder(
                    shrinkWrap: true, 
                    physics: const NeverScrollableScrollPhysics(), 
                    padding: const EdgeInsets.symmetric(horizontal: 24), 
                    itemCount: activeList.length, 
                    itemBuilder: (context, index) => _buildActivityCard(activeList[index], isAdmin: isAdmin)
                  ),
                  
                  const SizedBox(height: 32),
                  Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 24),
                      title: const Text("Arsip Kegiatan", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                          child: TextField(
                            onChanged: (val) => setState(() => _archiveSearchQuery = val.toLowerCase()),
                            decoration: InputDecoration(hintText: "Cari nama di arsip...", prefixIcon: const Icon(Icons.search_rounded), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
                          ),
                        ),
                        const Divider(indent: 24, endIndent: 24),
                        ...archiveList.where((a) => a.title.toLowerCase().contains(_archiveSearchQuery)).map((a) => Padding(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4), child: _buildActivityCard(a, isAdmin: isAdmin, isArchived: true))),
                        if (archiveList.isEmpty) _buildEmptyState("Belum ada kegiatan yang diarsipkan"),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            );
          },
        ),
    );
  }

  Widget _buildCalendarCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20)]),
      child: TableCalendar(
        locale: 'id_ID',
        firstDay: DateTime(2020),
        lastDay: DateTime(2100),
        focusedDay: _focusedDay,
        eventLoader: _getActivitiesForDay,
        calendarFormat: CalendarFormat.month,
        onDaySelected: (selectedDay, focusedDay) {
          final events = _getActivitiesForDay(selectedDay);
          if (events.isNotEmpty) _showActivityPopup(selectedDay, events);
          setState(() => _focusedDay = focusedDay);
        },
        headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
        calendarStyle: CalendarStyle(
          todayDecoration: const BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle),
          markerDecoration: const BoxDecoration(color: AppColors.blue600, shape: BoxShape.circle),
          markerSize: 7,
        ),
        onPageChanged: (focusedDay) => _focusedDay = focusedDay,
      ),
    ).animate().fadeIn().slideY(begin: 0.1, end: 0);
  }

  Widget _buildActivityCard(ActivityModel activity, {required bool isAdmin, bool isArchived = false}) {
    String dateLabel = DateFormat('dd MMM yyyy', 'id').format(activity.startDate);
    if (activity.isRange && activity.endDate != null) {
      dateLabel += " - ${DateFormat('dd MMM yyyy', 'id').format(activity.endDate!)}";
    }

    return GestureDetector(
      onTap: () {
        if (isArchived) {
          _openActivity(activity);
        } else if (isAdmin) {
          _showAdminOptions(activity);
        } else {
          _openActivity(activity);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isArchived ? Colors.grey.shade200 : Colors.transparent),
          boxShadow: isArchived ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(activity.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isArchived ? Colors.grey : Colors.black87))),
                Icon(Icons.chevron_right_rounded, color: isArchived ? Colors.grey.shade300 : Colors.grey),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.calendar_today_rounded, size: 14, color: isArchived ? Colors.grey : AppColors.blue600),
                const SizedBox(width: 8),
                Text(dateLabel, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isArchived ? Colors.grey : Colors.grey.shade700)),
              ],
            ),
            const SizedBox(height: 12),
            Text(activity.description, style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4)),
          ],
        ),
      ),
    ).animate().fadeIn();
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Text(message, style: const TextStyle(color: Colors.grey, fontSize: 13), textAlign: TextAlign.center),
      ),
    );
  }
}