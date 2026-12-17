import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification_model.dart';

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Mendapatkan notifikasi milik user tertentu
  Stream<List<NotificationModel>> streamNotifications(String uid) {
    return _db.collection('users').doc(uid).collection('notifications')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => NotificationModel.fromMap(doc.id, doc.data())).toList());
  }

  // Menghapus notifikasi (menandai telah dibaca)
  Future<void> markAsRead(String uid, String notificationId) async {
    await _db.collection('users').doc(uid).collection('notifications').doc(notificationId).delete();
  }

  // Mengirim notifikasi ke seluruh anggota grup (Logika Admin)
  Future<void> sendGroupNotification({required String groupId, required String title, required String body}) async {
    final members = await _db.collection('groups').doc(groupId).collection('members').get();
    for (var doc in members.docs) {
      await _db.collection('users').doc(doc.id).collection('notifications').add({
        'title': title,
        'body': body,
        'timestamp': FieldValue.serverTimestamp(),
        'groupId': groupId,
      });
    }
  }
}