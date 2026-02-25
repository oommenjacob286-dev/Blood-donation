import 'package:cloud_firestore/cloud_firestore.dart';

class DonorRequest {
  final String id;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String bloodGroupNeeded;
  final String message;
  final String status; // pending, accepted, declined
  final DateTime createdAt;

  DonorRequest({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.bloodGroupNeeded,
    required this.message,
    this.status = 'pending',
    required this.createdAt,
  });

  factory DonorRequest.fromMap(Map<String, dynamic> map) {
    return DonorRequest(
      id: map['id'] ?? '',
      senderId: map['senderId'] ?? '',
      senderName: map['senderName'] ?? '',
      receiverId: map['receiverId'] ?? '',
      bloodGroupNeeded: map['bloodGroupNeeded'] ?? '',
      message: map['message'] ?? '',
      status: map['status'] ?? 'pending',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : (map['createdAt'] != null
                ? DateTime.parse(map['createdAt'])
                : DateTime.now()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'receiverId': receiverId,
      'bloodGroupNeeded': bloodGroupNeeded,
      'message': message,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
