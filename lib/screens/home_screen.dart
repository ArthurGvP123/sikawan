import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart'; 
import 'package:intl/date_symbol_data_local.dart';
import '../widgets/app_header.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/custom_button.dart';
import '../widgets/double_back_pop_scope.dart';
import '../theme/app_theme.dart';
import '../services/group_service.dart';
import '../services/auth_service.dart';
import '../models/group_model.dart'; 
import '../models/activity_model.dart'; 
import 'group_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GroupService _groupService = GroupService();
  final AuthService _auth = AuthService();

  // Variabel State Kalender
  DateTime _focusedDay = DateTime.now();
  
  // Penyimpanan aktivitas dari seluruh grup
  final Map<String, List<ActivityModel>> _activitiesByGroup = {};
  final Map<String, String> _groupIdToName = {}; 
  List<ActivityModel> _allActivities = [];

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null);
    _initGlobalActivitiesListener();
  }

  void _initGlobalActivitiesListener() {
    final user = _auth.currentUser;
    if (user != null) {
      _groupService.getUserGroups(user.uid).listen((groups) {
        for (var group in groups) {
          _groupIdToName[group.groupId] = group.name;

          _groupService.getActivities(group.groupId).listen((activities) {
            if (mounted) {
              setState(() {
                _groupIdToName[group.groupId] = group.name;
                _activitiesByGroup[group.groupId] = activities;
                _allActivities = _activitiesByGroup.values.expand((e) => e).toList();
              });
            }
          });
        }
      });
    }
  }

  List<ActivityModel> _getEventsForDay(DateTime day) {
    return _allActivities.where((activity) {
      if (activity.isRange && activity.endDate != null) {
        final start = DateTime(activity.startDate.year, activity.startDate.month, activity.startDate.day);
        final end = DateTime(activity.endDate!.year, activity.endDate!.month, activity.endDate!.day);
        final current = DateTime(day.year, day.month, day.day);
        return current.isAtSameMomentAs(start) || 
               current.isAtSameMomentAs(end) || 
               (current.isAfter(start) && current.isBefore(end));
      }
      return isSameDay(activity.startDate, day);
    }).toList();
  }

  // OPTIMASI: Popup sekarang menerima parameter tanggal terpilih secara langsung
  void _showEventsDialog(DateTime selectedDay, List<ActivityModel> events) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Column(
          children: [
            const Icon(Icons.event_note_rounded, color: AppColors.blue600, size: 40),
            const SizedBox(height: 12),
            Text(
              DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(selectedDay),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: events.length,
            separatorBuilder: (context, index) => const Divider(),
            itemBuilder: (context, index) {
              final event = events[index];
              String originGroupName = "Grup Tidak Diketahui";
              
              _activitiesByGroup.forEach((groupId, list) {
                if (list.any((a) => a.id == event.id)) {
                  originGroupName = _groupIdToName[groupId] ?? "Grup...";
                }
              });

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.blue600, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      event.description,
                      style: const TextStyle(fontSize: 13, color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.blue600.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.groups_rounded, size: 12, color: AppColors.blue600),
                              const SizedBox(width: 6),
                              Text(
                                originGroupName,
                                style: const TextStyle(fontSize: 10, color: AppColors.blue600, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tutup", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showGroupOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "Kelola Grup",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: SiKawanButton(
                text: "Buat Grup Baru",
                onPressed: () {
                  Navigator.pop(context);
                  _showCreateGroupForm();
                },
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 55,
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.grey, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  _showJoinGroupForm();
                },
                child: const Text(
                  "Gabung Grup Via Kode",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateGroupForm() {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          "Buat Grup Baru",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: "Nama Grup",
                prefixIcon: Icon(Icons.edit_note),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: "Deskripsi Singkat",
                prefixIcon: Icon(Icons.description_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 120,
            child: SiKawanButton(
              text: "Simpan",
              onPressed: () async {
                final uid = _auth.currentUser?.uid;
                if (uid != null && nameController.text.isNotEmpty) {
                  String? gid = await _groupService.createGroup(
                    name: nameController.text.trim(),
                    description: descController.text.trim(),
                    adminUid: uid,
                  );
                  if (context.mounted && gid != null) {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GroupScreen(groupId: gid),
                      ),
                    );
                  }
                }
              },
            ),
          )
        ],
      ),
    );
  }

  void _showJoinGroupForm() {
    final codeController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
        title: const Center(
          child: Text(
            "Gabung Grup",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Masukkan kode ID grup di bawah ini",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: codeController,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 8,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.bgSoft,
                hintText: "......",
                hintStyle: const TextStyle(color: Colors.grey, letterSpacing: 8),
                contentPadding: const EdgeInsets.symmetric(vertical: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              maxLength: 6,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 120,
            child: SiKawanButton(
              text: "Gabung",
              onPressed: () async {
                final uid = _auth.currentUser?.uid;
                if (uid != null && codeController.text.length == 6) {
                  var res = await _groupService.joinGroup(
                    codeController.text.toUpperCase(),
                    uid,
                  );
                  if (context.mounted) {
                    if (res['success']) {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GroupScreen(
                            groupId: codeController.text.toUpperCase(),
                          ),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(res['message'])),
                      );
                    }
                  }
                }
              },
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return DoubleBackPopScope(
      child: Scaffold(
        backgroundColor: AppColors.bgSoft,
        appBar: const SiKawanHeader(title: "Beranda"),
        drawer: const SiKawanSidebar(),
        body: StreamBuilder<List<GroupModel>>(
          stream: user != null
              ? _groupService.getUserGroups(user.uid)
              : const Stream.empty(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final groups = snapshot.data ?? [];

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              itemCount: groups.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 15,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: TableCalendar(
                          locale: 'id_ID',
                          focusedDay: _focusedDay,
                          firstDay: DateTime.utc(2020, 1, 1),
                          lastDay: DateTime.utc(2030, 12, 31),
                          headerStyle: const HeaderStyle(
                            formatButtonVisible: false,
                            titleCentered: true,
                            titleTextStyle: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          // PERUBAIKAN:selectedDayPredicate di-set false agar penanda tidak berpindah
                          selectedDayPredicate: (day) => false,
                          onDaySelected: (selectedDay, focusedDay) {
                            // OPTIMASI: Langsung tampilkan popup tanpa setState refresh halaman
                            final events = _getEventsForDay(selectedDay);
                            if (events.isNotEmpty) {
                              _showEventsDialog(selectedDay, events);
                            }
                            // Update focusedDay secara internal agar kalender tetap sinkron saat ganti bulan
                            _focusedDay = focusedDay;
                          },
                          eventLoader: _getEventsForDay,
                          calendarBuilders: CalendarBuilders(
                            // PERBAIKAN: Hari ini dibuat gradien tetap
                            todayBuilder: (context, day, focusedDay) {
                              return Center(
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(
                                    gradient: AppColors.primaryGradient,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${day.day}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                            markerBuilder: (context, date, events) {
                              if (events.isNotEmpty) {
                                return Positioned(
                                  bottom: 1,
                                  child: Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: AppColors.blue600,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                );
                              }
                              return null;
                            },
                          ),
                        ),
                      ),
                      
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20, left: 4),
                        child: const Text(
                          "Grup Anda",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ).animate().fadeIn().slideX(begin: -0.1, end: 0),
                      ),

                      if (groups.isEmpty)
                        Center(
                          child: Column(
                            children: [
                              const SizedBox(height: 20),
                              const Icon(Icons.groups_outlined, size: 60, color: Colors.grey),
                              const SizedBox(height: 12),
                              const Text("Belum ada grup yang diikuti", style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        ),
                    ],
                  );
                }

                final group = groups[index - 1];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 15,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => GroupScreen(groupId: group.groupId),
                            ),
                          );
                        },
                        child: Stack(
                          children: [
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              width: 6,
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: AppColors.primaryGradient,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
                              child: Row(
                                children: [
                                  ShaderMask(
                                    shaderCallback: (bounds) => AppColors.primaryGradient.createShader(bounds),
                                    child: const Icon(
                                      Icons.group_work_rounded,
                                      size: 32,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          group.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          group.description,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppColors.bgSoft,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            "ID: ${group.groupId}",
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                              letterSpacing: 1,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 14,
                                    color: Colors.grey,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ).animate().fadeIn(delay: (index * 80).ms).slideY(begin: 0.2, end: 0);
              },
            );
          },
        ),
        floatingActionButton: Container(
          width: 65,
          height: 65,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.primaryGradient,
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 10,
                offset: Offset(0, 4),
              )
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _showGroupOptions,
              customBorder: const CircleBorder(),
              child: const Icon(
                Icons.group_add_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
        ),
      ),
    );
  }
}