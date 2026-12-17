import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';
import '../models/notification_model.dart';
import 'package:intl/intl.dart';

class SiKawanHeader extends StatefulWidget implements PreferredSizeWidget {
  final String title;
  const SiKawanHeader({super.key, this.title = "SiKawan"});

  @override
  State<SiKawanHeader> createState() => _SiKawanHeaderState();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);
}

class _SiKawanHeaderState extends State<SiKawanHeader> {
  final NotificationService _notifService = NotificationService();
  final AuthService _auth = AuthService();

  void _showNotificationPanel(BuildContext context, List<NotificationModel> notifications) {
    showDialog(
      context: context,
      builder: (context) => Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.only(top: 60, right: 16),
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 300,
              constraints: const BoxConstraints(maxHeight: 400),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20)],
              ),
              child: notifications.isEmpty
                  ? const Padding(padding: EdgeInsets.all(20), child: Text("Tidak ada notifikasi baru", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)))
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: notifications.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final n = notifications[index];
                        return GestureDetector(
                          onTap: () async {
                            await _notifService.markAsRead(_auth.currentUser!.uid, n.id);
                            if (context.mounted) Navigator.pop(context);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: AppColors.bgSoft, borderRadius: BorderRadius.circular(12)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(n.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                const SizedBox(height: 4),
                                Text(n.body, style: const TextStyle(fontSize: 12, color: Colors.black87)),
                                const SizedBox(height: 4),
                                Text(DateFormat('HH:mm, dd MMM', 'id').format(n.timestamp), style: const TextStyle(fontSize: 10, color: Colors.grey)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = _auth.currentUser?.uid;

    return AppBar(
      title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: -1.0, color: Colors.black87)),
      centerTitle: true,
      elevation: 0,
      backgroundColor: AppColors.bgSoft,
      iconTheme: const IconThemeData(color: Colors.black87),
      actions: [
        if (uid != null)
          StreamBuilder<List<NotificationModel>>(
            stream: _notifService.streamNotifications(uid),
            builder: (context, snapshot) {
              final notifs = snapshot.data ?? [];
              return Stack(
                children: [
                  IconButton(
                    onPressed: () => _showNotificationPanel(context, notifs),
                    icon: const Icon(Icons.notifications_none_rounded, color: Colors.black87),
                  ),
                  if (notifs.isNotEmpty)
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                        constraints: const BoxConstraints(minWidth: 8, minHeight: 8),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1.0),
        child: Divider(thickness: 3, height: 1, color: Colors.grey.shade300),
      ),
    );
  }
}