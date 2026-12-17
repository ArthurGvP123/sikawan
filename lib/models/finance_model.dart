import 'package:cloud_firestore/cloud_firestore.dart';

class FinanceModel {
  final String? id;
  final String type; // Pemasukan atau Pengeluaran
  final double amount;
  final DateTime date;
  final String description;

  FinanceModel({
    this.id,
    required this.type,
    required this.amount,
    required this.date,
    required this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'description': description,
    };
  }

  factory FinanceModel.fromMap(String id, Map<String, dynamic> map) {
    return FinanceModel(
      id: id,
      type: map['type'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      date: (map['date'] as Timestamp).toDate(),
      description: map['description'] ?? '',
    );
  }
}