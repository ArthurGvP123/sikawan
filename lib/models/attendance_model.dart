import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceConfig {
  final DateTime startTime;
  final DateTime endTime;
  final bool isConfigured;

  AttendanceConfig({required this.startTime, required this.endTime, this.isConfigured = false});

  Map<String, dynamic> toMap() => {
    'startTime': Timestamp.fromDate(startTime),
    'endTime': Timestamp.fromDate(endTime),
    'isConfigured': isConfigured,
  };

  factory AttendanceConfig.fromMap(Map<String, dynamic> map) => AttendanceConfig(
    startTime: (map['startTime'] as Timestamp).toDate(),
    endTime: (map['endTime'] as Timestamp).toDate(),
    isConfigured: map['isConfigured'] ?? false,
  );
}