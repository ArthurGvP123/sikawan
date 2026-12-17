import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/finance_model.dart';

class FinanceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Menambahkan transaksi baru
  Future<bool> addTransaction(String groupId, FinanceModel transaction) async {
    try {
      await _db
          .collection('groups')
          .doc(groupId)
          .collection('finances')
          .add(transaction.toMap());
      return true;
    } catch (e) {
      return false;
    }
  }

  // Mengambil aliran data transaksi secara real-time
  Stream<List<FinanceModel>> getTransactions(String groupId) {
    return _db
        .collection('groups')
        .doc(groupId)
        .collection('finances')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => FinanceModel.fromMap(doc.id, doc.data()))
            .toList());
  }
}