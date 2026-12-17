import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- Getters ---

  // Mendengarkan perubahan status login
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Mendapatkan data user yang sedang login saat ini dari Firebase Auth
  User? get currentUser => _auth.currentUser;

  // --- Profile Logic ---

  // Cek kelengkapan profil di Firestore
  Future<bool> isProfileComplete(String uid) async {
    try {
      DocumentSnapshot doc = await _db.collection('users').doc(uid).get();
      return doc.exists;
    } catch (e) {
      debugPrint("Check Profile Error: $e");
      return false;
    }
  }

  // Mengambil data lengkap user dari Firestore berdasarkan UID
  Future<UserModel?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint("Error fetching user data: $e");
    }
    return null;
  }

  // Memperbarui data profil (Hanya Nama & Institusi, sesuai permintaan)
  Future<bool> updateUserData(String uid, {required String name, required String institution}) async {
    try {
      await _db.collection('users').doc(uid).update({
        'name': name,
        'institution': institution,
        'updatedAt': FieldValue.serverTimestamp(), // Menambahkan timestamp pembaruan
      });
      debugPrint("Profile Updated Successfully");
      return true;
    } catch (e) {
      debugPrint("Error updating profile: $e");
      return false;
    }
  }

  // --- Login Manual (Email/Password) ---
  Future<User?> loginWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      return result.user;
    } catch (e) {
      debugPrint("Error Login: $e");
      return null;
    }
  }

  // --- Registrasi Akun Baru ---
  Future<User?> registerAccount({
    required String email,
    required String password,
    required String name,
    required String institution,
  }) async {
    try {
      // 1. Buat user di Firebase Auth
      UserCredential result = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      
      User? user = result.user;

      if (user != null) {
        // 2. Buat objek UserModel
        UserModel newUser = UserModel(
          uid: user.uid,
          email: email,
          name: name,
          institution: institution,
        );
        // 3. Simpan ke Firestore
        await _saveUserToFirestore(newUser);
        return user;
      }
      return null;
    } catch (e) {
      debugPrint("Error Register: $e");
      return null;
    }
  }

  // Fungsi internal simpan data ke Firestore (Set Awal / Full Update)
  Future<void> _saveUserToFirestore(UserModel user) async {
    try {
      await _db.collection('users').doc(user.uid).set(
        user.toMap(), 
        SetOptions(merge: true)
      );
      debugPrint("Firestore Data Saved Successfully");
    } catch (e) {
      debugPrint("Firestore Write Error: $e");
      rethrow;
    }
  }

  // --- Sign Out ---
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint("Logout Error: $e");
    }
  }

  Future<bool> updateProfilePicture(String uid, String? url) async {
    try {
      await _db.collection('users').doc(uid).update({
        'photoUrl': url,
      });
      return true;
    } catch (e) {
      debugPrint("Error Update Photo: $e");
      return false;
    }
  }
}