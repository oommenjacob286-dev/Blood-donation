import 'package:cloud_firestore/cloud_firestore.dart';

class DonationOffer {
  final String id;
  final String donorId;
  final String donorName;
  final String bloodGroup;
  final String phone;
  final String address;
  final String city;
  final String hospital;
  final String details;
  final String status; // pending, approved, rejected, assigned
  final String? assignedToRequestId;
  final DateTime createdAt;

  DonationOffer({
    required this.id,
    required this.donorId,
    required this.donorName,
    required this.bloodGroup,
    required this.phone,
    required this.address,
    required this.city,
    this.hospital = '',
    required this.details,
    this.status = 'pending',
    this.assignedToRequestId,
    required this.createdAt,
  });

  factory DonationOffer.fromMap(Map<String, dynamic> map) {
    return DonationOffer(
      id: map['id'] ?? '',
      donorId: map['donorId'] ?? '',
      donorName: map['donorName'] ?? '',
      bloodGroup: map['bloodGroup'] ?? '',
      phone: map['phone'] ?? '',
      address: map['address'] ?? '',
      city: map['city'] ?? '',
      hospital: map['hospital'] ?? '',
      details: map['details'] ?? '',
      status: map['status'] ?? 'pending',
      assignedToRequestId: map['assignedToRequestId'],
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
      'donorId': donorId,
      'donorName': donorName,
      'bloodGroup': bloodGroup,
      'phone': phone,
      'address': address,
      'city': city,
      'hospital': hospital,
      'details': details,
      'status': status,
      'assignedToRequestId': assignedToRequestId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
