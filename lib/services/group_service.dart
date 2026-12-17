import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/group_model.dart';
import '../models/activity_model.dart';
import '../models/attendance_model.dart';

class GroupService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String _generateGroupId() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return String.fromCharCodes(Iterable.generate(
        6, (_) => chars.codeUnitAt(Random().nextInt(chars.length))));
  }

  Future<String?> createGroup({
    required String name,
    required String description,
    required String adminUid,
  }) async {
    try {
      String groupId = _generateGroupId();
      GroupModel newGroup = GroupModel(
        groupId: groupId,
        name: name,
        description: description,
        createdBy: adminUid,
        createdAt: DateTime.now(),
      );

      await _db.collection('groups').doc(groupId).set(newGroup.toMap());
      await _db.collection('groups').doc(groupId).collection('members').doc(adminUid).set({
        'uid': adminUid,
        'role': 'Admin',
        'joinedAt': FieldValue.serverTimestamp(),
      });

      return groupId;
    } catch (e) {
      debugPrint("Error create group: $e");
      return null;
    }
  }

  Future<Map<String, dynamic>> joinGroup(String groupId, String userUid) async {
    try {
      DocumentSnapshot groupDoc = await _db.collection('groups').doc(groupId).get();
      if (!groupDoc.exists) {
        return {'success': false, 'message': 'Kode grup tidak ditemukan.'};
      }
      DocumentSnapshot memberDoc = await _db.collection('groups').doc(groupId).collection('members').doc(userUid).get();
      if (memberDoc.exists) {
        return {'success': false, 'message': 'Anda sudah berada di grup ini.'};
      }
      await _db.collection('groups').doc(groupId).collection('members').doc(userUid).set({
        'uid': userUid,
        'role': 'Anggota',
        'joinedAt': FieldValue.serverTimestamp(),
      });
      return {'success': true, 'message': 'Berhasil bergabung!', 'data': groupDoc.data()};
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan: $e'};
    }
  }

  Future<GroupModel?> getGroupDetails(String groupId) async {
    try {
      DocumentSnapshot doc = await _db.collection('groups').doc(groupId).get();
      if (doc.exists) {
        return GroupModel.fromMap(doc.data() as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint("Error fetch group: $e");
    }
    return null;
  }

  Stream<List<GroupModel>> getUserGroups(String uid) {
    return _db.collectionGroup('members')
        .where('uid', isEqualTo: uid)
        .snapshots()
        .asyncMap((snapshot) async {
          List<GroupModel> groups = [];
          for (var doc in snapshot.docs) {
            String groupId = doc.reference.parent.parent!.id;
            GroupModel? group = await getGroupDetails(groupId);
            if (group != null) groups.add(group);
          }
          return groups;
        });
  }

  Future<String?> getUserRole(String groupId, String uid) async {
    try {
      DocumentSnapshot doc = await _db.collection('groups').doc(groupId).collection('members').doc(uid).get();
      return doc.exists ? doc.get('role') : null;
    } catch (e) {
      return null;
    }
  }

  Future<bool> updateGroupInfo(String groupId, {required String name, required String description}) async {
    try {
      await _db.collection('groups').doc(groupId).update({
        'name': name,
        'description': description,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  Stream<List<Map<String, dynamic>>> getGroupMembers(String groupId) {
    return _db.collection('groups').doc(groupId).collection('members').snapshots().asyncMap((snapshot) async {
      List<Map<String, dynamic>> memberList = [];
      for (var doc in snapshot.docs) {
        String uid = doc.get('uid');
        String role = doc.get('role');
        DocumentSnapshot userDoc = await _db.collection('users').doc(uid).get();
        if (userDoc.exists) {
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
          userData['role'] = role;
          memberList.add(userData);
        }
      }
      memberList.sort((a, b) {
        if (a['role'] == 'Admin' && b['role'] != 'Admin') return -1;
        if (a['role'] != 'Admin' && b['role'] == 'Admin') return 1;
        return (a['name'] ?? '').compareTo(b['name'] ?? '');
      });
      return memberList;
    });
  }

  Future<bool> updateMemberRole(String groupId, String uid, String newRole) async {
    try {
      await _db.collection('groups').doc(groupId).collection('members').doc(uid).update({
        'role': newRole,
      });
      return true;
    } catch (e) {
      debugPrint("Error update role: $e");
      return false;
    }
  }
  
  Future<int> getAdminCount(String groupId) async {
    final snapshot = await _db.collection('groups').doc(groupId).collection('members')
        .where('role', isEqualTo: 'Admin').get();
    return snapshot.docs.length;
  }

  Future<bool> leaveGroup(String groupId, String uid) async {
    try {
      await _db.collection('groups').doc(groupId).collection('members').doc(uid).delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<int> getTotalMemberCount(String groupId) async {
    final snapshot = await _db.collection('groups').doc(groupId).collection('members').get();
    return snapshot.docs.length;
  }

  Future<bool> deleteGroup(String groupId) async {
    try {
      var members = await _db.collection('groups').doc(groupId).collection('members').get();
      for (var doc in members.docs) {
        await doc.reference.delete();
      }
      await _db.collection('groups').doc(groupId).delete();
      return true;
    } catch (e) {
      debugPrint("Error delete group: $e");
      return false;
    }
  }

  Future<bool> addActivity(String groupId, ActivityModel activity) async {
    try {
      await _db.collection('groups').doc(groupId).collection('activities').add(activity.toMap());
      return true;
    } catch (e) {
      return false;
    }
  }

  Stream<List<ActivityModel>> getActivities(String groupId) {
    return _db
        .collection('groups')
        .doc(groupId)
        .collection('activities')
        .orderBy('startDate', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ActivityModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  Future<bool> deleteActivity(String groupId, String activityId) async {
    try {
      await _db.collection('groups').doc(groupId).collection('activities').doc(activityId).delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> archiveActivity(String groupId, String activityId) async {
    try {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await _db.collection('groups').doc(groupId).collection('activities').doc(activityId).update({
        'endDate': yesterday,
        'startDate': yesterday,
        'isRange': false
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<AttendanceConfig?> getAttendanceConfig(String groupId, String activityId) async {
    try {
      final doc = await _db.collection('groups').doc(groupId)
          .collection('activities').doc(activityId).get();
      
      if (doc.exists && doc.data()!.containsKey('attendanceConfig')) {
        return AttendanceConfig.fromMap(doc.data()!['attendanceConfig']);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> saveAttendanceConfig(String groupId, String activityId, AttendanceConfig config) async {
    await _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId).update({
      'attendanceConfig': config.toMap(),
    });
  }

  Future<void> markAttendance(String groupId, String activityId, String uid) async {
    await _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('attendance').doc(uid).set({
      'timestamp': FieldValue.serverTimestamp(),
      'uid': uid,
    });
  }

  Stream<List<String>> getAttendedUserIds(String groupId, String activityId) {
    return _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('attendance')
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.id).toList());
  }

  Stream<List<Map<String, dynamic>>> getDocumentation(String groupId, String activityId) {
    return _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('documentation')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => {
          ...doc.data(),
          'id': doc.id,
        }).toList());
  }

  Future<void> addDocumentation(String groupId, String activityId, Map<String, dynamic> data) async {
    await _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('documentation').add(data);
  }

  Future<void> deleteDocumentation(String groupId, String activityId, String docId) async {
    await _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('documentation').doc(docId).delete();
  }

  // --- MATERI DENGAN DUKUNGAN FOLDER (FIXED LOGIC) ---

  Stream<List<Map<String, dynamic>>> getMaterials(String groupId, String activityId, {String? parentFolderId}) {
    // PERBAIKAN: Gunakan filter .where('parentFolderId', isEqualTo: parentFolderId) 
    // untuk memastikan file tidak bocor ke direktori lain (Materi Utama).
    return _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('materials')
        .where('parentFolderId', isEqualTo: parentFolderId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => {
          ...doc.data(),
          'id': doc.id,
        }).toList());
  }

  Future<void> checkAndCreateDefaultFolders(String groupId, String activityId) async {
    final collection = _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('materials');

    final folders = ['Materi', 'Praktik'];
    
    for (var folderName in folders) {
      final snap = await collection
          .where('type', isEqualTo: 'folder')
          .where('title', isEqualTo: folderName)
          .where('parentFolderId', isEqualTo: null) // Cek hanya di level Root
          .get();

      if (snap.docs.isEmpty) {
        await collection.add({
          'title': folderName,
          'type': 'folder',
          'parentFolderId': null, // Folder default selalu di Root
          'uploaderId': 'system',
          'timestamp': DateTime.now().toIso8601String(),
        });
      }
    }
  }

  Future<void> addMaterial(String groupId, String activityId, Map<String, dynamic> data) async {
    await _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('materials').add(data);
  }

  Future<void> deleteMaterial(String groupId, String activityId, String materialId) async {
    await _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('materials').doc(materialId).delete();
  }

  Stream<List<Map<String, dynamic>>> getNotes(String groupId, String activityId) {
    return _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('notes')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => {
          ...doc.data(),
          'id': doc.id,
        }).toList());
  }

  Future<void> saveNote(String groupId, String activityId, Map<String, dynamic> data, {String? noteId}) async {
    if (noteId == null) {
      await _db.collection('groups').doc(groupId).collection('activities').doc(activityId).collection('notes').add(data);
    } else {
      await _db.collection('groups').doc(groupId).collection('activities').doc(activityId).collection('notes').doc(noteId).update(data);
    }
  }

  Future<void> deleteNote(String groupId, String activityId, String noteId) async {
    await _db.collection('groups').doc(groupId).collection('activities').doc(activityId).collection('notes').doc(noteId).delete();
  }

  Stream<List<Map<String, dynamic>>> getReflections(String groupId, String activityId) {
    return _db.collection('groups').doc(groupId)
        .collection('activities').doc(activityId)
        .collection('reflections')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => {
          ...doc.data(),
          'id': doc.id,
        }).toList());
  }

  Future<void> saveReflection(String groupId, String activityId, Map<String, dynamic> data, {String? reflectionId}) async {
    if (reflectionId == null) {
      await _db.collection('groups').doc(groupId).collection('activities').doc(activityId).collection('reflections').add(data);
    } else {
      await _db.collection('groups').doc(groupId).collection('activities').doc(activityId).collection('reflections').doc(reflectionId).update(data);
    }
  }

  Future<void> deleteReflection(String groupId, String activityId, String reflectionId) async {
    await _db.collection('groups').doc(groupId).collection('activities').doc(activityId).collection('reflections').doc(reflectionId).delete();
  }
}