import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityModel {
  final String? id;
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime? endDate; // Null jika tanggal tunggal
  final bool isRange;

  ActivityModel({
    this.id,
    required this.title,
    required this.description,
    required this.startDate,
    this.endDate,
    required this.isRange,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'isRange': isRange,
    };
  }

  factory ActivityModel.fromMap(String id, Map<String, dynamic> map) {
    return ActivityModel(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      startDate: (map['startDate'] as Timestamp).toDate(),
      endDate: map['endDate'] != null ? (map['endDate'] as Timestamp).toDate() : null,
      isRange: map['isRange'] ?? false,
    );
  }
}