import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  final String id;
  final String userId;
  final String laneId;
  final String laneName; // Helpful for UI to avoid extra lookups
  final String userName; // Helpful for Admin UI
  final DateTime date;
  final String startTime; // "HH:mm"
  final String endTime;   // "HH:mm"
  final String description;
  final String status; // 'pending', 'approved', 'rejected'

  BookingModel({
    required this.id,
    required this.userId,
    required this.laneId,
    required this.laneName,
    required this.userName,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.description,
    required this.status,
  });

  factory BookingModel.fromMap(Map<String, dynamic> data, String id) {
    return BookingModel(
      id: id,
      userId: data['userId'] ?? '',
      laneId: data['laneId'] ?? '',
      laneName: data['laneName'] ?? 'Unknown Lane',
      userName: data['userName'] ?? 'Unknown User',
      date: (data['date'] as Timestamp).toDate(),
      startTime: data['startTime'] ?? '',
      endTime: data['endTime'] ?? '',
      description: data['description'] ?? '',
      status: data['status'] ?? 'pending',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'laneId': laneId,
      'laneName': laneName,
      'userName': userName,
      'date': Timestamp.fromDate(date),
      'startTime': startTime,
      'endTime': endTime,
      'description': description,
      'status': status,
    };
  }
}
